#!/usr/bin/env python3
"""Render C64 screen RAM (screen codes) as text, or locate screen RAM.

Input is the 1000 bytes of screen RAM as hex (vice_memory_read encoding "hex"),
base64 (retro_memory_read), or a binary file. Examples:

  screen-text.py --where --dd00 97 --d018 15     # address to read
  screen-text.py --hex 2020...                   # render
  screen-text.py --b64 ICAg...  --lower          # lowercase/uppercase charset
  screen-text.py --file screen.bin --reverse     # mark reversed cells
"""

import argparse
import base64
import binascii
import sys
from pathlib import Path

GRAPHIC = "·"  # shown for PETSCII graphics characters


def screen_address(dd00: int, d018: int) -> int:
    bank = 3 - (dd00 & 3)
    return bank * 0x4000 + ((d018 >> 4) & 0x0F) * 0x400


def lowercase_set(d018: int) -> bool:
    return bool(d018 & 0x02)


def code_to_char(code: int, lower: bool) -> str:
    c = code & 0x7F
    if c == 0x00:
        return "@"
    if 0x01 <= c <= 0x1A:
        return chr(c + (0x60 if lower else 0x40))
    if c <= 0x1F:
        return "[£]↑←"[c - 0x1B]
    if c <= 0x3F:
        return chr(c)
    if lower and 0x41 <= c <= 0x5A:
        return chr(c)
    if c == 0x40:
        return "─"
    return GRAPHIC


def decode_input(args: argparse.Namespace) -> bytes:
    if args.hex is not None:
        return binascii.unhexlify("".join(args.hex.split()))
    if args.b64 is not None:
        return base64.b64decode(args.b64)
    if args.file is not None:
        return Path(args.file).read_bytes()
    text = sys.stdin.read().strip()
    try:
        return binascii.unhexlify("".join(text.split()))
    except binascii.Error:
        return base64.b64decode(text)


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    src = p.add_mutually_exclusive_group()
    src.add_argument("--hex", help="screen RAM as hex")
    src.add_argument("--b64", help="screen RAM as base64")
    src.add_argument("--file", help="screen RAM as a binary file")
    p.add_argument("--where", action="store_true", help="print the screen RAM address for --dd00/--d018 and exit")
    p.add_argument("--dd00", type=lambda v: int(v, 16), help="value of $DD00 (hex), selects the VIC bank")
    p.add_argument("--d018", type=lambda v: int(v, 16), help="value of $D018 (hex), selects screen and charset")
    p.add_argument("--lower", action="store_true", help="lowercase/uppercase charset (default from --d018, else uppercase/graphics)")
    p.add_argument("--reverse", action="store_true", help="mark reversed cells with a second grid line below each row")
    p.add_argument("--width", type=int, default=40)
    args = p.parse_args()

    if args.where:
        if args.dd00 is None or args.d018 is None:
            p.error("--where needs --dd00 and --d018")
        addr = screen_address(args.dd00, args.d018)
        print(f"screen ${addr:04X} (1000 bytes), charset {'lower/upper' if lowercase_set(args.d018) else 'upper/graphics'}")
        return 0

    data = decode_input(args)
    lower = args.lower or (args.d018 is not None and lowercase_set(args.d018))
    rows = [data[i:i + args.width] for i in range(0, len(data), args.width)]
    for row in rows:
        print("".join(code_to_char(b, lower) for b in row).rstrip())
        if args.reverse and any(b & 0x80 for b in row):
            print("".join("^" if b & 0x80 else " " for b in row).rstrip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
