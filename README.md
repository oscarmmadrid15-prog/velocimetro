# Velocímetro GPS (Android)

App Android que usa el **GPS físico** del teléfono para medir la velocidad en tiempo real.
Tarea de "Programación asistida por IA" (UACH, Maestría en Estrategia Digital e Inteligencia Artificial).

## Qué hace
- Velocidad instantánea en un medidor de arco (verde a rojo), una lectura por segundo.
- Unidades: km/h, mph y m/s (se cambian al instante).
- Velocidad máxima, promedio, distancia recorrida y tiempo.
- Muestra la precisión del GPS y avisa si falta el permiso o si la ubicación está apagada.
- Botones Pausar/Reanudar y Reiniciar.

## Cómo funciona
- Flutter + paquete `geolocator`. Se fuerza el uso del receptor GPS del teléfono (`forceLocationManager`), no la ubicación por Wi-Fi/redes.
- La velocidad sale directo del GPS (efecto Doppler), no de derivar posiciones. Bajo 0.5 m/s se muestra 0 para quitar el ruido del GPS parado.
- La distancia solo suma en movimiento y con precisión de 30 m o mejor.

## Instalar el APK
1. Descarga `velocimetro-gps.apk` desde la última versión en **Releases** de este repositorio.
2. Envíalo por WhatsApp a un teléfono Android y ábrelo (acepta "instalar apps de origen desconocido" si lo pide).
3. Al abrir la app, permite la ubicación **Precisa**.
4. Para probar: sal al exterior con vista al cielo y camina o ve en un vehículo. Dentro de un edificio el GPS puede tardar o no encontrar señal.

## Compilar
El APK lo genera GitHub Actions al subir una etiqueta `v*` (ver `.github/workflows/apk.yml`).
En local (necesita Flutter): `bash tools/preparar.sh && flutter build apk --release`.
