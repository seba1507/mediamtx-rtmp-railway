# Imagen oficial de MediaMTX. Ya trae el binario y el ENTRYPOINT configurado.
FROM bluenviron/mediamtx:latest

# Reemplazamos la config por defecto por la nuestra (mínima y explícita).
# La imagen oficial lee /mediamtx.yml automáticamente al arrancar.
COPY mediamtx.yml /mediamtx.yml

# Puertos internos que expone el contenedor:
#   1935 -> RTMP  (el importante: se publica por TCP Proxy en Railway)
#   8888 -> HLS   (HTTP, opcional para debug)
#   9997 -> API interna (opcional)
EXPOSE 1935 8888 9997

# No definimos CMD/ENTRYPOINT: la imagen oficial ya arranca MediaMTX.
