import 'package:material_ui/material_ui.dart';

import '../../core/services/speech.dart';
import '../theme.dart';
import 'companion.dart';

/// Layoutvariante der reservierten Kosmo-Fläche (Entwurf „Kosmo mit
/// reservierter Fläche statt Overlay“, Abschnitt 3).
enum CompanionLayout {
  /// Fußzeile unter dem Inhalt: Kosmo links, Blase rechts daneben.
  fusszeile,

  /// Fußzeile mit kleinerem Kosmo und zwei Zeilen Text (wenig Höhe).
  fusszeileKompakt,

  /// Fußzeile mit kleinem Kosmo und einer Zeile Text (sehr wenig Höhe).
  fusszeileMinimal,

  /// Seitenpalte links neben dem Inhalt: Kosmo oben, Blase darunter.
  seitenpalte,
}

/// Querformat ab dieser Breite des Inhaltsbereichs bekommt die Seitenpalte
/// (Entwurf: Höhe ist dort der knappe Faktor, Breite kostet nichts).
const double companionPaltenBreite = 320;

/// Mindestbreite des Inhaltsbereichs für die Seitenpalte.
const double companionPaltenMinBreite = 900;

/// Außenabstand der Fläche zum Inhalt (dp). Der Entwurf nennt 8 dp; die
/// Screen-Prüfung verlangt 12 dp zwischen getrennten Blöcken (Kriterium 5
/// der UI-Überholung), deshalb 12.
const double companionFlaechenAbstand = AppSpacing.s12;

/// Vertikaler Innenabstand der Blase, mit dem [blasenHoeheFuer] rechnet.
const double companionBlasenInnenabstand = AppSpacing.s12;

/// Größe der Kosmo-Figur je Variante (dp).
const Map<CompanionLayout, double> companionAvatarGroesse = {
  CompanionLayout.fusszeile: 84,
  CompanionLayout.fusszeileKompakt: 64,
  CompanionLayout.fusszeileMinimal: 48,
  CompanionLayout.seitenpalte: 84,
};

/// Zeilenlimit des Blasentexts je Variante (Entwurf Abschnitt 3).
const Map<CompanionLayout, int> companionMaxLines = {
  CompanionLayout.fusszeile: 3,
  CompanionLayout.fusszeileKompakt: 2,
  CompanionLayout.fusszeileMinimal: 1,
  // Die Palte ist schmaler – eine Zeile mehr gleicht das aus.
  CompanionLayout.seitenpalte: 4,
};

/// Wählt die Layoutvariante aus den Maßen des Inhaltsbereichs (nach
/// Kopfzeile): Querformat (breiter als hoch) ab [companionPaltenMinBreite]
/// → Seitenpalte; sonst Fußzeile nach Höhe – ab 600 dp voll, ab 400 dp
/// kompakt, darunter minimal. Rein und deterministisch, damit der
/// Widget-Test dieselbe Variante wie das Gerät bekommt.
CompanionLayout companionLayoutFuer({
  required double breite,
  required double hoehe,
}) {
  if (breite > hoehe && breite >= companionPaltenMinBreite) {
    return CompanionLayout.seitenpalte;
  }
  if (hoehe >= 600) return CompanionLayout.fusszeile;
  if (hoehe >= 400) return CompanionLayout.fusszeileKompakt;
  return CompanionLayout.fusszeileMinimal;
}

/// Höhe der Blase für [maxLines] Zeilen im Stil [stil]: Zeilen × Zeilenhöhe
/// (Schriftgröße × height, fehlt `height`: 1,2-fache Schriftgröße) plus
/// zweimal [companionBlasenInnenabstand]. Hängt nur vom Stil ab, nie vom
/// Text – die Fläche wächst also nicht mit dem Hinweis. Pro (Stil, maxLines)
/// gecacht ([TextStyle] ist wertgleich hashbar); keine Textmessung im Build.
double blasenHoeheFuer(TextStyle stil, int maxLines) {
  final schluessel = (stil.fontSize, stil.height, maxLines);
  return _blasenHoeheCache[schluessel] ??= () {
    final groesse = stil.fontSize ?? 14;
    final zeilenHoehe = stil.height == null
        ? groesse * 1.2
        : groesse * (stil.height!);
    return maxLines * zeilenHoehe + 2 * companionBlasenInnenabstand;
  }();
}

final Map<(double?, double?, int), double> _blasenHoeheCache = {};

/// Höhe der Blase je Variante (dp): [blasenHoeheFuer] aus dem Blasentextstil
/// und dem Zeilenlimit der Variante, mindestens aber [AppTouch.min] – die
/// Blase ist der „Vorlesen“-Knopf und bleibt auch mit einer Zeile antippbar.
double companionBlasenHoehe(CompanionLayout layout) {
  final rechnung = blasenHoeheFuer(kosmoBlasenStil, companionMaxLines[layout]!);
  return rechnung > AppTouch.min ? rechnung : AppTouch.min;
}

/// Höhe der Fußzeilen-Varianten (dp): Außenabstand, Kosmo bzw. Blase – je
/// das Höhere –, Außenabstand. Für [CompanionLayout.seitenpalte] (Breite
/// statt Höhe) gibt es [companionPaltenBreite].
double companionFusszeilenHoehe(CompanionLayout layout) {
  final avatar = companionAvatarGroesse[layout]!;
  final blase = companionBlasenHoehe(layout);
  return 2 * companionFlaechenAbstand + (avatar > blase ? avatar : blase);
}

/// Breite des Bild-Demo-Slots in der Fußzeile (dp): das Zweifache der
/// Innenhöhe der Fußzeile. Der Entwurf nennt einen quadratischen Slot mit
/// `BoxFit.contain`; die Demos der Minispiele sind aber flache Zeilen
/// (z. B. 222×76 dp), in einem Quadrat von 94 dp müssten sie auf 40 %
/// schrumpfen – die Piktogramme wären nur noch 11–17 dp groß. Das 2:1-Format
/// behält die feste Größe (deterministisch, unabhängig von der Phase) und
/// zeigt die Demos fast in natürlicher Größe.
double companionDemoBreite(CompanionLayout layout) =>
    2 * (companionFusszeilenHoehe(layout) - 2 * companionFlaechenAbstand);

/// Reservierte Fläche für Kosmo (Avatar + Sprechblase) mit fester Größe
/// (Entwurf Abschnitt 1): Der Rahmen ([OrtRahmen], [MinigameRahmen]) wählt
/// die Variante ([layout]) vor dem Aufbau und gibt ihr die Größe
/// ([companionFusszeilenHoehe] bzw. [companionPaltenBreite]); die Blase
/// verlässt die Fläche nie – auch nicht mit mehrzeiligem Text. Szene und
/// Aktions-Widgets liegen ausschließlich außerhalb, damit verdeckt Kosmo
/// nichts und jeder Tipp trifft.
///
/// Die Fläche hat keinen eigenen Hintergrund und keine Trennlinie – der
/// Abstand zum Inhalt in der Rahmen-Hintergrundfarbe genügt. Optional steht
/// in [bildDemo] die Anleitung als Bild (Minispiel): Fußzeile links in einem
/// festen Slot ([companionDemoBreite] × Innenhöhe, `BoxFit.contain`), Palte
/// oben über Kosmo (füllt die Breite der Palte, `BoxFit.contain`). Der Slot
/// hat eine feste Größe – sie hängt nicht vom Inhalt der Demo ab, damit das
/// Layout über alle Phasen eines Spiels gleich bleibt.
class CompanionFlaeche extends StatelessWidget {
  const CompanionFlaeche({
    super.key,
    required this.text,
    required this.layout,
    this.ereignisNr,
    this.sprache,
    this.bildDemo,
  });

  /// Kosmos Hinweis (Anzeige und Vorlesetext).
  final String text;

  /// Nummer des Hinweis-Ereignisses an [Companion] (AP10, AK21): eine neue
  /// Nummer lässt Kosmo auch denselben Text erneut vorlesen.
  final int? ereignisNr;

  /// Layoutvariante, die der Rahmen aus seinen Maßen gewählt hat.
  final CompanionLayout layout;

  /// Sprachausgabe; `null` → aus dem [ServiceScope] genommen.
  final SpeechService? sprache;

  /// Optionale Bild-Demo (nicht interaktiv) in der Fläche.
  final Widget? bildDemo;

  @override
  Widget build(BuildContext context) {
    final maxLines = companionMaxLines[layout]!;
    final avatar = companionAvatarGroesse[layout]!;
    final kosmo = Companion(
      text: text,
      ereignisNr: ereignisNr,
      sprache: sprache,
      size: avatar,
      maxLines: maxLines,
      blasenHoehe: companionBlasenHoehe(layout),
      abstand: AppSpacing.s8,
      richtung: layout == CompanionLayout.seitenpalte
          ? Axis.vertical
          : Axis.horizontal,
    );

    if (layout == CompanionLayout.seitenpalte) {
      // Palte links: Bild-Demo im Rest über Kosmo (füllt die Breite der
      // Palte, contain), direkt über ihm – Demo und Hinweis bilden unten
      // einen Block. Die Demo skaliert als Ganzes – ihre Piktogramme bleiben
      // zueinander proportional.
      return Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bildDemo != null) ...[
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FittedBox(fit: BoxFit.contain, child: bildDemo!),
              ),
            ),
            const SizedBox(height: companionFlaechenAbstand),
          ],
          kosmo,
        ],
      );
    }

    // Fußzeile: Bild-Demo links in seinem festen Slot (contain, links
    // bündig mit dem Rand), Kosmo + Blase rechts daneben. 12 dp zwischen den
    // beiden Kartenblöcken (12-dp-Regel des Screen-Prüfers; Entwurf: 8).
    final innen = companionFusszeilenHoehe(layout) - 2 * companionFlaechenAbstand;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: companionFlaechenAbstand),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (bildDemo != null) ...[
            SizedBox(
              width: companionDemoBreite(layout),
              height: innen,
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.centerLeft,
                child: bildDemo,
              ),
            ),
            const SizedBox(width: companionFlaechenAbstand),
          ],
          Expanded(child: kosmo),
        ],
      ),
    );
  }
}
