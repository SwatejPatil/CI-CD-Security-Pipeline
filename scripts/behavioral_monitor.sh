#!/bin/bash
# Real-time behavioral monitoring using auditd rules.
# Run once on the Jenkins server to install detection rules.
set -euo pipefail

ALERT_LOG="/var/log/security-alerts.log"
AUDIT_RULES_FILE="/etc/audit/rules.d/jenkins-security.rules"

log() { echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] $*" | tee -a "$ALERT_LOG"; }

install_audit_rules() {
    log "Installing auditd rules..."

    cat > "$AUDIT_RULES_FILE" <<'RULES'
# Monitor Jenkins workspace writes
-w /var/lib/jenkins/workspace -p wa -k jenkins_workspace

# Detect privilege escalation attempts
-a always,exit -F arch=b64 -S setuid -S setgid -k privesc_attempt
-a always,exit -F arch=b64 -S ptrace -k ptrace_attempt

# Monitor /etc/passwd and /etc/shadow modifications
-w /etc/passwd  -p wa -k credential_modification
-w /etc/shadow  -p wa -k credential_modification
-w /etc/sudoers -p wa -k sudoers_modification

# Detect outbound connections from Jenkins (unusual ports)
-a always,exit -F arch=b64 -S connect -k outbound_connection

# Monitor Terraform state file access
-w /var/lib/jenkins -p r -F auid!=0 -k terraform_state_access

# Detect execution of suspicious binaries
-a always,exit -F arch=b64 -S execve -F path=/usr/bin/curl   -k suspicious_exec
-a always,exit -F arch=b64 -S execve -F path=/usr/bin/wget   -k suspicious_exec
-a always,exit -F arch=b64 -S execve -F path=/bin/nc         -k suspicious_exec
RULES

    auditctl -R "$AUDIT_RULES_FILE"
    log "Audit rules installed: $(auditctl -l | wc -l) active rules"
}

watch_alerts() {
    log "Starting behavioral alert watcher..."
    # Tail audit log and fire alerts on high-risk keys
    tail -F /var/log/audit/audit.log | while IFS= read -r line; do
        if echo "$line" | grep -qE 'key="(privesc_attempt|credential_modification|suspicious_exec)"'; then
            key=$(echo "$line" | grep -oP 'key="\K[^"]+')
            pid=$(echo "$line" | grep -oP 'pid=\K\d+')
            cmd=$(ps -p "$pid" -o cmd= 2>/dev/null || echo "unknown")
            log "[ALERT] key=$key pid=$pid cmd=$cmd"
            # In production: pipe to alert.py or CloudWatch
        fi
    done
}

case "${1:-install}" in
    install) install_audit_rules ;;
    watch)   watch_alerts ;;
    *) echo "Usage: $0 [install|watch]" ;;
esac
