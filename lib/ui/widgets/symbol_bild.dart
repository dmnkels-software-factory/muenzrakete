import 'package:material_ui/material_ui.dart';

/// Die 26 eigenen Symbole der App (`assets/images/symbole/<name>.png`,
/// 256×256 px, transparenter Hintergrund, farbig fertig). Sie ersetzen die
/// Material-Icons; gezeichnet wird in der App nichts mehr im Code.
///
/// Mehrteilige Namen sind lowerCamelCase (`sternLeer`, `pfeilRechts`), die
/// Dateinamen bleiben snake_case. Die Quellen liegen unter
/// `docs/design/quellen/symbole/`, gerendert wird mit
/// `docs/design/quellen/assets_bauen.py`.
enum Symbol {
  /// Aufwärtstrend (Geldstadt-Anleitung: Münzen werden mehr).
  aufwaerts('aufwaerts'),

  /// Fragezeichen (Geldstadt: leeres Fach).
  frage('frage'),

  /// Geschenk (Bank-Sparziel, Sparabenteuer-Ziel und -Abzeichen).
  geschenk('geschenk'),

  /// Gesicht (Charakter-Erstellung: Gesichtsform).
  gesicht('gesicht'),

  /// Häkchen im Kreis (Ankleide: angezogen; Einkaufsladen-Anleitung).
  haken('haken'),

  /// Haus (Zurück-Knöpfe zur Spielwelt).
  haus('haus'),

  /// Kasse (Einkaufsladen: Phase „Bezahlen“, Anleitungen).
  kasse('kasse'),

  /// Kiste (Geldstadt: Phase „Zuordnen“).
  kiste('kiste'),

  /// Kleidung (Garderoben-Knopf, Chip-Gruppe „Anzug“).
  kleidung('kleidung'),

  /// Laden (Einkaufsladen: Phase „Ware wählen“).
  laden('laden'),

  /// Lautsprecher (Kosmo „Vorlesen“).
  lautsprecher('lautsprecher'),

  /// Kreispfeil (Belohnung „Nochmal“).
  nochmal('nochmal'),

  /// Pfeil nach links (Einkaufsladen-Anleitung).
  pfeilLinks('pfeil_links'),

  /// Pfeil nach rechts (Anleitungen) in Blau.
  pfeilRechts('pfeil_rechts'),

  /// Pfeil nach rechts für den weißen CTA-Knopf (Bank-Sparziel-Feier „Juhu!“).
  pfeilRechtsAktion('pfeil_rechts_aktion'),

  /// Pfeil nach unten (Sparabenteuer-Anleitung).
  pfeilRunter('pfeil_runter'),

  /// Pinsel (Palette „Haarfarbe“).
  pinsel('pinsel'),

  /// Play (Minispiel-Karte).
  play('play'),

  /// Rakete (Start-Button, Level-Feier, Ankleide-Level-Sperre).
  rakete('rakete'),

  /// Schere (Chip-Gruppe „Frisur“).
  schere('schere'),

  /// Schloss (Ankleide: gesperrt).
  schloss('schloss'),

  /// Sortieren (Geldstadt: Phase „Sortieren“).
  sortieren('sortieren'),

  /// Sparschwein (Phase „Wechselgeld“, Rückgeld-Feld, Sparabenteuer).
  sparschwein('sparschwein'),

  /// Stern (HUD, Belohnung, Level-Feier, Bank, Schwierigkeit, Ankleide).
  stern('stern'),

  /// Leerer Stern (Schwierigkeit, Belohnung: nicht erreicht).
  sternLeer('stern_leer'),

  /// Hand zum Tippen (Einkaufsladen: Bezahl-Feld leer, Anleitung).
  tippen('tippen');

  const Symbol(this._datei);

  final String _datei;

  /// Pfad der PNG-Datei im Asset-Bündel.
  String get assetName => 'assets/images/symbole/$_datei.png';
}

/// Zeigt ein eigenes Symbol aus [Symbol] in der Kantenlänge [groesse] (dp).
///
/// Das Widget gibt keine Farbe und keinen Tint vor – die Symbole sind farbig
/// fertig. [gedaempft] steht für Platzhalter (bisher Alpha 0,35): das Symbol
/// liegt dann in einer [Opacity] von 0,35.
///
/// Das Symbol ist dekorativ und trägt nichts zur Semantik bei
/// (`excludeFromSemantics`): Ein Knopf mit Symbol behält genau sein Label,
/// ohne zusätzliches „Bild“-Flag – so wie vorher mit dem Material-Icon.
class SymbolBild extends StatelessWidget {
  const SymbolBild(
    this.symbol, {
    super.key,
    this.groesse = 24,
    this.gedaempft = false,
  });

  /// Das gezeigte Symbol.
  final Symbol symbol;

  /// Kantenlänge in dp (quadratisch; das Symbol wird vollständig eingesetzt).
  final double groesse;

  /// `true` → Platzhalter-Darstellung mit 35 % Deckkraft.
  final bool gedaempft;

  /// Deckkraft der Platzhalter-Darstellung.
  static const double platzhalterOpazitaet = 0.35;

  @override
  Widget build(BuildContext context) {
    final bild = Image.asset(
      symbol.assetName,
      width: groesse,
      height: groesse,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    return SizedBox(
      width: groesse,
      height: groesse,
      child: gedaempft
          ? Opacity(opacity: platzhalterOpazitaet, child: bild)
          : bild,
    );
  }
}
