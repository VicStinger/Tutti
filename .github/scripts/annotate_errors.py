#!/usr/bin/env python3
"""Surfaces build errors, test results and crashes as GitHub annotations,
so they show on the run's summary page without digging through the logs.

    annotate_errors.py test.log build.log        errors found in these logs
    annotate_errors.py --notice TITLE < text     piped text as one notice
    annotate_errors.py --crashes NAME            crash reports for an app
"""
import json
import pathlib
import re
import sys

CHUNK = 3500


def emit(level: str, title: str, text: str) -> None:
    escaped = text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    print(f"::{level} title={title}::{escaped}")


def emit_chunks(level: str, title: str, lines: list[str], limit: int = 5) -> None:
    chunk: list[str] = []
    sent = 0
    for line in lines:
        if chunk and sum(len(item) + 1 for item in chunk) + len(line) > CHUNK:
            emit(level, title, "\n".join(chunk))
            chunk, sent = [], sent + 1
            if sent == limit:
                return
        chunk.append(line[:CHUNK])
    if chunk:
        emit(level, title, "\n".join(chunk))


def report_logs(names: list[str]) -> None:
    for name in names:
        path = pathlib.Path(name)
        if not path.exists():
            continue
        lines = path.read_text(errors="replace").splitlines()
        errors: list[str] = []
        for index, line in enumerate(lines):
            if re.search(r"\berror:", line):
                found = re.sub(r"^.*/work/[^/]+/[^/]+/", "", line)
                # The source line under a compiler error says which expression it means.
                if index + 1 < len(lines) and "|" in lines[index + 1]:
                    found += "\n    " + lines[index + 1].strip()
                if found not in errors:
                    errors.append(found)
        if errors:
            emit_chunks("error", f"Errors in {name}", errors)
        else:
            emit_chunks("warning", f"End of {name}", lines[-30:], limit=2)


def report_crashes(app: str) -> None:
    folder = pathlib.Path.home() / "Library/Logs/DiagnosticReports"
    for path in sorted(folder.glob(f"{app}*.ips"))[:3]:
        try:
            body = json.loads(path.read_text(errors="replace").split("\n", 1)[1])
            images = body.get("usedImages", [])
            thread = body["threads"][body.get("faultingThread", 0)]
            frames = [
                f"  {images[frame['imageIndex']].get('name', '?')}  {frame.get('symbol', '?')}"
                for frame in thread.get("frames", [])[:18]
            ]
            lines = [
                f"exception: {body.get('exception')}",
                f"details: {body.get('asi')}",
                *frames,
            ]
        except (ValueError, KeyError, IndexError):
            lines = path.read_text(errors="replace").splitlines()[:40]
        emit_chunks("error", f"Crash: {path.name}", lines, limit=2)


def main() -> None:
    arguments = sys.argv[1:]
    if arguments[:1] == ["--notice"]:
        text = sys.stdin.read().strip()
        print(text)
        emit("notice", arguments[1], text or "(nothing was logged)")
    elif arguments[:1] == ["--crashes"]:
        report_crashes(arguments[1])
    else:
        report_logs(arguments)


if __name__ == "__main__":
    main()
