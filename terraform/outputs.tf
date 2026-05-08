output "jenkins_public_ip" {
  description = "Public IP of the Jenkins server"
  value       = module.jenkins_ec2.public_ip
}

output "jenkins_url" {
  description = "Jenkins web UI URL"
  value       = "http://${module.jenkins_ec2.public_ip}:8080"
}

output "jenkins_sg_id" {
  description = "Security group ID attached to Jenkins"
  value       = module.security_groups.jenkins_sg_id
}

output "iam_role_arn" {
  description = "IAM role ARN for Jenkins instance"
  value       = module.iam.jenkins_role_arn
}
