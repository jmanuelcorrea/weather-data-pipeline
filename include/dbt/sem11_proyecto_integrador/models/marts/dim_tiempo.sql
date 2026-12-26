{{  config(materialized='table'  )  }}

WITH data_distinct_weather AS (
    SELECT distinct hly_time_local FROM {{ ref('stg_weather__data_weather') }}
)

select
    hly_time_local as fecha_hora,
    hly_time_local::DATE as fecha,
    EXTRACT(YEAR FROM  hly_time_local)::INT as anio,
    EXTRACT(MONTH FROM  hly_time_local)::INT as mes,
    EXTRACT(DAY FROM  hly_time_local)::INT as dia,
    EXTRACT(HOUR FROM  hly_time_local)::INT as hora,
    EXTRACT(DOW FROM  hly_time_local)::INT as dia_semana
from 
    data_distinct_weather