import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Globale Test-Konfiguration für `flutter test`: läuft vor jeder Testdatei
/// unter `test/` (auch `test/abnahme/`).
///
/// Sie lädt die gebündelten Schriften der App – Poppins (400/500/700 aus
/// `pubspec.yaml`) und die Material-Icons – in den Test-Runner. Ohne diesen
/// Schritt ersetzt `flutter test` jede Schrift durch die quadratische
/// „FlutterTest“-Ersatzschrift: Text erscheint als Balken, Goldens zeigten
/// eine Schrift, die es in der App nie gibt, und ein verpasster
/// Poppins-Fallback (z. B. Tippfehler im Familiennamen) wäre unsichtbar.
///
/// Fehlt eine Schriftdatei, schlägt `rootBundle.load` fehl und der gesamte
/// Testlauf wird rot („Unable to load asset“) – genau das ist gewollt
/// (Kriterium: gebündelte Schriften werden gefunden, kein Poppins-Fallback).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await _ladeSchriftFamilie(
    'Poppins',
    const [
      'assets/fonts/Poppins-Regular.ttf',
      'assets/fonts/Poppins-Medium.ttf',
      'assets/fonts/Poppins-Bold.ttf',
    ],
  );
  // Icons der Material-Bibliothek; `flutter test` legt die Datei beim
  // `uses-material-design`-Eintrag der pubspec unter diesem Pfad ab.
  await _ladeSchriftFamilie('MaterialIcons', const [
    'fonts/MaterialIcons-Regular.otf',
  ]);

  await testMain();
}

/// Lädt alle [dateien] als Schrift [familie] (Asset-Pfade wie in der App).
Future<void> _ladeSchriftFamilie(
  String familie,
  List<String> dateien,
) async {
  final lader = FontLoader(familie);
  for (final datei in dateien) {
    lader.addFont(rootBundle.load(datei));
  }
  await lader.load();
}
