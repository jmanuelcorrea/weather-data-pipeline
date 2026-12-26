{{  config(materialized='table'  )  }}

select
    cvegeo,
    hly_time_local as fecha_hora,
    execution_date, 
    hly_temperature_2m  , 
    hly_apparent_temperature  , 
    hly_precipitation  , 
    hly_precipitation_probability ,
    extracted_at_local
from 
    {{ ref('stg_weather__data_weather') }}