import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'unidades.dart';

void main() => runApp(const VelocimetroApp());

class VelocimetroApp extends StatelessWidget {
  const VelocimetroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Velocímetro GPS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B5FFF),
          brightness: Brightness.dark,
        ),
      ),
      home: const VelocimetroPantalla(),
    );
  }
}

enum EstadoGps {
  iniciando,
  buscando,
  activo,
  sinPermiso,
  sinPermisoPermanente,
  gpsApagado,
  error,
}

class VelocimetroPantalla extends StatefulWidget {
  const VelocimetroPantalla({super.key});

  @override
  State<VelocimetroPantalla> createState() => _VelocimetroPantallaState();
}

class _VelocimetroPantallaState extends State<VelocimetroPantalla> {
  StreamSubscription<Position>? _suscripcion;
  Timer? _temporizador;
  final Stopwatch _reloj = Stopwatch();

  EstadoGps _estado = EstadoGps.iniciando;
  Unidad _unidad = Unidad.kmh;
  bool _pausado = false;

  double _velocidadMs = 0.0;
  double _maximaMs = 0.0;
  double _distanciaM = 0.0;
  double? _precisionM;
  Position? _anterior;

  @override
  void initState() {
    super.initState();
    _iniciar();
    // Refresca el cronómetro cada segundo, aunque el GPS no emita posiciones.
    _temporizador = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _reloj.isRunning) setState(() {});
    });
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    _temporizador?.cancel();
    super.dispose();
  }

  Future<void> _iniciar() async {
    setState(() => _estado = EstadoGps.iniciando);
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!servicioActivo) {
        if (mounted) setState(() => _estado = EstadoGps.gpsApagado);
        return;
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied) {
        if (mounted) setState(() => _estado = EstadoGps.sinPermiso);
        return;
      }
      if (permiso == LocationPermission.deniedForever) {
        if (mounted) setState(() => _estado = EstadoGps.sinPermisoPermanente);
        return;
      }

      if (!mounted) return;
      _escuchar();
    } catch (_) {
      if (mounted) setState(() => _estado = EstadoGps.error);
    }
  }

  void _escuchar() {
    _suscripcion?.cancel();
    _anterior = null;

    // forceLocationManager usa el receptor GPS del teléfono (GPS físico) en
    // lugar del proveedor combinado de Google; una lectura por segundo.
    final ajustes = AndroidSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
      forceLocationManager: true,
      intervalDuration: const Duration(seconds: 1),
    );

    setState(() {
      _estado = EstadoGps.buscando;
      _pausado = false;
    });
    _reloj.start();

    _suscripcion = Geolocator.getPositionStream(locationSettings: ajustes).listen(
      _alRecibirPosicion,
      onError: (Object _) {
        if (mounted) setState(() => _estado = EstadoGps.gpsApagado);
      },
    );
  }

  void _alRecibirPosicion(Position p) {
    final velocidad = velocidadFiltrada(p.speed);
    var distancia = _distanciaM;
    final previa = _anterior;
    // Solo suma distancia en movimiento y con buena precisión (≤ 30 m), para
    // que el ruido del GPS parado no infle el recorrido.
    if (previa != null && velocidad > 0 && p.accuracy <= 30) {
      distancia += Geolocator.distanceBetween(
        previa.latitude,
        previa.longitude,
        p.latitude,
        p.longitude,
      );
    }
    _anterior = p;
    if (!mounted) return;
    setState(() {
      _estado = EstadoGps.activo;
      _velocidadMs = velocidad;
      _maximaMs = math.max(_maximaMs, velocidad);
      _distanciaM = distancia;
      _precisionM = p.accuracy;
    });
  }

  void _alternarPausa() {
    if (_pausado) {
      _escuchar();
    } else {
      _suscripcion?.cancel();
      _suscripcion = null;
      _reloj.stop();
      setState(() {
        _pausado = true;
        _velocidadMs = 0.0;
      });
    }
  }

  void _reiniciar() {
    _reloj.reset();
    setState(() {
      _maximaMs = 0.0;
      _distanciaM = 0.0;
      _anterior = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Velocímetro GPS'), centerTitle: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _contenido(),
        ),
      ),
    );
  }

  Widget _contenido() {
    switch (_estado) {
      case EstadoGps.iniciando:
        return const Center(child: CircularProgressIndicator());
      case EstadoGps.sinPermiso:
        return _aviso(
          'Necesito el permiso de ubicación para leer el GPS del teléfono.',
          [
            FilledButton(onPressed: _iniciar, child: const Text('Dar permiso')),
          ],
        );
      case EstadoGps.sinPermisoPermanente:
        return _aviso(
          'El permiso de ubicación está bloqueado. Actívalo (opción "Precisa") en los ajustes de la app.',
          [
            FilledButton(
              onPressed: () => Geolocator.openAppSettings(),
              child: const Text('Abrir ajustes de la app'),
            ),
            TextButton(onPressed: _iniciar, child: const Text('Reintentar')),
          ],
        );
      case EstadoGps.gpsApagado:
        return _aviso(
          'La ubicación (GPS) del teléfono está apagada. Actívala para medir la velocidad.',
          [
            FilledButton(
              onPressed: () => Geolocator.openLocationSettings(),
              child: const Text('Abrir ajustes de ubicación'),
            ),
            TextButton(onPressed: _iniciar, child: const Text('Reintentar')),
          ],
        );
      case EstadoGps.error:
        return _aviso(
          'No se pudo iniciar el GPS.',
          [FilledButton(onPressed: _iniciar, child: const Text('Reintentar'))],
        );
      case EstadoGps.buscando:
      case EstadoGps.activo:
        return _medidor();
    }
  }

  Widget _aviso(String mensaje, List<Widget> acciones) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_off, size: 64),
          const SizedBox(height: 16),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          ...acciones,
        ],
      ),
    );
  }

  String _textoEstado() {
    if (_pausado) return 'En pausa';
    if (_estado == EstadoGps.buscando) {
      return 'Buscando señal GPS... sal al exterior con vista al cielo';
    }
    final precision = _precisionM;
    if (precision == null) return 'GPS activo';
    return 'GPS activo · precisión ±${precision.toStringAsFixed(0)} m';
  }

  Widget _medidor() {
    final valor = aUnidad(_velocidadMs, _unidad);
    final fraccion = (valor / _unidad.escala).clamp(0.0, 1.0).toDouble();
    final color = HSVColor.fromAHSV(1.0, 120.0 * (1.0 - fraccion), 0.8, 0.95).toColor();
    final transcurrido = _reloj.elapsed;
    final promedioMs = transcurrido.inSeconds > 0
        ? _distanciaM / transcurrido.inSeconds
        : 0.0;

    return Column(
      children: [
        Text(
          _textoEstado(),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ArcoPainter(
                        fraccion: fraccion,
                        color: color,
                        fondo: Colors.white12,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          child: Text(
                            valor.toStringAsFixed(0),
                            style: const TextStyle(
                              fontSize: 96,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          _unidad.etiqueta,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            _Dato(
              etiqueta: 'Máxima',
              valor: '${aUnidad(_maximaMs, _unidad).toStringAsFixed(0)} ${_unidad.etiqueta}',
            ),
            _Dato(
              etiqueta: 'Promedio',
              valor: '${aUnidad(promedioMs, _unidad).toStringAsFixed(0)} ${_unidad.etiqueta}',
            ),
            _Dato(
              etiqueta: 'Distancia',
              valor: formatearDistancia(_distanciaM, _unidad),
            ),
            _Dato(etiqueta: 'Tiempo', valor: formatearDuracion(transcurrido)),
          ],
        ),
        const SizedBox(height: 16),
        SegmentedButton<Unidad>(
          segments: [
            for (final u in Unidad.values)
              ButtonSegment<Unidad>(value: u, label: Text(u.etiqueta)),
          ],
          selected: {_unidad},
          onSelectionChanged: (seleccion) =>
              setState(() => _unidad = seleccion.first),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _reiniciar,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reiniciar'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _alternarPausa,
                icon: Icon(_pausado ? Icons.play_arrow : Icons.pause),
                label: Text(_pausado ? 'Reanudar' : 'Pausar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(etiqueta, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            valor,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Arco de 270° que se llena según la velocidad (verde a rojo).
class _ArcoPainter extends CustomPainter {
  _ArcoPainter({
    required this.fraccion,
    required this.color,
    required this.fondo,
  });

  final double fraccion;
  final Color color;
  final Color fondo;

  static const double _inicio = math.pi * 0.75;
  static const double _barrido = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final lado = math.min(size.width, size.height);
    final grosor = lado * 0.07;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: lado - grosor,
      height: lado - grosor,
    );

    final pista = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..color = fondo;
    canvas.drawArc(rect, _inicio, _barrido, false, pista);

    if (fraccion > 0) {
      final valor = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(rect, _inicio, _barrido * fraccion, false, valor);
    }
  }

  @override
  bool shouldRepaint(_ArcoPainter anterior) =>
      anterior.fraccion != fraccion ||
      anterior.color != color ||
      anterior.fondo != fondo;
}
