package pipeline.security

import future.keywords.if

# Block pipeline runs if critical CVEs exceed threshold
deny[msg] if {
    input.scan_results.critical > 0
    msg := sprintf(
        "Pipeline blocked: %d critical CVE(s) found — remediate before merging",
        [input.scan_results.critical]
    )
}

# Require SBOM to exist before deploy stage
deny[msg] if {
    input.stage == "deploy"
    not input.artifacts["sbom.json"]
    msg := "Deploy blocked: SBOM (sbom.json) was not generated in this pipeline run"
}

# Require all scans to have run
required_scans := {"sast", "container", "dependency", "iac"}

deny[msg] if {
    ran    := {s | input.completed_stages[s]}
    missing := required_scans - ran
    count(missing) > 0
    msg := sprintf("Pipeline incomplete: missing scans %v", [missing])
}
