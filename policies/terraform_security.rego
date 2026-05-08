package terraform.security

import future.keywords.if
import future.keywords.in

# Deny EC2 instances without encrypted root volumes
deny[msg] if {
    resource := input.resource.aws_instance[name]
    not resource.root_block_device.encrypted
    msg := sprintf("EC2 instance '%s' must have an encrypted root volume", [name])
}

# Deny security groups with 0.0.0.0/0 ingress on sensitive ports
deny[msg] if {
    resource  := input.resource.aws_security_group[name]
    ingress   := resource.ingress[_]
    ingress.cidr_blocks[_] == "0.0.0.0/0"
    ingress.from_port <= 22
    ingress.to_port   >= 22
    msg := sprintf("Security group '%s' allows SSH (22) from 0.0.0.0/0", [name])
}

deny[msg] if {
    resource  := input.resource.aws_security_group[name]
    ingress   := resource.ingress[_]
    ingress.cidr_blocks[_] == "0.0.0.0/0"
    ingress.from_port <= 8080
    ingress.to_port   >= 8080
    msg := sprintf("Security group '%s' allows Jenkins UI (8080) from 0.0.0.0/0", [name])
}

# Require IMDSv2 (http_tokens = required)
deny[msg] if {
    resource := input.resource.aws_instance[name]
    metadata := resource.metadata_options
    metadata.http_tokens != "required"
    msg := sprintf("EC2 instance '%s' must enforce IMDSv2 (http_tokens=required)", [name])
}

# Deny IAM policies with wildcard actions
deny[msg] if {
    resource := input.resource.aws_iam_policy[name]
    policy   := json.unmarshal(resource.policy)
    statement := policy.Statement[_]
    statement.Effect == "Allow"
    statement.Action == "*"
    msg := sprintf("IAM policy '%s' grants wildcard (*) actions — use least privilege", [name])
}

# Require tags on all EC2 instances
required_tags := {"Name", "Environment", "ManagedBy"}

deny[msg] if {
    resource := input.resource.aws_instance[name]
    missing  := required_tags - {k | resource.tags[k]}
    count(missing) > 0
    msg := sprintf("EC2 instance '%s' is missing required tags: %v", [name, missing])
}
