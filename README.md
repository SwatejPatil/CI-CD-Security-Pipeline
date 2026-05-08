# CI/CD Security Pipeline & Behavioral Analysis Lab

> **Cornell University — 2025**  
> Automated vulnerability scanning, policy enforcement, and real-time security alerting across CI/CD pipelines using Jenkins, Terraform, OPA/Conftest, and AWS.

![Security Pipeline](https://img.shields.io/badge/Security-Pipeline-red?style=flat-square)
![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?style=flat-square&logo=terraform)
![Jenkins](https://img.shields.io/badge/CI-Jenkins-D24939?style=flat-square&logo=jenkins)
![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)

---

## What This Does

This lab implements a **defense-in-depth CI/CD security pipeline** that:

- Runs **5 security scans** automatically on every commit (SAST, dependency audit, container scan, IaC policy check, SBOM)
- Enforces **policy-as-code** via OPA/Conftest — blocks misconfigurations before they reach AWS
- Provisions a **secure-by-default Jenkins server** on AWS using Terraform (IMDSv2, encrypted volumes, least-privilege IAM)
- Fires **real-time Slack alerts** when critical/high findings exceed thresholds
- Monitors **runtime behavior** via auditd rules (privilege escalation, credential access, suspicious exec)

---

## Architecture

```
Developer → GitHub → Jenkins Pipeline → Security Reports → Slack Alert
                           │
                    [Terraform Infra]
                    EC2 + SG + IAM (least-priv)
                    CloudWatch Log Aggregation
                    auditd Behavioral Monitoring
```

See [docs/architecture.md](docs/architecture.md) for the full diagram.

---

## Pipeline Stages

| # | Stage | Tool | What it catches |
|---|-------|------|-----------------|
| 1 | Dependency Audit | pip-audit | Known CVEs in Python packages |
| 2 | SAST | Bandit | SQL injection, hardcoded secrets, weak crypto |
| 3 | Container/FS Scan | Trivy | OS + library CVEs, misconfigs |
| 4 | IaC Policy Check | Conftest + OPA | Open security groups, missing encryption, wildcard IAM |
| 5 | Terraform Validate | Terraform CLI | Syntax and provider errors |
| 6 | SBOM Generation | Syft (CycloneDX) | Full software bill of materials |
| 7 | Alert | Python + Slack | Critical/high threshold notifications |

---

## Sample Findings (from `sample-app/app.py`)

The repo ships with a deliberately vulnerable Flask app to demonstrate scanner output:

```
🔴 [HIGH]    Hardcoded password/secret string                   app.py:14
🔴 [HIGH]    Possible SQL injection via string-based query       app.py:24
🔴 [HIGH]    subprocess call with shell=True                     app.py:32
🟠 [MEDIUM]  Use of MD5 (weak hash)                             app.py:38
🔴 [HIGH]    Flask app running in debug mode                     app.py:44
```

---

## Terraform Security Controls

| Control | Implementation |
|---------|---------------|
| No open ingress | Security group blocks `0.0.0.0/0` on ports 22 and 8080 |
| IMDSv2 enforced | `http_tokens = "required"` prevents SSRF metadata attacks |
| Encrypted root volume | `encrypted = true` on all EBS volumes |
| Least-privilege IAM | Role scoped to S3 reports bucket + CloudWatch Logs only |
| Required tags | OPA policy rejects instances missing Name/Environment/ManagedBy |

---

## OPA Policy Examples

```rego
# Block open SSH from the internet
deny[msg] if {
    ingress.cidr_blocks[_] == "0.0.0.0/0"
    ingress.from_port <= 22
    msg := sprintf("Security group '%s' allows SSH from 0.0.0.0/0", [name])
}

# Require IMDSv2
deny[msg] if {
    resource.metadata_options.http_tokens != "required"
    msg := sprintf("EC2 '%s' must enforce IMDSv2", [name])
}
```

See [`policies/terraform_security.rego`](policies/terraform_security.rego) for all rules.

---

## Project Structure

```
.
├── jenkins/
│   └── Jenkinsfile              # Full 8-stage security pipeline
├── terraform/
│   ├── main.tf                  # Root module — composes all resources
│   ├── variables.tf
│   ├── outputs.tf
│   ├── user_data.sh             # Bootstrap: Jenkins + all security tools
│   └── modules/
│       ├── ec2/                 # IMDSv2, encrypted volume, monitoring
│       ├── security-groups/     # Restricted ingress rules
│       └── iam/                 # Least-privilege role + instance profile
├── policies/
│   ├── terraform_security.rego  # OPA rules for IaC
│   └── pipeline_policy.rego     # OPA rules for pipeline gates
├── scripts/
│   ├── parse_findings.py        # Unified report parser (Bandit/Trivy/Conftest)
│   ├── alert.py                 # Slack alerting on threshold breach
│   └── behavioral_monitor.sh   # auditd rules + real-time watcher
├── sample-app/
│   └── app.py                   # Intentionally vulnerable Flask app (demo target)
├── .github/workflows/
│   └── security-pipeline.yml   # GitHub Actions mirror of Jenkins pipeline
└── docs/
    └── architecture.md          # Full ASCII architecture diagram
```

---

## Quick Start (GitHub Actions — no server needed)

1. Fork this repo
2. Push to `main` — the security pipeline runs automatically
3. Check the **Actions** tab for scan results
4. Check the **Security** tab for Trivy findings (SARIF upload)

## Full Lab Setup (Jenkins on AWS)

```bash
# 1. Provision infrastructure
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in your VPC/subnet IDs
terraform init
terraform plan
terraform apply

# 2. Install behavioral monitoring on the Jenkins server
ssh ec2-user@<jenkins-ip>
sudo bash /opt/scripts/behavioral_monitor.sh install

# 3. Configure Jenkins credentials
#    Add SLACK_WEBHOOK as a Jenkins secret credential

# 4. Create a new Pipeline job pointing to this repo's Jenkinsfile
```

---

## Metrics

| Metric | Value |
|--------|-------|
| Scan stages per commit | 6 |
| Policy rules enforced | 8 (OPA) |
| Behavioral audit rules | 9 (auditd) |
| Alert latency | < 30 seconds |
| Terraform modules | 3 (ec2, sg, iam) |

---

## Tech Stack

`Jenkins` · `Terraform` · `AWS EC2/IAM/S3/CloudWatch` · `Bandit` · `Trivy` · `pip-audit` · `Conftest` · `OPA` · `Syft` · `auditd` · `GitHub Actions` · `Python` · `Bash`

---

## License

MIT
