output "jenkins_role_arn" {
  value = aws_iam_role.jenkins.arn
}

output "jenkins_profile_name" {
  value = aws_iam_instance_profile.jenkins.name
}
