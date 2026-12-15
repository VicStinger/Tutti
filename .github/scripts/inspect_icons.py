#!/usr/bin/env python3
"""Says what the app's asset catalog holds for the app icons.

    inspect_icons.py CATALOG.json

CATALOG.json is the output of `xcrun assetutil --info Assets.car`. The icons are compiled into
that catalog, so this is the only place to see that every theme's icon made it into the app.
Prints one line.
"""
import collections
import json
import sys


def main() -> None:
    try:
        with open(sys.argv[1], encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError, IndexError) as error:
        print(f"could not read the catalog: {error}")
        return
    entries = [item for item in data if isinstance(item, dict)]
    names = collections.Counter(item.get("Name", "") for item in entries)
    alternates = sorted(name for name in names if name.startswith("Icon-"))
    previews = sorted(name for name in names if name.startswith("IconPreview-"))
    sample = [
        (item.get("AssetType"), item.get("Idiom"), item.get("Scale"), item.get("PixelWidth"))
        for item in entries
        if item.get("Name") == "Icon-sheet"
    ]
    print(
        f"catalog entries={len(entries)} alternate icons={len(alternates)} "
        f"previews={len(previews)} primary renditions={names.get('AppIcon', 0)} "
        f"Icon-sheet renditions={sample[:6]}"
    )


if __name__ == "__main__":
    main()
