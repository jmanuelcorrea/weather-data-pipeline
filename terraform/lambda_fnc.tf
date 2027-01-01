
# Rol IAM para que Lambda pueda ejecutarse
resource "aws_iam_role" "lambda_role_pi" {
  name = "et02_pi_mi_lambda_role_terraform"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Permisos básicos de logs en CloudWatch
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_role_pi.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}


resource "aws_iam_policy" "lambda_s3_pol_pi_tf" {
    name = "lambda-s3-access-pi-tf"
    policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Action = [
                    "s3:GetObject",
                    "s3:PutObject",
                ]
                Resource = [
                    "${module.s3_data_lake["bronze"].bucket_arn}/*",
                ]
            }
        ]
    })
}

resource "aws_iam_role_policy_attachment" "lambda_s3_acc_pol_pi_tf" {
    role = aws_iam_role.lambda_role_pi.name
    policy_arn = aws_iam_policy.lambda_s3_pol_pi_tf.arn
}


# Empaquetar el código en ZIP
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/code/lambda_function.py"
  output_path = "${path.module}/code/function.zip"
}

# Función Lambda
resource "aws_lambda_function" "pi-lambda-bronze" {
  function_name    = "et02-jmch-pi-lambda-bronze_weather_terraform"
  role             = aws_iam_role.lambda_role_pi.arn
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  # Formato: nombre_del_archivo.nombre_de_la_funcion
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.13" 
  timeout          = 60
}
