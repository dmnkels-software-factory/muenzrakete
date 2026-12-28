import '../safe_json.dart';

/// Fortschritt an einem Ort einer Welt (Issue „Sechs neue Welten …“, R1 und
/// R8; Entwurf Abschnitt 3): `geschafft` heißt, das Minispiel des Orts
/// wurde **mindestens einmal** geschafft – das ist das Kriterium, nach dem
/// die nächste Welt frei wird (R2). [sterne] ist das beste Ergebnis dort
/// (0–3) und wird nie schlechter, wenn das Kind noch einmal spielt.
///
/// Unveränderliches Wertobjekt; der Spielstand ersetzt den Eintrag über
/// `GameState.ortGeschafft`. Sterne gibt es nur zusammen mit `geschafft`.
class OrtFortschritt {
  const OrtFortschritt({this.geschafft = false, this.sterne = 0})
    : assert(!geschafft || sterne > 0, 'Geschafft heißt: mindestens 1 Stern.');

  /// Höchstzahl Sterne je Ort.
  static const int maxSterne = 3;

  /// Noch nie gespielt: der Eintrag, den es für Orte ohne Fortschritt gibt.
  static const OrtFortschritt nichts = OrtFortschritt();

  /// Begrenzt [wert] auf [min] bis [max] (als ganze Zahl).
  static int _begrenzt(int wert, int min, int max) =>
      wert < min ? min : (wert > max ? max : wert);

  /// Wurde das Minispiel dieses Orts mindestens einmal geschafft?
  final bool geschafft;

  /// Bestes Ergebnis am Ort (0–3 Sterne).
  final int sterne;

  /// Das Ergebnis eines weiteren Durchlaufs mit [neueSterne] Sternen: Der
  /// Ort ist geschafft, die bessere Sternzahl bleibt. Werte außerhalb
  /// 1–[maxSterne] werden auf 1 bzw. [maxSterne] begrenzt – jedes
  /// abgeschlossene Minispiel wird belohnt (Anforderung 14 des Prototyps).
  OrtFortschritt mitErgebnis(int neueSterne) {
    final begrenzt = _begrenzt(neueSterne, 1, maxSterne);
    return OrtFortschritt(
      geschafft: true,
      sterne: sterne > begrenzt ? sterne : begrenzt,
    );
  }

  /// Serialisierung (Felder `geschafft` und `sterne`).
  Map<String, Object?> toJson() => {'geschafft': geschafft, 'sterne': sterne};

  /// Liest einen Eintrag; wirft nie: Fehlt das Objekt oder hat es falsche
  /// Typen, kommt [nichts]. Ein Eintrag mit Sternen, aber ohne `geschafft`,
  /// gilt als geschafft – Sterne gibt es nur für geschaffte Spiele, und
  /// nichts Gespieltes nimmt man dem Kind nicht weg.
  factory OrtFortschritt.ausJson(Object? json) {
    if (json is! Map) return nichts;
    final daten = json.map((k, v) => MapEntry(k.toString(), v));
    final sterne = _begrenzt(alsInt(daten, 'sterne'), 0, maxSterne);
    if (!alsBool(daten, 'geschafft') && sterne == 0) return nichts;
    return OrtFortschritt(geschafft: true, sterne: sterne == 0 ? 1 : sterne);
  }

  @override
  bool operator ==(Object other) =>
      other is OrtFortschritt &&
      other.geschafft == geschafft &&
      other.sterne == sterne;

  @override
  int get hashCode => Object.hash(geschafft, sterne);

  @override
  String toString() =>
      geschafft ? 'OrtFortschritt($sterne Sterne)' : 'OrtFortschritt(offen)';
}
