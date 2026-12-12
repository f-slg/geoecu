"""Guarda el nivel horario de H0371 o, con --lluvia, dos pluviómetros cercanos."""

import argparse
import csv
import json
import math
from datetime import datetime, timezone
from pathlib import Path
from tempfile import NamedTemporaryFile
from urllib.error import URLError
from urllib.request import Request, urlopen


def leer_serie(estacion, parametro):
    url = "https://inamhi.gob.ec/api_rest/station_data_hour/get_data_hour/"
    datos = {"id_estacion": estacion, "table_names": [parametro], "id_aplication": 1}
    consulta = Request(
        url, data=json.dumps(datos).encode(), headers={"Content-Type": "application/json"}
    )
    for intento in range(2):
        try:
            with urlopen(consulta, timeout=18) as respuesta:
                series = json.load(respuesta)
            break
        except (TimeoutError, URLError) as error:
            if intento or getattr(error, "code", None) not in (None, 502, 503, 504):
                raise
    if len(series) != 1:
        raise ValueError("Se esperaba una serie del visor INAMHI.")
    serie = series[0]
    if str(serie["id_estacion"]) != str(estacion) or serie["nemonico"] != parametro:
        raise ValueError(f"El visor INAMHI devolvió otra serie para {estacion}.")

    registros = []
    for fila in serie["data"]:
        hora = datetime.fromisoformat(fila["fecha_toma_dato"])
        valor = None if fila["valor"] is None else float(fila["valor"])
        if hora.utcoffset() is None or (valor is not None and not math.isfinite(valor)):
            raise ValueError("Se encontró una fecha sin zona horaria o un valor no finito.")
        registros.append((hora.astimezone(timezone.utc), valor))
    registros.sort(key=lambda fila: fila[0])
    if not any(v is not None for _, v in registros) or len({h for h, _ in registros}) != len(registros):
        raise ValueError("La serie está vacía o incluye horas repetidas.")
    return registros


def guardar_serie(codigo, prefijo, variable, registros):
    carpeta = Path("data-raw/build/piloto-h0371")
    carpeta.mkdir(parents=True, exist_ok=True)
    primera, ultima = registros[0][0], registros[-1][0]
    horas = int((ultima - primera).total_seconds() // 3600) + 1
    destino = carpeta / f"{codigo.lower()}_{prefijo}_{ultima:%Y%m%dT%H%MZ}.csv"
    with NamedTemporaryFile(dir=carpeta, mode="w", encoding="utf-8",
                            newline="", delete=False) as archivo:
        temporal = Path(archivo.name)
        try:
            escritor = csv.writer(archivo)
            escritor.writerow(("estacion", "fecha_utc", variable))
            escritor.writerows(
                (codigo, hora.isoformat().replace("+00:00", "Z"), valor)
                for hora, valor in registros
            )
            archivo.close()
            temporal.replace(destino)
        finally:
            temporal.unlink(missing_ok=True)
    validos = sum(v is not None for _, v in registros)
    print(f"{codigo}: {validos} valores en {horas} horas, de {primera.isoformat()} a {ultima.isoformat()}.")
    print(destino)


if __name__ == "__main__":
    opciones = argparse.ArgumentParser(description=__doc__)
    opciones.add_argument("--lluvia", action="store_true",
                          help="guarda la precipitación horaria de M0391 y M1107")
    args = opciones.parse_args()
    if args.lluvia:
        for codigo, estacion in (("M0391", 65013), ("M1107", 63497)):
            lluvia = leer_serie(estacion, "017140801h")
            if any(v is not None and v < 0 for _, v in lluvia):
                raise ValueError(f"Precipitación negativa en {codigo}.")
            guardar_serie(codigo, "lluvia_horaria", "precipitacion_mm", lluvia)
    else:
        nivel = leer_serie(61826, "014100401h")
        guardar_serie("H0371", "nivel_horario", "nivel_m", nivel)
