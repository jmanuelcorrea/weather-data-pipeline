import json
import urllib.request
import boto3
from datetime import datetime, timezone
from zoneinfo import ZoneInfo


s3=boto3.client('s3')
BUCKET_NAME="et02-jmch-pi-bronze-terraform"

def lambda_handler(event, context):
    #catalogo de localidades
    texto = """CVEGEO,NOM_ENT,NOM_MUN,NOM_LOC,LAT_DECIMAL,LON_DECIMAL
    270040001,TABASCO,CENTRO,VILLAHERMOSA,17.987837,-92.919415
    270040213,TABASCO,CENTRO,CORONEL TRACONIS (GUERRERO 3RA. SECCION),17.938485,-92.801913
    270040098,TABASCO,CENTRO,GONZALEZ 1RA. SECCION,17.969417,-93.062783
    270020001,TABASCO,CARDENAS,CARDENAS,17.98943,-93.376855
    270050001,TABASCO,COMALCALCO,COMALCALCO,18.266048,-93.225017"""
    lineas = texto.strip().splitlines()
    encabezados = lineas[0].split(",")

    # Empareja cada encabezado con el valor de cada renglón
    datos = [dict(zip(encabezados, linea.split(","))) for linea in lineas[1:]]

    execution_id = event["execution_id"]  
    print(f"Procesando execution_id: {execution_id}")
    
    resultado=""
    for fila in datos:
        #print(f"{fila['nombre']} tiene {fila['edad']} años")

        #genera el nombre del archivo con la fecha y hora actual
        utc_ahora = datetime.now(timezone.utc)
        mx_ahora = datetime.now(ZoneInfo("America/Mexico_City"))
        formato = mx_ahora.strftime("%d-%m-%Y-%H-%M-%S")
        key=f"data/{execution_id}/{fila['CVEGEO'].strip()}.json"
        url = f"https://api.open-meteo.com/v1/forecast?latitude={fila['LAT_DECIMAL']}&longitude={fila['LON_DECIMAL']}&hourly=temperature_2m,apparent_temperature,precipitation,precipitation_probability"

        try:
            with urllib.request.urlopen(url, timeout=10) as response:
                data = json.loads(response.read().decode("utf-8"))
                data["extracted_at"] = datetime.now(timezone.utc).isoformat()
                data["CVEGEO"] = fila['CVEGEO'].strip()
                s3.put_object(
                    Bucket=BUCKET_NAME,
                    Key=key,
                    Body=json.dumps(data).encode('utf-8'),
                    ContentType='application/json'
                )


            resultado += f"Archivo {key} guardado exitosamente.\n"
            #return {
            #    "statusCode": 200,
            #    "body": json.dumps({
            #        "mensaje": "Datos obtenidos correctamente",
            #        "registros": len(data),
            #    }),
            #}
        except Exception as e:
            resultado += f"ERROR al procesar {key}: {str(e)}\n"
            return {"statusCode": 500, "body": json.dumps({"error": str(e), "mensaje": resultado})}
            

    return {
        "statusCode": 200,
        "body": json.dumps({
            "mensaje": resultado
        }),
    }
