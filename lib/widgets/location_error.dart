import 'package:flutter/material.dart';

/// Aspetta la ricerca della posizione ([request] restituisce l'errore o
/// null) e, se non è andata, lo dice in una barra in basso sopra la
/// barra di navigazione ([bottom] è lo spazio che occupa).
Future<void> showLocationError(
  BuildContext context,
  Future<String?> request, {
  double bottom = 100,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final error = await request;
  if (error == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(error),
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottom),
    ),
  );
}
