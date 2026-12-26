FROM astrocrpublic.azurecr.io/runtime:3.4-1

# Crea un entorno virtual aislado para dbt e instala ahí las mismas versiones de WSL
RUN python -m venv /usr/local/airflow/dbt_venv && \
    /usr/local/airflow/dbt_venv/bin/pip install --no-cache-dir dbt-core==1.12.4 dbt-redshift==1.11.1