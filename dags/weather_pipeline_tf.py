from airflow.sdk import dag, task
from airflow.providers.amazon.aws.hooks.s3 import S3Hook

from datetime import datetime
from zoneinfo import ZoneInfo
from airflow.models import DAG
from airflow.providers.amazon.aws.transfers.s3_to_redshift import S3ToRedshiftOperator
from airflow.providers.amazon.aws.operators.lambda_function import (
    LambdaInvokeFunctionOperator,
)
from airflow.providers.amazon.aws.operators.glue import GlueJobOperator
from airflow.providers.standard.operators.python import PythonOperator
import json
from airflow.providers.standard.operators.bash import BashOperator

with DAG(
    dag_id="weather_pipeline_tf",
    schedule=None,
    start_date=datetime(2023,1,1),
    max_active_runs=1,
    catchup=False,
    user_defined_macros={"ZoneInfo": ZoneInfo}
) as dag:


    invoke_lambda_function = LambdaInvokeFunctionOperator(
        task_id="invoke_lambda_function",
        function_name="et02-jmch-pi-lambda-bronze_weather_terraform",
        payload=json.dumps({
            "execution_id": "{{ dag_run.run_after.astimezone(ZoneInfo('America/Mexico_City')).strftime('%Y_%m_%d') }}"
        }),
    )

    submit_glue_job = GlueJobOperator(
        task_id="submit_glue_job",
        job_name="et02-jmch-pi-gluejob-bronze-silver-weather_tf",
        script_args={
            "--execution_id": "{{ dag_run.run_after.astimezone(ZoneInfo('America/Mexico_City')).strftime('%Y_%m_%d') }}"
        }
    )

    s3_to_redshift_task = S3ToRedshiftOperator(
        task_id="s3_to_redshift_task",
        schema="et02_jmch_pi_redshiftschema",
        table="data_weather",
        s3_bucket="et02-jmch-pi-silver-terraform",
        s3_key="data_weather/{{ dag_run.run_after.astimezone(ZoneInfo('America/Mexico_City')).strftime('%Y_%m_%d') }}/",
        redshift_conn_id="redshift_terraform",
        copy_options=["FORMAT AS PARQUET"],
        method = "UPSERT",
        upsert_keys = ["execution_id"]
    )

    bash_dbt_build = BashOperator(
        task_id="bash_dbt_build",
        bash_command="/usr/local/airflow/dbt_venv/bin/dbt build --project-dir /usr/local/airflow/include/dbt/sem11_proyecto_integrador --profiles-dir /usr/local/airflow/include/dbt --log-path /tmp/dbt_logs --target-path /tmp/dbt_target  --target tf"
    )
    
    invoke_lambda_function >> submit_glue_job >> s3_to_redshift_task >> bash_dbt_build