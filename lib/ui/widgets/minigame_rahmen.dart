import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'back_circle_button.dart';
import 'companion_flaeche.dart';
import 'spiel_geruest.dart';
import 'symbol_bild.dart';

/// Gemeinsamer Rahmen aller Minispiel-Screens (UI-Überholung AP2; erweitert in
/// UI-Überholung 2, Teil 3 – AP1 um [SpielGeruest] für Phone-Quer-Höhen).
///
/// Setzt die harten Layout-Regeln des Entwurfs für jedes Minispiel durch:
///
/// - SafeArea und Weltraum-Hintergrund über [SpielGeruest] ([ScreenScaffold]);
///   das Belohnungs-Overlay läuft über dessen modalen Overlay-Slot.
/// - **Tablet (verfügbare Höhe ≥ 480 dp):** unverändertes Tablet-Layout –
///   Kopfzeile (`spiel-kopf`) aus Zurück-Kreis (`spiel_zurueck_button`, 56 dp,
///   mit linkem Pfeil – er führt nur einen Schritt zurück zum Ort; das Haus
///   bedeutet in der App nur noch Spielwelt bzw. Start), Titel, Phasen-Chip
///   (`fortschritts-chip`) und optionalem Aufgabentext
///   (`aufgabentext`); darunter `Flex` mit reservierter Kosmo-Fläche
///   (`companion_flaeche`, Querformat 320-dp-Seitenpalte, Hochformat Fußzeile)
///   und Spielfeld (`spiel_feld`, ≤ 720 dp breit). Beim Drehen des Tablets
///   bleiben die Keys erhalten, sodass der Spielzustand überlebt.
/// - **Phone-Quer (verfügbare Höhe < 480 dp):** `SafeArea → Column[spiel-kopf,
///   Expanded(spiel_feld), fusszeile (64 dp)]` ohne Scrollen – Kopfzeile
///   zweizeilig (Titel 22 sp fett + vollständiger Aufgabentext 15 sp, kein
///   „…“), Fußzeile in fester Reihenfolge Fortschritts-Chip – Rakete
///   (`maskottchen`) – Hinweis-Leiste (`hinweis-leiste`, 16 sp, vertikal
///   mittig). Das Spielfeld endet strukturell oberhalb der Fußzeile.
class MinigameRahmen extends StatelessWidget {
  const MinigameRahmen({
    super.key,
    required this.screenKey,
    required this.titel,
    required this.phase,
    required this.zurueck,
    required this.spielfeld,
    required this.kosmoText,
    required this.demo,
    this.aufgabentext,
    this.phaseKompakt,
    this.kosmoEreignisNr,
    this.overlay,
    this.zurueckLabel = 'Zurück zum Ort',
  });

  /// Key des Screens (z. B. `spiel_screen_geldstadt_sortieren`).
  final Key screenKey;

  /// Titel des Minispiels in der Kopfzeile.
  final String titel;

  /// Optionaler Aufgabentext in Zeile 2 der Kopfzeile (`Key('aufgabentext')`),
  /// ohne Laufzeitkürzung („…“).
  final String? aufgabentext;

  /// Phasen-Anzeige (Chip mit Piktogramm, nicht interaktiv).
  final Widget phase;

  /// Optionale kompakte Phasen-Anzeige für die 64-dp-Fußzeile im
  /// Phone-Querformat; `null` → verwendet [phase].
  final Widget? phaseKompakt;

  /// Aktion des Zurück-Kreises (zurück zum Ort). Die System-Zurück-Geste von
  /// Android führt wie der Pfeil-Knopf zum Ort: Der Ort liegt unter dem
  /// Minispiel im Navigator-Stapel, die Knöpfe der Minispiele rufen dazu
  /// `maybePop` auf – derselbe Weg, den die Geste nimmt.
  final VoidCallback zurueck;

  /// Spielfeld zwischen Kopfzeile und Kosmo-Fläche (auf Tablets höchstens
  /// 720 dp breit).
  final Widget spielfeld;

  /// Kosmos aktueller Hinweis (Anleitung oder freundlicher Tipp).
  final String kosmoText;

  /// Nummer des letzten Fehler-Ereignisses des Minispiels (0 = noch keins):
  /// Mit jedem neuen Fehler liest Kosmo [kosmoText] erneut vor, auch wenn es
  /// derselbe Tipp ist (Issue „Spielstand sicher speichern …“, AP10 – AK21).
  final int? kosmoEreignisNr;

  /// Anleitung als Bild ohne Worte (Piktogramm-Demo, nicht interaktiv).
  final Widget demo;

  /// Modales Overlay (z. B. die Belohnungs-Feier am Ende).
  final Widget? overlay;

  /// Semantisches Label des Zurück-Kreises. Standard „Zurück zum Ort“; ein
  /// Spiel, das direkt aus der Übersicht geöffnet wird (Orte der neuen
  /// Welten, Issue „Sechs neue Welten mit 18 Minispielen“), sagt „Zurück zur
  /// Spielwelt“.
  final String zurueckLabel;

  @override
  Widget build(BuildContext context) {
    return SpielGeruest(
      key: screenKey,
      overlay: overlay,
      kopf: _MinigameKopf(
        titel: titel,
        aufgabentext: aufgabentext,
        phase: phase,
        zurueck: zurueck,
        zurueckLabel: zurueckLabel,
      ),
      inhalt: Center(child: spielfeld),
      fusszeile: SpielGeruestFusszeile(
        links: KeyedSubtree(
          key: const Key('fortschritts-chip'),
          child: phaseKompakt ?? phase,
        ),
        kosmoText: kosmoText,
        kosmoEreignisNr: kosmoEreignisNr,
      ),
      tabletMittelteil: (context, mass) {
        // Die Variante folgt aus den Maßen des Bereichs unter der Kopfzeile –
        // dieselbe Rechnung wie im OrtRahmen und im Widget-Test
        // (deterministisch, ohne Messen des Texts).
        final layout = companionLayoutFuer(
          breite: mass.maxWidth,
          hoehe: mass.maxHeight,
        );
        final seitenpalte = layout == CompanionLayout.seitenpalte;
        final feld = Expanded(
          key: const Key('spiel_feld'),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                child: spielfeld,
              ),
            ),
          ),
        );
        // Kosmo bekommt seine Fläche vom Rahmen: Breite in der Palte, Höhe in
        // der Fußzeile – fest, unabhängig vom Text.
        final kosmo = SizedBox(
          key: const Key('companion_flaeche'),
          width: seitenpalte ? companionPaltenBreite : null,
          height: seitenpalte ? null : companionFusszeilenHoehe(layout),
          child: CompanionFlaeche(
            text: kosmoText,
            ereignisNr: kosmoEreignisNr,
            layout: layout,
            bildDemo: demo,
          ),
        );
        const abstand = SizedBox(
          key: Key('companion_abstand'),
          width: companionFlaechenAbstand,
          height: companionFlaechenAbstand,
        );
        return Flex(
          direction: seitenpalte ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: seitenpalte
              ? [kosmo, abstand, feld]
              : [feld, abstand, kosmo],
        );
      },
    );
  }
}

/// Kopfzeile des Minispiels (`Key('spiel-kopf')`):
/// - Auf Tablets: Zurück-Kreis, Titel + Fortschritts-Chip (`fortschritts-chip`)
///   und optional der Aufgabentext (`aufgabentext`) darunter.
/// - Im kompakten Phone-Querformat (< 480 dp Höhe): Zurück-Kreis und
///   zweizeilig Titel (22 sp fett) + vollständiger Aufgabentext (15 sp, ohne
///   Auslassung); der Fortschritts-Chip wandert in die Fußzeile.
class _MinigameKopf extends StatelessWidget {
  const _MinigameKopf({
    required this.titel,
    required this.phase,
    required this.zurueck,
    this.aufgabentext,
    this.zurueckLabel = 'Zurück zum Ort',
  });

  final String titel;
  final String? aufgabentext;
  final Widget phase;
  final VoidCallback zurueck;
  final String zurueckLabel;

  @override
  Widget build(BuildContext context) {
    final kompakt = SpielGeruest.istKompakt(context);
    final Widget titelZeile;
    if (kompakt) {
      titelZeile = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: AppText.kopfTitelKompakt,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
          ),
          if (aufgabentext != null)
            Text(
              aufgabentext!,
              key: const Key('aufgabentext'),
              style: AppText.aufgabe,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
            ),
        ],
      );
    } else {
      final kopfReihe = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(titel, style: AppText.titel),
            const SizedBox(width: AppSpacing.s16),
            KeyedSubtree(key: const Key('fortschritts-chip'), child: phase),
          ],
        ),
      );
      titelZeile = aufgabentext == null
          ? kopfReihe
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                kopfReihe,
                const SizedBox(height: AppSpacing.s4),
                Text(
                  aufgabentext!,
                  key: const Key('aufgabentext'),
                  style: AppText.aufgabe,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  softWrap: true,
                ),
              ],
            );
    }

    return ConstrainedBox(
      key: const Key('spiel-kopf'),
      constraints: const BoxConstraints(minHeight: spielGeruestKopfHoehe),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          BackCircleButton(
            key: const Key('spiel_zurueck_button'),
            // Ein Schritt zurück (zum Ort), nicht zur Spielwelt: deshalb der
            // linke Pfeil statt des Hauses (Issue „Haus-Symbol bedeutet mal
            // Start, mal einen Schritt zurück“).
            symbol: Symbol.pfeilLinks,
            semantischesLabel: zurueckLabel,
            onTap: zurueck,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(child: titelZeile),
        ],
      ),
    );
  }
}
