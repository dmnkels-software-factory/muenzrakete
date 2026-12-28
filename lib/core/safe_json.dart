/// Typsichere Feldhelfer für den Spielstand (Issue „Spielstand sicher
/// speichern, Fehlerberichte schlanker, Tests schneller“, AP3).
///
/// Das Laden darf nie hängen bleiben oder werfen: Ein Feld mit
/// unerwartetem Typ (z. B. Münzen als Text statt Zahl) bekam früher einen
/// harten Cast (`as int?`) und riss damit das Laden ab – die App blieb auf
/// dem Ladebildschirm. Diese Helfer lesen ein Feld und liefern den
/// Standardwert, wenn das Feld fehlt oder einen anderen Typ hat. Sie werfen
/// nie.
///
/// Ein vorhandenes Feld mit falschem Typ wird vorher protokolliert – nur
/// Feldname und Typ, nie den Wert: Die Konsole ist kein Ort für
/// Spielstand-Inhalte. Ein fehlendes Feld (ältere Spielstände) ist kein
/// Fehler und wird nicht protokolliert.
library;

import 'package:flutter/foundation.dart';

/// Liest das Feld [schluessel] als ganze Zahl; fehlt es oder hat es einen
/// anderen Typ (Text, Kommazahl, Wahrheitswert, Liste …), liefert der Helfer
/// [standard].
int alsInt(Map<String, Object?> json, String schluessel, {int standard = 0}) {
  final wert = json[schluessel];
  if (wert is int) return wert;
  if (wert != null) _protokolliere(schluessel, wert, 'Zahl');
  return standard;
}

/// Liest das Feld [schluessel] als Wahrheitswert; fehlt es oder hat es einen
/// anderen Typ (auch 0/1), liefert der Helfer [standard].
bool alsBool(
  Map<String, Object?> json,
  String schluessel, {
  bool standard = false,
}) {
  final wert = json[schluessel];
  if (wert is bool) return wert;
  if (wert != null) _protokolliere(schluessel, wert, 'Wahrheitswert');
  return standard;
}

/// Liest das Feld [schluessel] als Zeichenkette; fehlt es oder hat es einen
/// anderen Typ, liefert der Helfer [standard].
String alsString(
  Map<String, Object?> json,
  String schluessel, {
  String standard = '',
}) {
  final wert = json[schluessel];
  if (wert is String) return wert;
  if (wert != null) _protokolliere(schluessel, wert, 'Zeichenkette');
  return standard;
}

/// Liest den Namen eines Aufzählungswerts ([werte] über `name`) und liefert
/// den passenden Wert; fehlt das Feld, hat es einen anderen Typ oder nennt es
/// keinen bekannten Wert (Teil einer künftigen Version), liefert der Helfer
/// [standard].
T alsEnum<T extends Enum>(
  Map<String, Object?> json,
  String schluessel,
  List<T> werte, {
  required T standard,
}) {
  final wert = json[schluessel];
  if (wert == null) return standard;
  if (wert is String) {
    for (final teil in werte) {
      if (teil.name == wert) return teil;
    }
  }
  _protokolliere(schluessel, wert, 'Name von ${werte.map((t) => t.name)}');
  return standard;
}

/// Liest das Feld [schluessel] als verschachteltes Objekt; `null`, wenn es
/// fehlt oder kein Objekt ist. Der Aufrufer entscheidet, ob `null` oder eine
/// Standard-Instanz sinnvoll ist.
Map<String, Object?>? alsMap(Map<String, Object?> json, String schluessel) {
  final wert = json[schluessel];
  if (wert == null) return null;
  if (wert is Map<String, Object?>) return wert;
  // Ein Objekt mit anderen Typargumenten (z. B. `Map<dynamic, dynamic>` aus
  // einer Kopie) ist inhaltlich in Ordnung, solange jeder Schlüssel eine
  // Zeichenkette ist.
  if (wert is Map && wert.keys.every((k) => k is String)) {
    return wert.map((k, v) => MapEntry(k as String, v));
  }
  _protokolliere(schluessel, wert, 'Objekt');
  return null;
}

/// Liest das Feld [schluessel] als Liste von Zeichenketten; ist das Feld
/// keine Liste, ist das Ergebnis leer. Einträge, die keine Zeichenkette sind,
/// fallen weg.
List<String> alsStringListe(Map<String, Object?> json, String schluessel) {
  final wert = json[schluessel];
  if (wert == null) return const [];
  if (wert is! List) {
    _protokolliere(schluessel, wert, 'Liste');
    return const [];
  }
  final ergebnis = <String>[];
  var unpassend = 0;
  for (final eintrag in wert) {
    if (eintrag is String) {
      ergebnis.add(eintrag);
    } else {
      unpassend++;
    }
  }
  if (unpassend > 0) {
    debugPrint(
      'Spielstand: $unpassend Einträge in „$schluessel“ sind keine '
      'Zeichenketten – sie fallen weg.',
    );
  }
  return ergebnis;
}

/// Protokolliert ein defektes Feld (nur Name und Typ des Werts).
void _protokolliere(String schluessel, Object wert, String erwartet) {
  debugPrint(
    'Spielstand: Feld „$schluessel“ ist ${wert.runtimeType} statt '
    '$erwartet – Standardwert.',
  );
}
