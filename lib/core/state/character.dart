import 'package:material_ui/material_ui.dart';

import '../safe_json.dart';

/// Frisur-Optionen des Charakters (Entwurf: 4 Varianten, Anforderung 2
/// verlangt mindestens 3 je Merkmal).
enum Frisur {
  kurz,
  lang,
  locken,
  zipfel;

  /// Lesbares Label für Semantics und spätere Sprachausgabe (AP4).
  String get label => switch (this) {
        Frisur.kurz => 'Kurze Haare',
        Frisur.lang => 'Lange Haare',
        Frisur.locken => 'Locken',
        Frisur.zipfel => 'Zöpfe',
      };

  /// Kurzlabel des Auswahl-Chips in der Charaktererstellung (Entwurf
  /// `01_charakter_*`, UI-Überholung 2, Teil 2 – AP6): steht vollständig
  /// lesbar auf dem Chip; [label] bleibt die ausführliche Fassung für
  /// Semantics und Sprachausgabe.
  String get kurzLabel => switch (this) {
        Frisur.kurz => 'Kurz',
        Frisur.lang => 'Lang',
        Frisur.locken => 'Locken',
        Frisur.zipfel => 'Zöpfe',
      };

  static Frisur ausName(String? name) =>
      Frisur.values.firstWhere((f) => f.name == name, orElse: () => Frisur.kurz);
}

/// Gesichtsform-Optionen des Charakters (Entwurf: 3 Varianten).
enum Gesichtsform {
  rund,
  oval,
  eckig;

  String get label => switch (this) {
        Gesichtsform.rund => 'Rundes Gesicht',
        Gesichtsform.oval => 'Ovales Gesicht',
        Gesichtsform.eckig => 'Eckiges Gesicht',
      };

  /// Kurzlabel des Auswahl-Chips in der Charaktererstellung (Entwurf
  /// `01_charakter_*`, UI-Überholung 2, Teil 2 – AP6); siehe
  /// [Frisur.kurzLabel].
  String get kurzLabel => switch (this) {
        Gesichtsform.rund => 'Rund',
        Gesichtsform.oval => 'Oval',
        Gesichtsform.eckig => 'Eckig',
      };

  static Gesichtsform ausName(String? name) => Gesichtsform.values
      .firstWhere((f) => f.name == name, orElse: () => Gesichtsform.rund);
}

/// Farbpalette für die Haare (6 Töne, Entwurf Abschnitt 3).
const List<Color> haarfarben = [
  Color(0xFF3B3B46), // Schwarz
  Color(0xFF6B4226), // Dunkelbraun
  Color(0xFF8D5A2B), // Braun
  Color(0xFFE7C86E), // Blond
  Color(0xFFC1553B), // Rot
  Color(0xFFB5659E), // Pink
];

/// Farbpalette für den Anzug (6 Töne aus der Markenfarben-Welt).
const List<Color> anzugfarben = [
  Color(0xFFFF7A45), // Orange
  Color(0xFF4FC3F7), // Blau
  Color(0xFF66BB6A), // Grün
  Color(0xFFFFD447), // Gelb
  Color(0xFF9C7BD8), // Lila
  Color(0xFFFF8FAB), // Rosa
];

/// Der Spiel-Charakter des Kindes: ein kleiner Astronaut.
///
/// Aussehen (Frisur, Gesichtsform) und Farben (Haare, Anzug) sind rein per
/// Touch wählbar (Anforderung 2); jede Änderung ist sofort in der
/// Live-Vorschau sichtbar (AK6).
class Character {
  const Character({
    this.frisur = Frisur.kurz,
    this.gesichtsform = Gesichtsform.rund,
    this.haarfarbe = const Color(0xFF6B4226),
    this.anzugfarbe = const Color(0xFFFF7A45),
  });

  final Frisur frisur;
  final Gesichtsform gesichtsform;
  final Color haarfarbe;
  final Color anzugfarbe;

  Character copyWith({
    Frisur? frisur,
    Gesichtsform? gesichtsform,
    Color? haarfarbe,
    Color? anzugfarbe,
  }) {
    return Character(
      frisur: frisur ?? this.frisur,
      gesichtsform: gesichtsform ?? this.gesichtsform,
      haarfarbe: haarfarbe ?? this.haarfarbe,
      anzugfarbe: anzugfarbe ?? this.anzugfarbe,
    );
  }

  Map<String, Object?> toJson() => {
        'frisur': frisur.name,
        'gesichtsform': gesichtsform.name,
        'haarfarbe': haarfarbe.toARGB32(),
        'anzugfarbe': anzugfarbe.toARGB32(),
      };

  /// Baut den Charakter aus einer gespeicherten JSON-Map. Fehlende Felder
  /// und Felder mit unerwartetem Typ (Issue „Spielstand sicher speichern“,
  /// AP3) fallen auf die Standardwerte des Charakters zurück, statt das
  /// Laden mit einem harten Cast abreißen zu lassen.
  factory Character.ausJson(Map<String, Object?> json) => Character(
        frisur: alsEnum(json, 'frisur', Frisur.values, standard: Frisur.kurz),
        gesichtsform: alsEnum(
          json,
          'gesichtsform',
          Gesichtsform.values,
          standard: Gesichtsform.rund,
        ),
        haarfarbe: Color(alsInt(json, 'haarfarbe', standard: 0xFF6B4226)),
        anzugfarbe: Color(alsInt(json, 'anzugfarbe', standard: 0xFFFF7A45)),
      );

  @override
  bool operator ==(Object other) =>
      other is Character &&
      other.frisur == frisur &&
      other.gesichtsform == gesichtsform &&
      other.haarfarbe == haarfarbe &&
      other.anzugfarbe == anzugfarbe;

  @override
  int get hashCode =>
      Object.hash(frisur, gesichtsform, haarfarbe, anzugfarbe);
}
