#!/usr/bin/env python3
"""Parse security scan JSON output and produce a unified summary."""

import json
import sys
from pathlib import Path

SEVERITY_ORDER = {"CRITICAL": 0, "HIGH": 1, "MEDIUM": 2, "LOW": 3, "UNKNOWN": 4}


def parse_bandit(data: dict) -> list[dict]:
    findings = []
    for result in data.get("results", []):
        findings.append({
            "tool": "bandit",
            "severity": result.get("issue_severity", "UNKNOWN").upper(),
            "title": result.get("issue_text", ""),
            "location": f"{result.get('filename')}:{result.get('line_number')}",
            "cwe": result.get("issue_cwe", {}).get("id", ""),
        })
    return findings


def parse_trivy(data: dict) -> list[dict]:
    findings = []
    for result in data.get("Results", []):
        for vuln in result.get("Vulnerabilities", []):
            findings.append({
                "tool": "trivy",
                "severity": vuln.get("Severity", "UNKNOWN").upper(),
                "title": f"{vuln.get('VulnerabilityID')} - {vuln.get('Title', '')}",
                "location": vuln.get("PkgName", ""),
                "cwe": "",
            })
    return findings


def parse_pip_audit(data: list) -> list[dict]:
    findings = []
    for dep in data:
        for vuln in dep.get("vulns", []):
            findings.append({
                "tool": "pip-audit",
                "severity": "HIGH",
                "title": f"{vuln.get('id')} - {dep.get('name')}=={dep.get('version')}",
                "location": dep.get("name", ""),
                "cwe": "",
            })
    return findings


def parse_conftest(data: list) -> list[dict]:
    findings = []
    for result in data:
        for failure in result.get("failures", []):
            findings.append({
                "tool": "conftest",
                "severity": "HIGH",
                "title": failure.get("msg", "Policy violation"),
                "location": result.get("filename", ""),
                "cwe": "",
            })
    return findings


PARSERS = {
    "sast": parse_bandit,
    "container": parse_trivy,
    "dependency": parse_pip_audit,
    "iac": parse_conftest,
}


def main():
    if len(sys.argv) < 3:
        print("Usage: parse_findings.py <report.json> <tool-type>")
        sys.exit(1)

    report_path = Path(sys.argv[1])
    tool_type   = sys.argv[2]

    if not report_path.exists():
        print(f"[WARN] Report not found: {report_path}")
        sys.exit(0)

    with open(report_path) as f:
        data = json.load(f)

    parser = PARSERS.get(tool_type)
    if not parser:
        print(f"[WARN] Unknown tool type: {tool_type}")
        sys.exit(0)

    findings = parser(data)
    findings.sort(key=lambda x: SEVERITY_ORDER.get(x["severity"], 4))

    criticals = [f for f in findings if f["severity"] == "CRITICAL"]
    highs     = [f for f in findings if f["severity"] == "HIGH"]

    print(f"\n{'='*60}")
    print(f"[{tool_type.upper()}] Scan Results")
    print(f"  Total findings : {len(findings)}")
    print(f"  Critical       : {len(criticals)}")
    print(f"  High           : {len(highs)}")
    print(f"{'='*60}")

    for f in findings[:10]:
        icon = "🔴" if f["severity"] == "CRITICAL" else "🟠" if f["severity"] == "HIGH" else "🟡"
        print(f"  {icon} [{f['severity']}] {f['title'][:80]}")
        if f["location"]:
            print(f"       at: {f['location']}")

    # Write summary JSON for alerting
    summary_path = report_path.parent / "summary.json"
    summary = {}
    if summary_path.exists():
        with open(summary_path) as f:
            summary = json.load(f)

    summary[tool_type] = {
        "total": len(findings),
        "critical": len(criticals),
        "high": len(highs),
        "top_findings": findings[:5],
    }

    with open(summary_path, "w") as f:
        json.dump(summary, f, indent=2)


if __name__ == "__main__":
    main()
