import 'package:flutter_test/flutter_test.dart';
import 'package:velocimetro_gps/unidades.dart';

void main() {
  test('10 m/s son 36 km/h', () {
    expect(aUnidad(10, Unidad.kmh), closeTo(36.0, 0.001));
  });

  test('10 m/s son cerca de 22.37 mph', () {
    expect(aUnidad(10, Unidad.mph), closeTo(22.369, 0.01));
  });

  test('la velocidad bajo 0.5 m/s se toma como detenido', () {
    expect(velocidadFiltrada(0.3), 0.0);
    expect(velocidadFiltrada(-1), 0.0);
    expect(velocidadFiltrada(double.nan), 0.0);
    expect(velocidadFiltrada(5.0), 5.0);
  });

  test('formato de duración', () {
    expect(
      formatearDuracion(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '01:02:03',
    );
  });

  test('formato de distancia', () {
    expect(formatearDistancia(250, Unidad.kmh), '250 m');
    expect(formatearDistancia(1500, Unidad.kmh), '1.50 km');
    expect(formatearDistancia(1609.344, Unidad.mph), '1.00 mi');
  });
}
