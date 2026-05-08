# Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Developer Workstation                        │
│                          git push / PR                              │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                     GitHub / Source Control                         │
│                  Webhook triggers CI/CD pipeline                    │
└───────┬──────────────────────────────────────────────────┬──────────┘
        │                                                  │
        ▼ (Jenkins)                                        ▼ (GitHub Actions)
┌───────────────────────┐                    ┌─────────────────────────┐
│   Jenkins Pipeline    │                    │   GitHub Actions        │
│   (EC2 t3.medium)     │                    │   security-pipeline.yml │
│                       │                    │                         │
│  Stage 1: Checkout    │                    │  Job: sast              │
│  Stage 2: pip-audit   │                    │  Job: dependency-audit  │
│  Stage 3: Bandit SAST │                    │  Job: container-scan    │
│  Stage 4: Trivy Scan  │                    │  Job: iac-policy        │
│  Stage 5: Conftest    │                    │  Job: sbom              │
│  Stage 6: Terraform   │                    │  Job: security-gate     │
│  Stage 7: SBOM Syft   │                    └──────────┬──────────────┘
│  Stage 8: Alert       │                               │
└────────┬──────────────┘                               │
         │                                              │
         ▼                                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       Security Reports                              │
│   bandit.json  trivy-fs.json  pip-audit.json  conftest.json         │
│                    sbom.json (CycloneDX)                            │
│              summary.json (aggregated findings)                     │
└───────────────────┬─────────────────────────────────────────────────┘
                    │
         ┌──────────┴──────────┐
         ▼                     ▼
┌────────────────┐   ┌──────────────────────┐
│  Slack Alert   │   │  GitHub Security Tab │
│  (Webhook)     │   │  (SARIF upload)      │
│  Critical/High │   │  Trivy findings      │
│  threshold     │   └──────────────────────┘
└────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────────────┐
│                   AWS Infrastructure (Terraform)                    │
│                                                                     │
│   ┌─────────────┐   ┌──────────────┐   ┌───────────────────────┐  │
│   │ EC2 Instance│   │ Security     │   │ IAM Role (least-priv) │  │
│   │ (Jenkins)   │   │ Group        │   │ S3 + CW Logs only     │  │
│   │ IMDSv2      │   │ No 0.0.0.0/0 │   └───────────────────────┘  │
│   │ Encrypted   │   │ on SSH/8080  │                               │
│   │ root vol    │   └──────────────┘                               │
│   └─────────────┘                                                  │
│                                                                     │
│   CloudWatch Logs ──► /jenkins/application                         │
│   auditd        ──► /jenkins/audit                                 │
└─────────────────────────────────────────────────────────────────────┘
```

## Key Security Controls

| Layer | Control | Tool |
|---|---|---|
| Code | Static analysis | Bandit |
| Dependencies | CVE audit | pip-audit |
| Container/FS | Vulnerability scan | Trivy |
| IaC | Policy enforcement | Conftest + OPA |
| Supply chain | SBOM generation | Syft (CycloneDX) |
| Infrastructure | Secure-by-default config | Terraform modules |
| Runtime | Behavioral monitoring | auditd |
| Alerting | Real-time notification | Slack webhook |
