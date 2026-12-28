/// Die sieben Welten der App in fester Reihenfolge (Issue „Sechs neue
/// Welten, Fortschritt je Welt, Raketenteile und Schwierigkeit nach Alter“,
/// R2 und R5; Entwurf Abschnitt 3).
///
/// Die bisherige Welt (Geldstadt, Einkaufsladen, Bank) bleibt die erste:
/// [welt1] behält Namen und Optik (Annahme A8). Danach fliegt die Rakete
/// die sechs neuen Planeten nacheinander an – je geschaffte Welt ein
/// Raketenteil (Annahme A1, Teil n für Welt n).
///
/// Die Reihenfolge der Werte ist die feste Planetenreihenfolge; `name` ist
/// der stabile Schlüssel im Spielstand (`fortschritt`). Der Katalog (Namen,
/// Orte) steht in `welt_katalog.dart`, die Freischaltungsregeln in
/// `lib/core/fortschritt/freischaltung_regeln.dart`, Kosmos Intros je Welt
/// in `KosmoTexte.weltIntro`.
enum WeltId {
  welt1,
  wunschmond,
  brauchwas,
  schnaepchenStern,
  fleissStern,
  zinsinsel,
  herzstern,
}

/// Liest einen Welt-Schlüssel aus dem Spielstand ([WeltId.name]): `null`,
/// wenn der Schlüssel fehlt, kein Text ist oder eine Welt einer künftigen
/// Version nennt – solche Einträge fallen beim Laden weg, wie unbekannte
/// Felder überall im Spielstand.
WeltId? weltIdAusSchluessel(Object? schluessel) {
  if (schluessel is! String) return null;
  for (final welt in WeltId.values) {
    if (welt.name == schluessel) return welt;
  }
  return null;
}
