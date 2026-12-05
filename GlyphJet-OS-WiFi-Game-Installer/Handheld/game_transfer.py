"""Local XiaoMiao game installation. Imported only from the install screen."""
import os
import socket
from struct import unpack, calcsize
from time import ticks_ms, ticks_diff
from random import getrandbits

PORT = 8266
MAX_SIZE = 24576
HEADER = ">8s8sI32s"
DIR = "/games"
TEMP = DIR + "/.upload"


def valid_name(name):
    return (1 <= len(name) <= 24 and "a" <= name[0] <= "z"
            and all(c in "abcdefghijklmnopqrstuvwxyz0123456789_" for c in name))


def installed():
    try:
        entries = os.listdir(DIR)
    except OSError:
        return []
    return sorted(name[:-3] for name in entries
                  if name.endswith(".py") and valid_name(name[:-3]))


def read_exact(client, count, start):
    data = bytearray()
    while len(data) < count:
        if ticks_diff(ticks_ms(), start) >= 15000:
            raise ValueError("Transfer timed out")
        part = client.recv(count - len(data))
        if not part:
            raise ValueError("Incomplete transfer")
        data.extend(part)
    return data


def receive(client, code):
    temporary = False
    try:
        client.settimeout(2)
        start = ticks_ms()
        magic, key, size, raw_name = unpack(HEADER, read_exact(client, calcsize(HEADER), start))
        if magic != b"FUNOS001" or key != code.encode():
            return "Pairing failed"
        name = raw_name.rstrip(b"\0").decode("ascii")
        if not valid_name(name) or not 1 <= size <= MAX_SIZE:
            return "Invalid game file"
        if name in installed():
            return "Name already exists"
        try:
            os.mkdir(DIR)
        except OSError:
            pass
        with open(DIR + "/__init__.py", "a"):
            pass
        temporary = True
        with open(TEMP, "wb") as destination:
            while size:
                block = read_exact(client, min(1024, size), start)
                destination.write(block)
                size -= len(block)
        os.rename(TEMP, DIR + "/" + name + ".py")
        temporary = False
        return "OK Installed"
    except (ValueError, OSError):
        return "Transfer failed"
    finally:
        if temporary:
            try:
                os.remove(TEMP)
            except OSError:
                pass


class Installer:
    def __init__(self):
        import network
        ap_id = getattr(network.WLAN, "IF_AP", getattr(network, "AP_IF", 1))
        self.ap = network.WLAN(ap_id)
        self.server = None
        self.code = "%08X" % getrandbits(32)
        self.name = "GlyphJet-" + self.code[-4:]
        self.message = "Waiting for Mac"
        try:
            self.ap.active(True)
            try:
                self.ap.config(ssid=self.name, key=self.code, security=3, channel=6)
            except (ValueError, TypeError):
                self.ap.config(essid=self.name, password=self.code, authmode=3, channel=6)
            self.ip = self.ap.ifconfig()[0]
            self.server = socket.socket()
            self.server.bind((self.ip, PORT))
            self.server.listen(1)
            self.server.settimeout(0)
        except Exception:
            self.close()
            raise

    def poll(self):
        try:
            client, _ = self.server.accept()
        except OSError:
            return
        try:
            self.message = receive(client, self.code)
            client.sendall((self.message + "\n").encode())
        except OSError:
            pass
        finally:
            client.close()

    def close(self):
        try:
            if self.server is not None:
                self.server.close()
        finally:
            self.ap.active(False)
