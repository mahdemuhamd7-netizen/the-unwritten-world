"""Prints the LOAD segment alignment of an ARM64 Android native library.

Phones with 16 KB memory pages (newer Android 15+ devices) refuse APKs whose
libraries are aligned to less than 16 KB ("package appears invalid").
"""
import struct
import sys

for path in sys.argv[1:]:
    d = open(path, "rb").read()
    phoff = struct.unpack_from("<Q", d, 0x20)[0]
    n = struct.unpack_from("<H", d, 0x38)[0]
    al = [struct.unpack_from("<Q", d, phoff + i * 56 + 48)[0]
          for i in range(n) if struct.unpack_from("<I", d, phoff + i * 56)[0] == 1]
    ok = "PAGE16K OK" if al and min(al) >= 0x4000 else "PAGE16K FAIL"
    print(path.split("/")[-1], "LOAD align", [hex(a) for a in al], ok)
