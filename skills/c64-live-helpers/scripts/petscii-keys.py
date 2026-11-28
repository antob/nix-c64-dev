#!/usr/bin/env python3
"""Turn text into KERNAL keyboard buffer writes (PETSCII at $0277, count at $C6).

The buffer holds 10 characters. Longer text is split into chunks; write the next
chunk only after $C6 reads 0 again. Each output line is JSON with the bytes as
hex, base64 (retro_memory_write) and a byte list (vice_memory_write):

  petscii-keys.py 'load"*",8,1{return}'
  petscii-keys.py --raw 'Hello'        # uppercase ASCII -> shifted PETSCII

Write "data" to $0277 first, then "count" to $00C6. Tokens: {return} {clr}
{home} {del} {up} {down} {left} {right} {f1}..{f8} {space} {stop}. A newline is
{return}.
"""

import argparse
import base64
import json
import re
import sys

BUFFER = 0x0277
COUNT = 0x00C6
SIZE = 10

TOKENS = {
    "return": 0x0D, "clr": 0x93, "home": 0x13, "del": 0x14, "up": 0x91,
    "down": 0x11, "left": 0x9D, "right": 0x1D, "space": 0x20, "stop": 0x03,
    "f1": 0x85, "f3": 0x86, "f5": 0x87, "f7": 0x88,
    "f2": 0x89, "f4": 0x8A, "f6": 0x8B, "f8": 0x8C,
}


def to_petscii(text: str, raw: bool) -> bytes:
    out = bytearray()
    for token, char in re.findall(r"\{([a-z0-9]+)\}|(.)", text, re.S):
        if token:
            if token not in TOKENS:
                raise SystemExit(f"unknown token {{{token}}}")
            out.append(TOKENS[token])
        elif char == "\n":
            out.append(0x0D)
        elif "a" <= char <= "z":
            out.append(ord(char) - 0x20)
        elif "A" <= char <= "Z":
            out.append(ord(char) + (0x80 if raw else 0))
        elif 0x20 <= ord(char) <= 0x5D:
            out.append(ord(char))
        else:
            raise SystemExit(f"no PETSCII mapping for {char!r}")
    return bytes(out)


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("text")
    p.add_argument("--raw", action="store_true", help="map uppercase ASCII to shifted PETSCII")
    args = p.parse_args()

    data = to_petscii(args.text, args.raw)
    for n, i in enumerate(range(0, len(data), SIZE), 1):
        chunk = data[i:i + SIZE]
        print(json.dumps({
            "chunk": n,
            "data": {"address": f"${BUFFER:04X}", "hex": chunk.hex(), "b64": base64.b64encode(chunk).decode(), "bytes": list(chunk)},
            "count": {"address": f"${COUNT:04X}", "hex": f"{len(chunk):02x}", "b64": base64.b64encode(bytes([len(chunk)])).decode(), "bytes": [len(chunk)]},
        }))
    return 0


if __name__ == "__main__":
    sys.exit(main())
