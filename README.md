# Servidor RTMP con MediaMTX (para Insta360 X3 "360 Live" → Railway)

Servidor RTMP mínimo basado en **MediaMTX** (imagen oficial `bluenviron/mediamtx`).
Recibe un stream RTMP (por ejemplo desde la app **Insta360** en modo **360 Live**,
equirectangular 2:1) y lo reenvía a cualquier lector (OBS, VLC, TouchDesigner).

- Publicar (la cámara/app **envía**):
  `rtmp://HOST:PUERTO/live/insta360`
- Leer (OBS/VLC/TD **reciben** lo mismo):
  `rtmp://HOST:PUERTO/live/insta360`
- HLS opcional para debug por navegador:
  `http://HOST:PUERTO_HLS/live/insta360/index.m3u8`

> El path (`live/insta360`) es dinámico: puedes usar el que quieras. `all_others`
> en la config acepta **cualquier** path como publisher, sin autenticación.

---

## Archivos del proyecto

| Archivo              | Para qué sirve |
|----------------------|----------------|
| `Dockerfile`         | Construye la imagen a partir de `bluenviron/mediamtx:latest` y le copia nuestra config. Railway usa esto. |
| `mediamtx.yml`       | Config explícita y mínima: RTMP en `:1935`, HLS en `:8888`, logs en `debug`, `all_others` como publisher dinámico. |
| `docker-compose.yml` | Solo para **probar en local** (mapea 1935/8888/9997). Railway NO lo usa. |
| `.dockerignore`      | Evita meter el binario `.exe` y basura local dentro de la imagen. |
| `.gitignore`         | Evita subir `mediamtx.exe` / certificados al repo de GitHub. |
| `README.md`          | Este documento. |

> Nota: la carpeta también contiene `mediamtx.exe`, `auto.crt`, `auto.key` y el
> `LICENSE` del MediaMTX que descargaste para Windows. **No son necesarios** para
> el deploy (los ignora `.gitignore`/`.dockerignore`). El `.exe` te sirve para
> pruebas locales sin Docker (ver más abajo).

---

## Qué hace `mediamtx.yml` (resumen)

```yaml
logLevel: debug            # logs detallados -> diagnóstico rápido
logDestinations: [stdout]  # salen por stdout -> visibles en Railway

rtmp: yes
rtmpAddress: :1935         # RTMP en el puerto interno 1935
rtmpEncryption: "no"

hls: yes
hlsAddress: :8888          # HLS (HTTP) en 8888, opcional para debug

rtsp: no                   # protocolos que no usamos, apagados
webrtc: no
srt: no

paths:
  all_others:
    source: publisher      # cualquier path acepta publishers dinámicos
```

---

## A) Prueba LOCAL

Tienes dos formas. La recomendada es Docker (idéntica a Railway).

### A.1 — Con Docker (recomendado)

Requiere Docker Desktop corriendo.

```bash
# 1. Construir y levantar
docker compose up --build

# (o sin compose)
# docker build -t mediamtx-rtmp .
# docker run --rm -p 1935:1935 -p 8888:8888 -p 9997:9997 mediamtx-rtmp
```

Deberías ver en consola algo como:
```
INF MediaMTX ... started
INF [RTMP] listener opened on :1935
INF [HLS] listener opened on :8888
```

### A.2 — Sin Docker, usando el binario Windows que ya tienes

En la carpeta del proyecto:
```powershell
.\mediamtx.exe
```
Levanta con `mediamtx.yml` de esta misma carpeta (mismos puertos).

### A.3 — Publicar un stream de prueba desde OBS

1. OBS → **Settings → Stream**
2. **Service:** `Custom...`
3. **Server:** `rtmp://localhost:1935/live`
4. **Stream Key:** `test`
5. **Start Streaming**.

En los logs de MediaMTX debe aparecer algo como:
```
INF [RTMP] [conn 127.0.0.1:xxxxx] is publishing to path 'live/test', 1 track (H264)
```

> Sin OBS puedes probar con FFmpeg:
> ```bash
> ffmpeg -re -stream_loop -1 -i archivo.mp4 -c copy -f flv rtmp://localhost:1935/live/test
> ```

### A.4 — Leer el stream

**En VLC:** Media → Abrir ubicación de red →
```
rtmp://localhost:1935/live/test
```

**En OBS (como fuente):** añade **Media Source**, desmarca "Local File", y en Input:
```
rtmp://localhost:1935/live/test
```

**Por HLS en el navegador/VLC (debug):**
```
http://localhost:8888/live/test/index.m3u8
```

**Chequear estado por la API:**
```
http://localhost:9997/v3/paths/list
```

---

## B) Deploy en RAILWAY

### B.1 — Subir a GitHub

```bash
git init
git add .
git commit -m "MediaMTX RTMP server para Railway"
git branch -M main
git remote add origin https://github.com/TU_USUARIO/TU_REPO.git
git push -u origin main
```

(`mediamtx.exe` y los certs quedan fuera gracias a `.gitignore`.)

### B.2 — Crear el proyecto en Railway

1. [railway.app](https://railway.app) → **New Project** → **Deploy from GitHub repo**.
2. Elige tu repo. Railway detecta el `Dockerfile` y construye la imagen.
3. Espera a que el build termine y el servicio quede en **Active**.

### B.3 — Exponer RTMP con TCP Proxy (¡clave!)

RTMP **no** funciona por el dominio HTTP de Railway (`*.up.railway.app` es HTTP/HTTPS).
Hay que abrir un **TCP Proxy** al puerto interno **1935**:

1. Servicio → **Settings → Networking**.
2. Sección **TCP Proxy** → **Add TCP Proxy**.
3. **Application/Target Port:** `1935`.
4. Railway te devuelve un host + puerto público, por ejemplo:
   ```
   xxxx.proxy.rlwy.net:12345
   ```

Ese `host:puerto` es tu endpoint RTMP público.

### B.4 — URLs finales

**Publicar desde la app Insta360:**
```
rtmp://xxxx.proxy.rlwy.net:12345/live/insta360
```

Si la app pide **RTMP URL** y **Stream Key** por separado:
```
RTMP URL:   rtmp://xxxx.proxy.rlwy.net:12345/live
Stream Key: insta360
```

**Leer desde OBS / VLC / TouchDesigner:**
```
rtmp://xxxx.proxy.rlwy.net:12345/live/insta360
```

### B.5 — HLS en Railway (opcional)

El HLS vive en el puerto interno **8888** (HTTP). Para exponerlo tienes dos vías:

- **Otro TCP Proxy** al puerto `8888` → `http://otro-host.proxy.rlwy.net:PUERTO/live/insta360/index.m3u8`
- **Dominio HTTP público** de Railway apuntando al **Target Port `8888`**
  (Settings → Networking → *Public Networking / Generate Domain*, target port 8888)
  → `https://tu-servicio.up.railway.app/live/insta360/index.m3u8`

> El foco principal es RTMP por TCP Proxy. El HLS es solo para debug rápido.

---

## C) Validar en los logs de Railway

Con `logLevel: debug`, cuando la Insta360 empiece a publicar deberías ver en
**Deployments → Logs** algo como:

```
INF [RTMP] [conn X.X.X.X:xxxxx] opened
INF [RTMP] [conn X.X.X.X:xxxxx] is publishing to path 'live/insta360', 1 track (H264)
```

Y cuando OBS/VLC/TD se conecten a leer:
```
INF [RTMP] [conn Y.Y.Y.Y:yyyyy] is reading from path 'live/insta360'
```

Si **no** aparece el publisher:

- Confirma que la app Insta360 está en modo **"360 Live"** y **NO** "Reframe Live".
- Confirma que usas el **host y puerto del TCP Proxy**, no `*.up.railway.app`.
- Verifica que la app acepta **puerto custom** (ej. `:12345`). Algunas apps solo
  aceptan `rtmp://.../` sin puerto explícito → en ese caso el TCP Proxy no sirve
  tal cual y tendrías que testear con OBS primero para descartar red.
- Prueba primero publicar desde **OBS** hacia el endpoint de Railway para aislar
  si el problema es la red o la app.

---

## D) TouchDesigner

Método directo:

- Nodo **Video Stream In TOP**.
- **Protocol:** RTMP (o "Video Stream In" según versión).
- **Address / URL:**
  ```
  rtmp://xxxx.proxy.rlwy.net:12345/live/insta360
  ```

Si TouchDesigner no lee bien el RTMP directo (pasa a menudo con streams 360),
usa **OBS como puente**:

```
RTMP (Railway)
   → OBS  (Media Source con la URL RTMP)
      → OBS Virtual Camera  (Start Virtual Camera)
         → TouchDesigner  (Video Device In TOP → selecciona "OBS Virtual Camera")
```

Así TD recibe una webcam estándar y te evitas los problemas de decodificación RTMP.

---

## Notas / recordatorios

- **No** uses `*.up.railway.app` para RTMP (eso es HTTP/HTTPS). Usa el **TCP Proxy**.
- Sin autenticación: cualquiera con el host:puerto puede publicar/leer. Es una
  prueba técnica; si lo dejas arriba, agrega auth en `mediamtx.yml` más adelante.
- El formato de imagen (equirectangular 2:1) lo define la **app Insta360 en "360 Live"**;
  MediaMTX solo transporta el stream, no lo reprocesa.
