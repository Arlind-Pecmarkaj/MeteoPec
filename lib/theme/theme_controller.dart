import 'package:flutter/foundation.dart';

/// true = tema scuro. Soluzione provvisoria: quando arriva lo state
/// management passa da lì.
final darkMode = ValueNotifier<bool>(false);

/// true = modalità telefono lento: vetro semplice, niente sfocature.
final slowPhone = ValueNotifier<bool>(false);
