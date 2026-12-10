import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// La posizione non si è potuta avere, con un messaggio già da mostrare.
class LocationException implements Exception {
  const LocationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Posizione del telefono tramite GPS (o rete), con la richiesta del permesso.
///
/// Basta la posizione approssimata: per il radar qualche centinaio di metri
/// non cambiano niente, e da Android 12 l'utente può concedere solo quella.
class LocationService {
  const LocationService();

  /// La posizione solo se il permesso c'è già, senza chiederlo: per
  /// aggiornare da sola la posizione nella Home all'avvio e al ritorno
  /// nell'app. null se il permesso manca, il GPS è spento o non risponde.
  Future<LatLng?> currentIfAllowed() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.whileInUse &&
          p != LocationPermission.always) {
        return null;
      }
      return await current();
    } catch (_) {
      return null;
    }
  }

  /// dove si cambiano i permessi: nel browser non è il telefono
  static const _device = kIsWeb ? 'del browser' : 'del telefono';

  /// Chiede il permesso se serve e restituisce la posizione attuale.
  /// Lancia [LocationException] se la posizione è spenta o il permesso
  /// è negato.
  Future<LatLng> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException('La posizione $_device è spenta');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
        throw const LocationException('Permesso di posizione negato');
      case LocationPermission.deniedForever:
        throw const LocationException(
          'Permesso di posizione negato: si riattiva dalle impostazioni '
          '$_device',
        );
      case LocationPermission.whileInUse:
      case LocationPermission.always:
      case LocationPermission.unableToDetermine:
        break;
    }

    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      // al chiuso o appena acceso il GPS può non rispondere in tempo:
      // l'ultima posizione nota va benissimo per il radar
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return LatLng(last.latitude, last.longitude);
      throw const LocationException('Posizione non trovata');
    }
  }
}
