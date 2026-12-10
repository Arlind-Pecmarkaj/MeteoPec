import 'package:flutter/foundation.dart';

import '../services/storage.dart';

/// Le scelte di aspetto: tema scuro e modalità telefono lento. Arriva alle
/// pagine con provider (`context.watch<ThemeController>()`) e si salva da
/// solo sul dispositivo a ogni modifica.
class ThemeController extends ChangeNotifier {
  ThemeController({this.storage, this._dark = false, this._slow = false});

  /// Legge le scelte salvate: si chiama prima di disegnare, così il tema
  /// scuro non "lampeggia" chiaro all'avvio.
  factory ThemeController.load(Storage storage) => ThemeController(
    storage: storage,
    dark: storage.getBool(darkKey),
    slow: storage.getBool(slowKey),
  );

  static const darkKey = 'dark';
  static const slowKey = 'slow';

  /// dove salvare; nei test può mancare
  final Storage? storage;

  bool _dark;
  bool _slow;

  /// true = tema scuro
  bool get dark => _dark;
  set dark(bool value) {
    if (value == _dark) return;
    _dark = value;
    storage?.setBool(darkKey, value);
    notifyListeners();
  }

  /// true = modalità telefono lento: vetro semplice, niente sfocature
  bool get slow => _slow;
  set slow(bool value) {
    if (value == _slow) return;
    _slow = value;
    storage?.setBool(slowKey, value);
    notifyListeners();
  }
}
