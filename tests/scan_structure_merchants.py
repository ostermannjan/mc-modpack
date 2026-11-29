"""Guards the 'no KubeJS on world-generation threads' rule for merchant offers.

A structure template that places a trading villager (or another merchant) WITHOUT preset
Offers makes the game generate its offers while the chunk is saved during world generation.
That fires MoreJS updateOffer (KubeJS) off the server thread, which can deadlock the server.
This scans every structure template in the installed server jars and fails if one exists.

Run: python -I tests/scan_structure_merchants.py [.run/server]
"""
import gzip
import io
import struct
import sys
import zipfile
from pathlib import Path

SAFE_PROFESSIONS = {"minecraft:none", "minecraft:nitwit", "none", "nitwit"}
MERCHANT_IDS = {"minecraft:wandering_trader"}


class Nbt:
    def __init__(self, data):
        self.data, self.pos = data, 0

    def take(self, n):
        chunk = self.data[self.pos:self.pos + n]
        self.pos += n
        return chunk

    def string(self):
        return self.take(struct.unpack(">H", self.take(2))[0]).decode("utf-8", "replace")

    def payload(self, tag):
        if tag == 1: return self.take(1)[0]
        if tag == 2: return struct.unpack(">h", self.take(2))[0]
        if tag == 3: return struct.unpack(">i", self.take(4))[0]
        if tag == 4: return struct.unpack(">q", self.take(8))[0]
        if tag == 5: return struct.unpack(">f", self.take(4))[0]
        if tag == 6: return struct.unpack(">d", self.take(8))[0]
        if tag == 7: self.take(struct.unpack(">i", self.take(4))[0]); return None
        if tag == 8: return self.string()
        if tag == 9:
            inner, n = self.take(1)[0], struct.unpack(">i", self.take(4))[0]
            return [self.payload(inner) for _ in range(n)]
        if tag == 10:
            out = {}
            while True:
                t = self.take(1)[0]
                if t == 0: return out
                key = self.string()
                out[key] = self.payload(t)
        if tag == 11: self.take(4 * struct.unpack(">i", self.take(4))[0]); return None
        if tag == 12: self.take(8 * struct.unpack(">i", self.take(4))[0]); return None
        raise ValueError(f"unknown NBT tag {tag}")

    def root(self):
        tag = self.take(1)[0]
        self.string()
        return self.payload(tag)


def merchants_without_offers(raw):
    try:
        data = gzip.decompress(raw)
    except OSError:
        data = raw
    root = Nbt(data).root()
    found = []
    for entity in root.get("entities", []) or []:
        nbt = entity.get("nbt", {}) or {}
        eid = nbt.get("id", "")
        profession = str((nbt.get("VillagerData") or {}).get("profession", ""))
        trades = eid in MERCHANT_IDS or ("VillagerData" in nbt and "zombie" not in eid and profession not in SAFE_PROFESSIONS)
        if trades and "Offers" not in nbt:
            found.append(f"{eid} ({profession or 'no profession'})")
    return found


def main():
    server = Path(sys.argv[1] if len(sys.argv) > 1 else ".run/server")
    jars = list((server / "mods").glob("*.jar")) + list((server / "libraries/net/minecraft/server").rglob("server-1.21.1.jar"))
    problems, scanned = [], 0
    for jar in jars:
        with zipfile.ZipFile(jar) as z:
            for name in z.namelist():
                if not name.endswith(".nbt") or "/structure" not in name:
                    continue
                scanned += 1
                try:
                    for m in merchants_without_offers(z.read(name)):
                        problems.append(f"{jar.name}: {name}: {m}")
                except Exception as exc:  # unreadable template: report, do not hide
                    problems.append(f"{jar.name}: {name}: unreadable ({exc})")
    for p in problems:
        print("FAIL:", p)
    print(f"{'PASS' if not problems else 'FAIL'}: {scanned} structure templates scanned, {len(problems)} merchants without preset offers")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
