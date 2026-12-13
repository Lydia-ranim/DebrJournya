#!/usr/bin/env python3
"""Turns android/app/google-services.json into res/values/firebase.xml.

Firebase reads its project from these Android string resources at launch
(what the Google services Gradle plugin would generate; the app doesn't use
the plugin). Both files hold the project's keys: Git ignores them. Run after
downloading google-services.json from the Firebase console:

    python3 -I tool/firebase_android_values.py

Without firebase.xml the app builds and runs on the fake data (no backend,
no push notifications).
"""
import json
import sys
from pathlib import Path
from xml.sax.saxutils import escape

PACKAGE = "com.debrjournya.debrjournya"
ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "android/app/google-services.json"
TARGET = ROOT / "android/app/src/main/res/values/firebase.xml"


def values(config: dict) -> dict:
    project = config["project_info"]
    client = next(
        (c for c in config["client"]
         if c["client_info"]["android_client_info"]["package_name"] == PACKAGE),
        None,
    )
    if client is None:
        raise SystemExit(f"google-services.json has no Android app {PACKAGE}")
    out = {
        "google_app_id": client["client_info"]["mobilesdk_app_id"],
        "gcm_defaultSenderId": project["project_number"],
        "google_api_key": client["api_key"][0]["current_key"],
        "google_crash_reporting_api_key": client["api_key"][0]["current_key"],
        "project_id": project["project_id"],
    }
    if project.get("storage_bucket"):
        out["google_storage_bucket"] = project["storage_bucket"]
    return out


def xml(entries: dict) -> str:
    lines = [
        '<?xml version="1.0" encoding="utf-8"?>',
        "<!-- Made by tool/firebase_android_values.py from google-services.json."
        " Not in Git. -->",
        '<resources xmlns:tools="http://schemas.android.com/tools"'
        ' tools:keep="@string/*">',
    ]
    for name, value in entries.items():
        lines.append(
            f'    <string name="{name}" translatable="false">{escape(value)}</string>'
        )
    lines.append("</resources>")
    return "\n".join(lines) + "\n"


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else SOURCE
    target = Path(sys.argv[2]) if len(sys.argv) > 2 else TARGET
    if not source.exists():
        raise SystemExit(f"{source} not found: download it from the Firebase console")
    target.write_text(xml(values(json.loads(source.read_text()))))
    print(f"wrote {target.relative_to(ROOT) if target.is_relative_to(ROOT) else target}")


if __name__ == "__main__":
    main()
