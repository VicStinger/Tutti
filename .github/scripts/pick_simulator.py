#!/usr/bin/env python3
"""Reads `simctl list devices available --json` and prints the UDID of a
recent, ordinary-sized iPhone on the newest installed iOS."""
import json
import re
import sys


def version(runtime: str) -> tuple[int, ...]:
    return tuple(int(part) for part in re.findall(r"\d+", runtime.rsplit(".", 1)[-1]))


def preference(name: str) -> tuple[int, int]:
    model = re.fullmatch(r"iPhone (\d+)( Pro)?", name)
    if not model:
        return (0, 0)
    return (2 if model.group(2) else 1, int(model.group(1)))


def main() -> None:
    devices = json.load(sys.stdin)["devices"]
    phones = [
        (version(runtime), preference(device["name"]), device["udid"], device["name"])
        for runtime, found in devices.items()
        if ".iOS-" in runtime
        for device in found
        if device["name"].startswith("iPhone")
    ]
    if not phones:
        sys.exit("no iPhone simulator is installed")
    newest = max(phones)
    print(f"using {newest[3]} on iOS {'.'.join(map(str, newest[0]))}", file=sys.stderr)
    print(newest[2])


if __name__ == "__main__":
    main()
