# Weather Data Pipeline (AWS, Airflow y dbt)

Pipeline batch que extrae el pronóstico del tiempo de 5 localidades de México desde la API de [Open-Meteo](https://open-meteo.com/), lo procesa por capas y lo modela en Amazon Redshift Serverless.

## Arquitectura

![Arquitectura del pipeline](docs/arquitectura.jpg)

## Tecnologías

| Componente | Herramienta |
|---|---|
| Extracción | AWS Lambda (Python) |
| Almacenamiento | Amazon S3 |
| Transformación | AWS Glue (PySpark) |
| Data warehouse | Amazon Redshift Serverless |
| Modelado y pruebas | dbt (dbt-redshift) |
| Orquestación | Apache Airflow con Astro CLI (Docker) |
| Infraestructura como código | Terraform |

## Flujo del pipeline

El DAG `weather_pipeline` se ejecuta manualmente y tiene 4 tareas:

1. **Lambda:** consulta la API y guarda un JSON por localidad en `bronze/data/<execution_id>/`.
2. **Glue:** aplana los arreglos horarios y escribe Parquet en `silver/data_weather/<execution_id>/`.
3. **Carga a Redshift:** `S3ToRedshiftOperator` con `UPSERT` sobre la tabla `data_weather`.
4. **dbt build:** construye los modelos y ejecuta las pruebas.

## Modelo de datos

| Modelo | Tipo | Grano |
|---|---|---|
| `stg_weather__data_weather` | Vista | Localidad, hora pronosticada y fecha de extracción |
| `dim_localidad` | Tabla (desde seed) | Una fila por localidad (`cvegeo`, clave INEGI) |
| `dim_tiempo` | Tabla | Una fila por hora local |
| `fct_pronostico_horario` | Tabla | `cvegeo` + `fecha_hora` + `execution_date` |

Métricas: temperatura y sensación térmica (°C), precipitación (mm) y probabilidad de precipitación (%).

Pruebas de dbt: `not_null`, `unique`, `relationships` y combinación única del grano.

## Decisiones de diseño

- **Identificador de ejecución:** `execution_id` (`YYYY_MM_DD`) se deriva de `dag_run.run_after` en hora de `America/Mexico_City`. No cambia al reintentar las tareas.
- **Idempotencia:** las rutas en S3 se separan por `execution_id` y la carga a Redshift reemplaza los datos de esa fecha. Repetir una ejecución no duplica filas.
- **Historial de pronósticos:** se conserva un pronóstico por fecha de extracción; la última ejecución del día reemplaza a las anteriores.
- **Zona horaria:** la API entrega las horas en UTC y la capa de staging las convierte a hora local.
- **Dependencias aisladas:** dbt se instala en un entorno virtual propio dentro de la imagen de Airflow.

Resultado esperado por ejecución: 840 filas (5 localidades × 7 días × 24 horas).

## Estructura del repositorio

```
dags/       DAG de Airflow
lambda/     Código de extracción
glue/       Job de PySpark (bronze a silver)
sql/        DDL de la tabla de staging
include/dbt Proyecto de dbt
terraform/  Infraestructura y copia del código con los nombres de recursos de Terraform
```

## Cómo ejecutarlo

### Requisitos

- Cuenta de AWS, Docker y Astro CLI.
- Buckets S3 bronze y silver, función Lambda, job de Glue y Redshift Serverless creados con sus permisos IAM.
- Los nombres de los recursos están definidos en el código; ajústalos a los tuyos.

### Pasos

1. Crea el esquema en Redshift y ejecuta `sql/create_data_weather.sql`.
2. Publica el código de `lambda/` y `glue/` en sus servicios.
3. Crea `include/dbt/profiles.yml` (excluido de Git):

```yaml
sem11_proyecto_integrador:
  target: dev
  outputs:
    dev:
      type: redshift
      host: <workgroup>.<cuenta>.<region>.redshift-serverless.amazonaws.com
      port: 5439
      user: <usuario>
      password: <contraseña>
      dbname: dev
      schema: <esquema>
      threads: 4
```

4. Instala los paquetes de dbt con `dbt deps` desde un entorno local con dbt, dentro de `include/dbt/sem11_proyecto_integrador`.
5. Define las credenciales de AWS en `.env` y ejecuta `astro dev start`.
6. En Airflow, crea la conexión `redshift_default`.
7. Ejecuta el DAG `weather_pipeline`.


## Despliegue con Terraform

Alternativa a la creación manual. La carpeta `terraform/` crea los buckets S3, la función Lambda, el job de Glue, Redshift Serverless, el security group y los roles y políticas IAM.

### Requisitos previos

- Bucket y tabla de DynamoDB para el state remoto (ajusta `backend.tf`).
- Las variables `environment`, `my_ip` y `redshift_password`, en `terraform.tfvars` (excluido de Git) o como `TF_VAR_<nombre>`.

### Pasos

1. Desde `terraform/`, ejecuta `terraform init`, `terraform plan` y `terraform apply`.
2. En el Redshift creado, crea el esquema y ejecuta `sql/create_data_weather.sql`.
3. En Airflow, crea la conexión `redshift_terraform` con el valor del output `redshift_endpoint`.
4. En `include/dbt/profiles.yml`, agrega el target `tf` con los datos del nuevo Redshift.
5. El usuario de AWS que usa Airflow necesita permisos para ejecutar la Lambda y el job de Glue, leer el bucket silver y acceder al resto de recursos del pipeline.
6. Ejecuta el DAG `weather_pipeline_tf`.
7. Al terminar, ejecuta `terraform destroy`. Elimina también los datos de los buckets y de Redshift.