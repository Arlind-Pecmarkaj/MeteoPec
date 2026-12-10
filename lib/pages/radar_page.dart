import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../services/location.dart';
import '../services/radar_api.dart';
import '../services/weather_api.dart';
import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import '../utils/format.dart';
import '../utils/layout.dart';
import '../widgets/glass_panel.dart';

/// Radar della pioggia centrato sulla posizione del telefono.
///
/// La mappa occupa tutto lo schermo, sotto le due barre di vetro; sopra ci
/// sono l'ora dell'immagine con il tasto play e il tasto per tornare alla
/// propria posizione. Le immagini delle ultime 2 ore scorrono in loop.
///
/// Finché la pagina non si apre la prima volta ([active]) non si scarica
/// niente e non si chiede il permesso di posizione: chi non usa il radar
/// non si vede comparire la richiesta all'avvio.
class RadarPage extends StatefulWidget {
  const RadarPage({
    super.key,
    required this.padding,
    required this.active,
    this.location = const LocationService(),
    this.radar,
  });

  final EdgeInsets padding;
  final bool active;
  final LocationService location;
  final RadarApi? radar;

  @override
  State<RadarPage> createState() => _RadarPageState();
}

class _RadarPageState extends State<RadarPage> {
  late final RadarApi _radar = widget.radar ?? RadarApi();
  final _map = MapController();

  /// zoom di partenza: una regione intera, dove il radar è ancora nitido
  static const _zoom = 7.5;

  /// ogni quanto si passa all'immagine successiva, e quanto ci si ferma
  /// sull'ultima prima di ricominciare
  static const _step = Duration(milliseconds: 550);
  static const _holdLast = 4;

  /// dopo quanto le immagini del radar si riscaricano tornando sulla pagina
  static const _staleAfter = Duration(minutes: 10);

  bool _started = false;
  bool _mapReady = false;

  LatLng? _here;
  bool _locating = false;
  String? _locationError;

  List<RadarFrame> _frames = const [];
  DateTime? _framesAt;
  String? _radarError;
  int _frame = 0;
  int _hold = 0;
  bool _playing = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(RadarPage old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    if (!widget.active) {
      // pagina nascosta: l'animazione si ferma, non serve consumare
      _stopTimer();
      return;
    }
    if (!_started) {
      _start();
    } else {
      final at = _framesAt;
      if (at == null || DateTime.now().difference(at) > _staleAfter) {
        _loadFrames();
      }
      _startTimer();
    }
  }

  @override
  void dispose() {
    _stopTimer();
    _map.dispose();
    super.dispose();
  }

  /// Si chiama da initState e didUpdateWidget, dove non si può ancora
  /// leggere il controller né chiamare setState: il lavoro vero parte
  /// dopo il frame.
  void _start() {
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _locate();
      _loadFrames();
    });
  }

  /// La città della Home: dove si guarda finché il GPS non risponde, e se
  /// la posizione non si può avere.
  LatLng _fallback() {
    final city = context.read<WeatherController>().selected;
    return city == null
        ? const LatLng(41.89193, 12.51133)
        : LatLng(city.latitude, city.longitude);
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final here = await widget.location.current();
      if (!mounted) return;
      setState(() {
        _here = here;
        _locationError = null;
      });
      _moveTo(here);
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() => _locationError = e.message);
      _moveTo(_fallback());
    } catch (_) {
      if (!mounted) return;
      setState(() => _locationError = 'Posizione non disponibile');
      _moveTo(_fallback());
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _moveTo(LatLng point) {
    if (_mapReady) _map.move(point, _zoom);
  }

  Future<void> _loadFrames() async {
    try {
      final frames = await _radar.frames();
      if (!mounted) return;
      setState(() {
        _frames = frames;
        _framesAt = DateTime.now();
        _radarError = frames.isEmpty ? 'Nessuna immagine del radar' : null;
        // si parte dalla più recente: è quella che interessa di più
        _frame = frames.isEmpty ? 0 : frames.length - 1;
        _hold = 0;
      });
      _startTimer();
    } on WeatherApiException catch (e) {
      if (mounted) setState(() => _radarError = e.message);
    }
  }

  void _startTimer() {
    _stopTimer();
    if (!_playing || !widget.active || _frames.length < 2) return;
    _timer = Timer.periodic(_step, (_) => _tick());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    setState(() {
      if (_frame == _frames.length - 1 && _hold < _holdLast) {
        _hold++;
        return;
      }
      _hold = 0;
      _frame = (_frame + 1) % _frames.length;
    });
  }

  void _togglePlay() {
    setState(() => _playing = !_playing);
    _playing ? _startTimer() : _stopTimer();
  }

  void _showFrame(int i) {
    setState(() {
      _playing = false;
      _frame = i;
      _hold = 0;
    });
    _stopTimer();
  }

  @override
  Widget build(BuildContext context) {
    final style = context.style;
    // Il vetro mostra quello che c'è dietro il suo strato, non dentro: la
    // mappa sta sotto e i pannelli in un GlassLayer sopra. Per questo
    // nell'AppShell il radar non è avvolto in un PageGlass come le altre
    // pagine: con la mappa dentro lo strato, il vetro non la vedeva e
    // disegnava una griglia al posto dei pannelli.
    return Stack(
      children: [
        Positioned.fill(
          child: _started ? _buildMap(style) : const SizedBox.shrink(),
        ),
        Positioned.fill(child: GlassLayer(child: _overlays(context))),
      ],
    );
  }

  Widget _overlays(BuildContext context) {
    final style = context.style;
    final pad = widget.padding;
    // in orizzontale il pannello dell'ora resta stretto, in alto a
    // sinistra: largo come lo schermo coprirebbe metà mappa
    final wide = Layout.of(context).wide;
    return Stack(
      children: [
        // sotto la barra di ricerca: ora dell'immagine e play/pausa
        Positioned(
          top: pad.top - 12,
          left: pad.left,
          right: wide ? null : pad.right,
          width: wide ? 380 : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TimePanel(
                frames: _frames,
                frame: _frame,
                playing: _playing,
                error: _radarError,
                onToggle: _togglePlay,
                onRetry: _loadFrames,
                onPick: _showFrame,
              ),
              if (_locationError != null) ...[
                const SizedBox(height: 10),
                _Notice(
                  message:
                      '$_locationError: il radar mostra '
                      '${context.watch<WeatherController>().selected?.name ?? 'Roma'}',
                ),
              ],
            ],
          ),
        ),
        // sopra la barra in basso: crediti delle mappe e "dove sono"
        Positioned(
          left: pad.left,
          right: pad.right,
          bottom: pad.bottom - 16,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Esri, HERE, Garmin, © OpenStreetMap · radar RainViewer',
                  style: TextStyle(
                    color: style.palette.text.withValues(alpha: 0.85),
                    fontSize: 11,
                    shadows: const [Shadow(blurRadius: 4)],
                  ),
                ),
              ),
              _LocateButton(busy: _locating, onTap: _locate),
            ],
          ),
        ),
      ],
    );
  }

  /// Mappa grigio scuro di Esri, gratis e senza chiave: sopra il grigio i
  /// colori del radar si leggono bene e il testo bianco dei pannelli
  /// resta leggibile anche nel tema chiaro. I nomi delle città sono uno
  /// strato a parte ([_labelsUrl]) che va sopra la pioggia.
  ///
  /// CARTO, che era la prima scelta, ora vuole una chiave: risponde 200
  /// con una mattonella con scritto "API KEY REQUIRED".
  static const _esri =
      'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas';
  static const _baseUrl =
      '$_esri/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
  static const _labelsUrl =
      '$_esri/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}';

  Widget _buildMap(AppStyle style) {
    final here = _here;
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: here ?? _fallback(),
        initialZoom: _zoom,
        minZoom: 3,
        maxZoom: 11,
        backgroundColor: const Color(0xFF242628),
        // la mappa girata non serve e confonde: solo spostare e ingrandire
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onMapReady: () {
          _mapReady = true;
          // se il GPS ha risposto prima che la mappa fosse pronta
          if (_here != null) _moveTo(_here!);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: _baseUrl,
          userAgentPackageName: 'it.pec.meteopec',
        ),
        // una mappa per ogni immagine del radar, tutte caricate ma una sola
        // visibile: così l'animazione non lampeggia mentre arrivano
        for (var i = 0; i < _frames.length; i++)
          Opacity(
            key: ValueKey(_frames[i].tileUrl),
            opacity: i == _frame ? 0.75 : 0,
            child: TileLayer(
              urlTemplate: _frames[i].tileUrl,
              maxNativeZoom: RadarApi.maxZoom,
              tileDisplay: const TileDisplay.instantaneous(),
              userAgentPackageName: 'it.pec.meteopec',
            ),
          ),
        // i nomi delle città sopra la pioggia, così si legge dove piove
        TileLayer(
          urlTemplate: _labelsUrl,
          userAgentPackageName: 'it.pec.meteopec',
        ),
        if (here != null)
          MarkerLayer(
            markers: [
              Marker(
                point: here,
                width: 22,
                height: 22,
                child: _HereDot(color: style.palette.accent),
              ),
            ],
          ),
      ],
    );
  }
}

/// Ora dell'immagine mostrata, play/pausa e una tacca per ogni immagine.
class _TimePanel extends StatelessWidget {
  const _TimePanel({
    required this.frames,
    required this.frame,
    required this.playing,
    required this.error,
    required this.onToggle,
    required this.onRetry,
    required this.onPick,
  });

  final List<RadarFrame> frames;
  final int frame;
  final bool playing;
  final String? error;
  final VoidCallback onToggle;
  final VoidCallback onRetry;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;

    if (error != null && frames.isEmpty) {
      return GlassPanel(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 20, color: p.accent),
            const SizedBox(width: 10),
            Expanded(child: Text(error!, style: text.bodyMedium)),
            IconButton(
              onPressed: onRetry,
              icon: Icon(Icons.refresh_rounded, color: p.text),
              tooltip: 'Riprova',
            ),
          ],
        ),
      );
    }

    final String label;
    if (frames.isEmpty) {
      label = 'Carico il radar…';
    } else {
      final t = frames[frame].time;
      final ago = DateTime.now().difference(t).inMinutes;
      label = frame == frames.length - 1
          ? 'Radar · ${formatTime(t)}, il più recente'
          : 'Radar · ${formatTime(t)}, $ago min fa';
    }

    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(6, 4, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: frames.length < 2 ? null : onToggle,
                icon: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: p.text,
                ),
                tooltip: playing ? 'Pausa' : 'Riproduci',
              ),
              Expanded(child: Text(label, style: text.bodyMedium)),
            ],
          ),
          if (frames.length > 1)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Row(
                children: [
                  for (var i = 0; i < frames.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onPick(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 1.5,
                            vertical: 6,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: i == frame
                                  ? p.accent
                                  : i < frame
                                  ? p.text.withValues(alpha: 0.7)
                                  : p.text.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Avviso che si sta guardando la città della Home e non la posizione.
class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.style.palette;
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.location_off_rounded, size: 20, color: p.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Tasto rotondo di vetro: riporta la mappa sulla posizione del telefono.
class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.style.palette;
    return GlassSurface(
      radius: 26,
      child: SizedBox(
        width: 52,
        height: 52,
        child: busy
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: p.text,
                ),
              )
            : IconButton(
                onPressed: onTap,
                icon: Icon(Icons.my_location_rounded, color: p.text),
                tooltip: 'La mia posizione',
              ),
      ),
    );
  }
}

/// Il puntino della posizione: pieno con il bordo bianco, come nelle mappe.
class _HereDot extends StatelessWidget {
  const _HereDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
    ),
  );
}
