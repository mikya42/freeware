"""Send a single XiaoMiao MicroPython game over the handheld's Wi-Fi link."""
import ast
import ipaddress
from pathlib import Path
import re
import socket
import struct
import sys


def upload(path, host, code):
    path = Path(path)
    name = path.stem
    if path.suffix != ".py" or not re.fullmatch(r"[a-z][a-z0-9_]{0,23}", name):
        raise ValueError("Choose a .py game with a lowercase name (letters, digits, underscores).")
    ip = ipaddress.IPv4Address(host)
    if not any(ip in ipaddress.IPv4Network(net) for net in
               ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")):
        raise ValueError("Use the local IPv4 address shown on the handheld.")
    if not re.fullmatch(r"[0-9A-F]{8}", code):
        raise ValueError("Enter the eight-character key from the handheld.")
    with path.open("rb") as game:
        data = game.read(24577)
    if not 1 <= len(data) <= 24576:
        raise ValueError("Game size must be between 1 byte and 24 KiB.")
    tree = ast.parse(data, filename=path.name)
    game = next((node for node in tree.body
                 if isinstance(node, ast.ClassDef) and node.name == "Game"), None)
    if game is None or not {"__init__", "step", "draw"} <= {
        node.name for node in game.body if isinstance(node, ast.FunctionDef)
    }:
        raise ValueError("Game must define Game(sound), step(held, pressed), and draw(canvas).")
    header = struct.pack(">8s8sI32s", b"FUNOS001", code.encode(), len(data), name.encode())
    with socket.create_connection((str(ip), 8266), timeout=8) as connection:
        connection.sendall(header)
        connection.sendall(data)
        with connection.makefile("rb") as reply:
            status = reply.readline(128).decode("ascii").strip()
    if status != "OK Installed":
        raise ValueError(status or "No reply from the handheld.")
    return f"Installed {path.name}. Press B on the handheld to return to the game menu."


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("Usage: python3 send_game.py GAME.py HANDHELD_IP WIFI_KEY")
    try:
        print(upload(Path(sys.argv[1]).expanduser(), sys.argv[2], sys.argv[3].upper()))
    except (OSError, ValueError, SyntaxError) as error:
        sys.exit(str(error))
