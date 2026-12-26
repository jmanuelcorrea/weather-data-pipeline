select
    latitude  , 
    longitude  , 
    elevation  , 
    CONVERT_TIMEZONE('UTC', 'America/Mexico_City', extracted_at) AS extracted_at_local ,
    cvegeo , 
    CONVERT_TIMEZONE('UTC', 'America/Mexico_City', hly_time) AS hly_time_local   , 
    hly_temperature_2m  , 
    hly_apparent_temperature  , 
    hly_precipitation  , 
    hly_precipitation_probability  ,
    CONVERT_TIMEZONE('UTC', 'America/Mexico_City', processed_at) AS processed_at_local   ,
    TO_DATE(execution_id, 'YYYY_MM_DD') AS execution_date 
from {{ source('et02_jmch_pi_redshiftschema', 'data_weather') }}