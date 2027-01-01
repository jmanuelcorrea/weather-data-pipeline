resource "aws_iam_role" "glue_service_role_tf" {
    name = "glue-svc-role-sem11-pi-tf-${var.environment}"
    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Action = "sts:AssumeRole"
                Effect = "Allow"
                Principal = {
                    Service = "glue.amazonaws.com"
                }
            }
        ]
    })
    tags = {
        Name = "glue-service-role-sem11-pi-tf-${var.environment}"
        Environment = var.environment
    }
}

resource "aws_iam_role_policy_attachment" "glue-service-role-sem11-pi-tf-pol" {
    role =  aws_iam_role.glue_service_role_tf.name
    policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_policy" "glue_s3_pol_pi_tf" {
    name = "glue-s3-access-pi-tf"
    policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Action = [
                    "s3:GetObject",
                    "s3:PutObject",
                    "s3:ListObject",
                    "s3:DeleteObject",
                ]
                Resource = [
                    "${module.s3_data_lake["bronze"].bucket_arn}/*",
                    "${module.s3_data_lake["code"].bucket_arn}/*",
                    "${module.s3_data_lake["silver"].bucket_arn}/*"
                ]
            }
        ]
    })
}

resource "aws_iam_role_policy_attachment" "glue_s3_acc_pol_pi_tf" {
    role = aws_iam_role.glue_service_role_tf.name
    policy_arn = aws_iam_policy.glue_s3_pol_pi_tf.arn
}

#et02-jmch-pi-gluejob-bronze-silver-weather


