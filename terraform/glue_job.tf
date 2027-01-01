# 2. Glue ETL Job
resource "aws_glue_job" "etl_job_sem11_pi_tf" {
  name     = "et02-jmch-pi-gluejob-bronze-silver-weather_tf"
  role_arn = aws_iam_role.glue_service_role_tf.arn

  command {
    name            = "glueetl"
    script_location = "s3://${module.s3_data_lake["code"].bucket_id}/bronze_to_silver_script_sem11_pi.py"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                    = "python"
    "--continuous-log-logGroup"          = "/aws-glue/jobs/${var.environment}"
    "--enable-continuous-cloudwatch-log" = "true"
    "--RAW_BUCKET"                      = module.s3_data_lake["bronze"].bucket_id
    "--PROCESSED_BUCKET"                = module.s3_data_lake["bronze"].bucket_id
    "--additional-python-modules"  = "pg8000"
  }

  max_retries = 0
  timeout     = 60
  glue_version = "4.0"
  worker_type  = "G.1X"
  number_of_workers = 2

  tags = {
    Name        = "et02-jmch-pi-gluejob-bronze-silver-weather_tf"
    Environment = var.environment
  }
}


resource "aws_s3_object" "upload_etl_script" {
  bucket = module.s3_data_lake["code"].bucket_id
  key    = "bronze_to_silver_script_sem11_pi.py"
  source = "${path.module}/code/bronze_to_silver.py"
  etag   = filemd5("${path.module}/code/bronze_to_silver.py")
}