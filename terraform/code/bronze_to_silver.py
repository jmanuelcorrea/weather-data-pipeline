import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.sql import functions as sf
from pyspark.sql.functions import current_timestamp, col



## @params: [JOB_NAME]
args = getResolvedOptions(sys.argv, ['JOB_NAME',  "execution_id"])

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args['JOB_NAME'], args)

try:
    # TODO: write code...
    df_raw = spark.read.option("multiline", "true").json(f"s3://et02-jmch-pi-bronze-terraform/data/{args['execution_id']}")
    df_raw.printSchema()
    print("=" * 50)
    
    df_raw = df_raw.select( 
        "latitude"        
        , "longitude"        
        ,"generationtime_ms"        
        ,"utc_offset_seconds"        
        ,"timezone"        
        ,"timezone_abbreviation"        
        ,"elevation"        
        , col("hourly_units.time").alias("hu_time")
        , col("hourly_units.temperature_2m").alias("hu_temperature_2m")
        , col("hourly_units.apparent_temperature"	).alias("hu_apparent_temperature")
        , col("hourly_units.precipitation"	).alias("hu_precipitation")
        , col("hourly_units.precipitation_probability"	).alias("hu_precipitation_probability")
        ,"extracted_at"
        ,"CVEGEO"
        ,sf.explode(
            sf.arrays_zip(
                    col("hourly.time").alias("hly_time"),
                    col("hourly.temperature_2m").alias("hly_temperature_2m"),
                    col("hourly.apparent_temperature").alias("hly_apparent_temperature"),
                    col("hourly.precipitation").alias("hly_precipitation"),
                    col("hourly.precipitation_probability").alias("hly_precipitation_probability")
                )
            ).alias("h")
        ).select(
        "latitude", "longitude", "generationtime_ms", "utc_offset_seconds",
        "timezone", "timezone_abbreviation", "elevation"
        ,"hu_time", "hu_temperature_2m", "hu_apparent_temperature", "hu_precipitation", "hu_precipitation_probability","extracted_at"
        ,"CVEGEO"
        , "h.*"
        )
        
    df_raw = df_raw.withColumn("hly_time", sf.to_timestamp(sf.col("hly_time") , "yyyy-MM-dd'T'HH:mm" )).withColumn("processed_at",  current_timestamp() ).withColumn("extracted_at", sf.to_timestamp(sf.col("extracted_at") )).withColumn("execution_id",  sf.lit(args["execution_id"]) )
    df_raw.show( truncate=False)   
    print(f"Total encontrados={df_raw.count()}" )
    df_raw.printSchema()
    df_raw.write.mode("overwrite").parquet(f"s3://et02-jmch-pi-silver-terraform/data_weather/{args['execution_id']}")
    print("ATENCION en el job se ejecuto")

except Exception as e:
    info = {
        "tipo": type(e).__name__,
        "modulo": type(e).__module__,
        "mensaje": str(e),
        "args": e.args,
        "notas": getattr(e, "__notes__", []),
        "causa": repr(e.__cause__),          # por 'raise ... from ...'
        "contexto": repr(e.__context__)    # error previo durante el manejo
    }
    print(info)
    print(f"Error en el job. {str(e)}")
    raise e



job.commit()
