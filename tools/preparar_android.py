#!/usr/bin/env python3
"""Ajusta el proyecto Android recién generado por `flutter create`:
permisos de ubicación, nombre de la app y lint que no bloquee el build release."""
import re, pathlib, sys

raiz = pathlib.Path(__file__).resolve().parent.parent / "android"
manifest = raiz / "app/src/main/AndroidManifest.xml"
txt = manifest.read_text()
permisos = [
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
]
for p in permisos:
    if p not in txt:
        txt = txt.replace("<application", f'<uses-permission android:name="{p}"/>\n    <application', 1)
txt = re.sub(r'android:label="[^"]*"', 'android:label="Velocímetro GPS"', txt, count=1)
manifest.write_text(txt)

kts = raiz / "app/build.gradle.kts"
groovy = raiz / "app/build.gradle"
if kts.exists():
    g = kts.read_text()
    if "checkReleaseBuilds" not in g:
        g = g.replace("    buildTypes {", '''    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    buildTypes {''', 1)
        kts.write_text(g)
elif groovy.exists():
    g = groovy.read_text()
    if "checkReleaseBuilds" not in g:
        g = g.replace("    buildTypes {", '''    lint {
        checkReleaseBuilds false
        abortOnError false
    }

    buildTypes {''', 1)
        groovy.write_text(g)
else:
    sys.exit("No se encontró android/app/build.gradle(.kts). Ejecuta primero: flutter create --platforms=android .")
print("Android preparado.")
