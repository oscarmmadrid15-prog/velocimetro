#!/usr/bin/env bash
# Genera la carpeta android/ (no se versiona) y la deja lista. Se usa en CI y en local.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d android ] || flutter create --platforms=android --org mx.uach --project-name velocimetro_gps .
python3 tools/preparar_android.py
flutter pub get
