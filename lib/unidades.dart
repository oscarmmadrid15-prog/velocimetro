/// Unidades de velocidad y utilidades de formato. Sin dependencias de Flutter,
/// para poder probarlas con pruebas unitarias.
enum Unidad { kmh, mph, ms }

extension UnidadInfo on Unidad {
  String get etiqueta {
    switch (this) {
      case Unidad.kmh:
        return 'km/h';
      case Unidad.mph:
        return 'mph';
      case Unidad.ms:
        return 'm/s';
    }
  }

  /// Factor para convertir metros por segundo a esta unidad.
  double get factor {
    switch (this) {
      case Unidad.kmh:
        return 3.6;
      case Unidad.mph:
        return 2.2369362921;
      case Unidad.ms:
        return 1.0;
    }
  }

  /// Valor máximo de la escala del medidor en esta unidad.
  double get escala {
    switch (this) {
      case Unidad.kmh:
        return 180.0;
      case Unidad.mph:
        return 110.0;
      case Unidad.ms:
        return 50.0;
    }
  }
}

/// Convierte metros por segundo a la unidad elegida.
double aUnidad(double metrosPorSegundo, Unidad unidad) =>
    metrosPorSegundo * unidad.factor;

/// El GPS reporta ruido de ~0.1-0.4 m/s aun estando quieto. Bajo 0.5 m/s
/// (1.8 km/h) se considera detenido; valores inválidos también valen cero.
double velocidadFiltrada(double crudaMs) {
  if (crudaMs.isNaN || crudaMs < 0.5) return 0.0;
  return crudaMs;
}

String formatearDistancia(double metros, Unidad unidad) {
  if (unidad == Unidad.mph) {
    return '${(metros / 1609.344).toStringAsFixed(2)} mi';
  }
  if (metros < 1000) return '${metros.toStringAsFixed(0)} m';
  return '${(metros / 1000).toStringAsFixed(2)} km';
}

String formatearDuracion(Duration d) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(d.inHours)}:${dos(d.inMinutes.remainder(60))}:${dos(d.inSeconds.remainder(60))}';
}
