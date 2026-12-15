resource "aws_iam_role" "workstation" {
  name = "${var.project}-${var.environment}-workstation"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "workstation" {
  role       = aws_iam_role.workstation.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_instance_profile" "workstation" {
  name = "${var.project}-${var.environment}-workstation"
  role = aws_iam_role.workstation.name
}