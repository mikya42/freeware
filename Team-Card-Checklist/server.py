"""Run the checklist and its read-only catalog integration on localhost."""
import argparse
import errno
from getpass import getpass
import json
import os
from functools import lru_cache
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import subprocess
import sys
from threading import Lock
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, quote, urlencode, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener
import webbrowser

ROOT = Path(__file__).resolve().parent
def normalize_token(value):
    value = value.strip()
    return re.sub(r"^bearer\s+", "", value, flags=re.IGNORECASE).strip()


TOKEN = ""
KEYCHAIN_SERVICE = "Team Card Checklist Trading Card API"
KEYCHAIN_ACCOUNT = "trading-card-api"
KEYCHAIN_PENDING = False
KEYCHAIN_LOCK = Lock()


def read_saved_key():
    try:
        result = subprocess.run(
            ["/usr/bin/security", "find-generic-password", "-s", KEYCHAIN_SERVICE,
             "-a", KEYCHAIN_ACCOUNT, "-w"],
            capture_output=True, text=True, check=True,
        )
        return normalize_token(result.stdout)
    except (OSError, subprocess.CalledProcessError):
        return ""


def configure_key(replace):
    global TOKEN, KEYCHAIN_PENDING
    supplied = normalize_token(os.environ.pop("TRADING_CARD_API_TOKEN", ""))
    if supplied and not replace:
        TOKEN = supplied
    elif sys.platform == "darwin" and not replace and (saved := read_saved_key()):
        TOKEN = saved
        print("Loaded the API key from macOS Keychain.", flush=True)
        return
    else:
        TOKEN = normalize_token(getpass("Trading Card API key (Return for offline use): "))
    KEYCHAIN_PENDING = bool(TOKEN) and sys.platform == "darwin"


def remember_key():
    global KEYCHAIN_PENDING
    with KEYCHAIN_LOCK:
        if not KEYCHAIN_PENDING:
            return
        KEYCHAIN_PENDING = False
        # Only send an unquoted token when it contains no interpreter metacharacters.
        if not re.fullmatch(r"[A-Za-z0-9_.|~+=/-]+", TOKEN):
            print("The key could not be saved automatically.", flush=True)
            return
        command = (f'add-generic-password -U -s "{KEYCHAIN_SERVICE}" '
                   f'-a {KEYCHAIN_ACCOUNT} -w {TOKEN}\n')
        try:
            subprocess.run(["/usr/bin/security", "-i"], input=command, text=True,
                           capture_output=True, check=True)
            if read_saved_key() == TOKEN:
                print("Saved the API key in macOS Keychain.", flush=True)
                return
        except (OSError, subprocess.CalledProcessError):
            pass
        print("Could not save the API key in macOS Keychain.", flush=True)


HOST = "127.0.0.1"
PORT = 8766


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def remote(resource, **query):
    if not TOKEN:
        raise ValueError("Online import requires a Trading Card API token. Restart using Start Checklist.command to enter it.")
    if TOKEN.startswith("tc_test_"):
        raise ValueError("This app connects to the live API. Restart the launcher with a live Trading Card API key.")
    if any(character.isspace() for character in TOKEN) or not TOKEN.isascii() or any(mark in TOKEN for mark in ("…", "...", "*", '"', "'")):
        raise ValueError("Enter the full live key from your Trading Card API dashboard. Masked keys cannot authenticate.")
    request = Request(
        "https://api.tradingcardapi.com/v1/" + resource + "?" + urlencode(query),
        headers={"Authorization": "Bearer " + TOKEN, "Accept": "application/vnd.api+json"},
    )
    try:
        with build_opener(NoRedirect()).open(request, timeout=20) as response:
            return json.load(response)
    except HTTPError as error:
        messages = {401: "Trading Card API rejected this key. Stop the launcher and run Start Checklist.command with --replace-key to enter your full live key. If your dashboard only shows a masked key, regenerate it and copy the new key when displayed.", 402: "The card API account needs an active plan.",
                    403: "The card API account cannot access this catalog endpoint.",
                    429: "The card API rate limit was reached. Try again later."}
        raise ValueError(messages.get(error.code, f"The card API returned HTTP {error.code}.")) from error
    except (URLError, TimeoutError, json.JSONDecodeError) as error:
        raise ValueError("Could not read the card API. Check your internet connection and try again.") from error


def pages(resource, **query):
    page = 1
    while True:
        payload = remote(resource, page=page, per_page=100, **query)
        yield payload
        meta = payload.get("meta") or {}
        pagination = meta.get("pagination", meta)
        if not (payload.get("links") or {}).get("next") and page >= pagination.get("last_page", page):
            return
        page += 1


def normalized(value):
    return " ".join(re.findall(r"[a-z0-9]+", str(value).casefold()))


@lru_cache(maxsize=3)
def catalog(resource):
    return remote(resource)["data"]


def catalog_id(resource, value, field="name", prefix_match=False):
    target = normalized(value)
    candidates = [(normalized(item["attributes"].get(field) or item["attributes"].get("name")), item["id"])
                  for item in catalog(resource)]
    exact = [identifier for name, identifier in candidates if name == target]
    if exact:
        return exact[0]
    prefixes = [identifier for name, identifier in candidates if name.startswith(target + " ")]
    return prefixes[0] if prefix_match and len(prefixes) == 1 else None


def sets(year, sport, manufacturer):
    if not re.fullmatch(r"\d{4}", year) or not sport or not normalized(manufacturer):
        raise ValueError("Enter a four-digit year, sport, and manufacturer.")
    year_id = catalog_id("years", year, "year")
    genre = catalog_id("genres", sport)
    maker = catalog_id("manufacturers", manufacturer, prefix_match=True)
    if not all((year_id, genre, maker)):
        return []
    params = {"filter[year]": year_id, "filter[genre]": genre, "filter[manufacturer]": maker, "scope": "root"}
    matches = [item for page in pages("sets", **params) for item in page["data"]]
    matches.sort(key=lambda item: (-(item["attributes"].get("current_card_count") or 0),
                                   item["attributes"]["name"]))
    return [{"id": "api:" + item["id"], "name": item["attributes"]["name"]} for item in matches]


def linkage(item, name):
    data = item.get("relationships", {}).get(name, {}).get("data")
    return data if isinstance(data, list) else [data] if data else []


def cards(set_id):
    if not re.fullmatch(r"api:[A-Za-z0-9-]{1,80}", set_id):
        raise ValueError("Invalid checklist identifier.")
    result = {}
    team_cache = {}
    for page in pages("cards", **{"filter[set_id]": set_id[4:], "include": "oncard"}):
        included = {(item["type"], item["id"]): item for item in page.get("included", [])}
        for item in page["data"]:
            attrs = item["attributes"]
            teams, players = [], []
            for ref in linkage(item, "oncard"):
                kind, ident = ref["type"], ref["id"]
                entity = included.get((kind, ident), {}).get("attributes", {})
                name = entity.get("name") or entity.get("full_name")
                if kind == "teams" and name:
                    teams.append(name)
                elif kind == "players" and name:
                    players.append(name)
                elif kind in {"playerteams", "player-teams", "player_teams"}:
                    if name and " - " in name:
                        player, team = name.rsplit(" - ", 1)
                        players.append(player)
                        teams.append(team)
                    elif entity.get("team_id"):
                        team_id = entity["team_id"]
                        if team_id not in team_cache:
                            detail = remote("teams/" + quote(team_id, safe=""))["data"]["attributes"]
                            team_cache[team_id] = detail.get("name") or detail.get("full_name")
                        if team_cache[team_id]:
                            teams.append(team_cache[team_id])
            result[item["id"]] = {"id": item["id"], "number": attrs.get("number") or "",
                                  "player": ", ".join(dict.fromkeys(players)) or attrs.get("name") or "Unnamed card",
                                  "teams": list(dict.fromkeys(teams))}
    if result:
        remember_key()
    return list(result.values())


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        port = self.server.server_port
        if self.headers.get("Host") not in {f"{HOST}:{port}", f"localhost:{port}"}:
            self.send_error(403)
            return
        url = urlsplit(self.path)
        files = {"/": "Team-Card-Checklist.html",
                 "/Team-Card-Checklist.html": "Team-Card-Checklist.html",
                 "/PanelScript-Studio-Checklist.html": "PanelScript-Studio-Checklist.html"}
        if url.path in files:
            self.reply(200, (ROOT / files[url.path]).read_bytes(), "text/html; charset=utf-8")
            return
        if url.path not in {"/api/sets", "/api/cards"}:
            self.send_error(404)
            return
        query = parse_qs(url.query)
        try:
            if url.path == "/api/sets":
                payload = sets(*(query.get(key, [""])[0].strip() for key in ("year", "sport", "manufacturer")))
            else:
                payload = cards(query.get("id", [""])[0])
            code = 200
        except ValueError as error:
            code, payload = 400, {"error": str(error)}
        except (KeyError, TypeError):
            code, payload = 502, {"error": "The card service returned an unexpected response."}
        self.reply(code, json.dumps(payload).encode(), "application/json")

    def reply(self, code, body, content_type):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)


def start_server():
    try:
        return ThreadingHTTPServer((HOST, PORT), Handler)
    except OSError as error:
        if error.errno != errno.EADDRINUSE:
            raise
        server = ThreadingHTTPServer((HOST, 0), Handler)
        print(f"Port {PORT} is in use. Opening the checklist on port {server.server_port}.", flush=True)
        return server


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--replace-key", action="store_true", help="Enter a new API key")
    args = parser.parse_args()
    configure_key(args.replace_key)
    with start_server() as server:
        url = f"http://{HOST}:{server.server_port}/"
        print(f"Team Card Checklist · {url}", flush=True)
        webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
