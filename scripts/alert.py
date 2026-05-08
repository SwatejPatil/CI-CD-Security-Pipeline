#!/usr/bin/env python3
"""Send Slack alert when critical/high findings exceed thresholds."""

import json
import sys
import urllib.request
from pathlib import Path

CRITICAL_THRESHOLD = 0   # alert on any critical
HIGH_THRESHOLD     = 5   # alert when highs exceed this


def load_summary(report_dir: Path) -> dict:
    path = report_dir / "summary.json"
    if not path.exists():
        return {}
    with open(path) as f:
        return json.load(f)


def build_slack_message(summary: dict, force: bool) -> dict | None:
    total_critical = sum(v.get("critical", 0) for v in summary.values())
    total_high     = sum(v.get("high", 0)     for v in summary.values())

    if not force and total_critical <= CRITICAL_THRESHOLD and total_high <= HIGH_THRESHOLD:
        return None

    color  = "danger" if total_critical > 0 else "warning"
    blocks = []

    for tool, data in summary.items():
        if data.get("critical", 0) > 0 or data.get("high", 0) > 0:
            blocks.append(f"*{tool.upper()}*: {data['critical']} critical, {data['high']} high")
            for finding in data.get("top_findings", [])[:3]:
                if finding["severity"] in ("CRITICAL", "HIGH"):
                    blocks.append(f"  • [{finding['severity']}] {finding['title'][:80]}")

    return {
        "attachments": [{
            "color": color,
            "title": f"Security Pipeline Alert: {total_critical} Critical, {total_high} High",
            "text": "\n".join(blocks) or "No details available.",
            "footer": "Jenkins Security Pipeline",
        }]
    }


def main():
    if len(sys.argv) < 3:
        print("Usage: alert.py <report_dir> <webhook_url> [--force]")
        sys.exit(1)

    report_dir   = Path(sys.argv[1])
    webhook_url  = sys.argv[2]
    force        = "--force" in sys.argv

    summary = load_summary(report_dir)
    if not summary:
        print("[ALERT] No summary found, skipping alert.")
        return

    payload = build_slack_message(summary, force)
    if payload is None:
        print("[ALERT] Thresholds not exceeded, no alert sent.")
        return

    data = json.dumps(payload).encode()
    req  = urllib.request.Request(
        webhook_url,
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST"
    )
    with urllib.request.urlopen(req, timeout=10) as resp:
        print(f"[ALERT] Sent. Response: {resp.status}")


if __name__ == "__main__":
    main()
