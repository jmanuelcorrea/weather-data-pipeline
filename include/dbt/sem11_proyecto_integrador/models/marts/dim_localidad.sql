{{  config(materialized='table'  )  }}

select
    cvegeo,nom_ent,nom_mun,nom_loc,lat_decimal,lon_decimal
from 
    {{ ref('locations') }}
