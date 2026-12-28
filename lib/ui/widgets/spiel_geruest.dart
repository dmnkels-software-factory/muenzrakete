import 'package:material_ui/material_ui.dart';

import '../../core/services/speech.dart';
import '../theme.dart';
import 'companion.dart';
import 'screen_scaffold.dart';

/// Breakpoint für das kompakte Phone-Querformat (UI-Überholung 2, Teil 3 –
/// Entwurf Abschnitt 3): Liegt die verfügbare Höhe nach Safe Area unter
/// diesem Wert (z. B. 332–370 dp auf 844×390, 736×414, 926×428 dp), nutzt
/// [SpielGeruest] die kompakte Kopf- und Fußzeile ohne Scrollen.
const double spielGeruestKompaktHoehe = 480.0;

/// Mindesthöhe der Kopfzeile in dp (Entwurf Abschnitt 4).
const double spielGeruestKopfHoehe = 56.0;

/// Feste Höhe der Fußzeile im kompakten Phone-Querformat (dp, Entwurf
/// Abschnitt 3 und 4): Fortschritts-Chip – Rakete – Hinweis-Leiste.
const double spielGeruestFusszeileKompaktHoehe = 64.0;

/// Standardhöhe der Fußzeile auf Tablets ab [spielGeruestKompaktHoehe] (dp,
/// Entwurf Abschnitt 3).
const double spielGeruestFusszeileTabletHoehe = 96.0;

/// Ob bei [verfuegbareHoehe] (nach Safe Area) das kompakte Phone-Quer-Layout
/// gilt (Schwelle [spielGeruestKompaktHoehe]).
bool istSpielGeruestKompakt(double verfuegbareHoehe) =>
    verfuegbareHoehe < spielGeruestKompaktHoehe;

/// Ob auf dem Bildschirm von [context] das kompakte Phone-Quer-Layout gilt –
/// für Widgets *oberhalb* des [SpielGeruest] (z. B. sein modales Overlay),
/// die dieselbe Entscheidung brauchen wie die Kopfzeile darin: Das Gerüst
/// entscheidet erst im `LayoutBuilder` seines Bodys (verfügbare Höhe nach
/// Safe Area); hier wird dieselbe Schwelle aus dem Bildschirm des
/// `MediaQuery` gerechnet (Bildhöhe ohne Systemleisten).
bool istSpielGeruestKompaktAuf(BuildContext context) {
  final media = MediaQuery.of(context);
  return istSpielGeruestKompakt(media.size.height - media.padding.vertical);
}

/// Höhe der Fußzeile je nach verfügbarer Höhe (Entwurf Abschnitt 3): 64 dp bei
/// Phone-Quer (< 480 dp), 96 dp ab 480 dp.
double spielFusszeilenHoehe(double verfuegbareHoehe) =>
    istSpielGeruestKompakt(verfuegbareHoehe)
    ? spielGeruestFusszeileKompaktHoehe
    : spielGeruestFusszeileTabletHoehe;

/// Mindesthöhe der Kopfzeile je nach verfügbarer Höhe (Entwurf Abschnitt 4).
double spielKopfzeilenHoehe(double verfuegbareHoehe) => spielGeruestKopfHoehe;

/// Berechnete Maße für das Spielfeld von „Münzen sortieren“ (Münz-Reihe und
/// Kisten-/Fächer-Raster) für eine konkrete verfügbare Fläche.
class SortierenMasse {
  const SortierenMasse({
    required this.muenzGroesse,
    required this.kisteBreite,
    required this.kisteHoehe,
    required this.kisteBeispielGroesse,
    required this.fachBreite,
    required this.fachBasisHoehe,
    required this.fachStufe,
    required this.fachInhaltGroesse,
    required this.zeilenAbstand,
    required this.kistenAbstand,
    required this.kisteInnenPadding,
  });

  /// Durchmesser/Höhe der ziehbaren Geldstücke in dp (Tablet 84, Phone-Quer
  /// 48–64 dp).
  final double muenzGroesse;

  /// Breite jeder Kiste in Phase 1 (dp, alle gleich breit, ≥ [AppTouch.zielBox]).
  final double kisteBreite;

  /// Höhe jeder Kiste in Phase 1 (dp, Tablet 128, Phone-Quer 104 bzw. 96).
  final double kisteHoehe;

  /// Größe des Beispiel-Geldstücks in der Kiste (dp).
  final double kisteBeispielGroesse;

  /// Breite jedes Regal-Fachs in Phase 2 (dp, alle gleich breit, ≥ [AppTouch.zielBox]).
  final double fachBreite;

  /// Höhe des ersten (kleinsten) Regal-Fachs in dp (≥ [AppTouch.zielBox]).
  final double fachBasisHoehe;

  /// Höhenzuwachs je weiterem Regal-Fach in dp (aufsteigende Stufen).
  final double fachStufe;

  /// Größe eines abgelegten Geldstücks im Regal-Fach (dp).
  final double fachInhaltGroesse;

  /// Vertikaler Abstand zwischen Münz-Reihe und Kisten-/Fächer-Raster (dp).
  final double zeilenAbstand;

  /// Horizontaler Abstand zwischen benachbarten Kisten/Fächern (dp).
  final double kistenAbstand;

  /// Innenabstand innerhalb der [GameDropZone] (dp).
  final double kisteInnenPadding;

  /// Höhe des [index]-ten Regal-Fachs in Phase 2.
  double fachHoehe(int index) => fachBasisHoehe + index * fachStufe;
}

/// Berechnet die Spielfeld-Maße von „Münzen sortieren“ als reine Funktion aus
/// verfügbarer Breite, verfügbarer Höhe, Kistenanzahl und Modus ([kompakt]).
///
/// Auf Tablets (`!kompakt`, verfügbare Screen-Höhe ≥ 480 dp) bleiben alle Maße
/// unverändert (Münzen 84 dp, Kisten 144×128 dp, Fächer 128×(96 + 16·i) dp) –
/// nur die Breite je Kiste bzw. Fach schrumpft, wenn fünf Stück (AP7: Alter
/// 10) sonst nicht in eine Reihe passen (mindestens 96 dp).
/// Im kompakten Phone-Querformat (`kompakt`, < 480 dp) werden Kisten- und
/// Münzgrößen so bemessen, dass alle vier Kisten bzw. Fächer und alle Münzen
/// ohne Scrollen und ohne Overflow hineinpassen (Entwurf Abschnitt 4:
/// Münzdurchmesser clamp(48…64) dp, Kisten 104 dp hoch, ≥ 48 dp Trefffläche).
SortierenMasse berechneSortierenMasse({
  required double verfuegbareBreite,
  required double verfuegbareHoehe,
  required int anzahlKisten,
  required bool kompakt,
}) {
  final n = anzahlKisten < 1 ? 1 : anzahlKisten;
  if (!kompakt) {
    // Tablet: feste Maße – nur die Breite je Kiste bzw. Fach wird so bemessen,
    // dass alle fünf Kisten (AP7: 5–6 Geldstücke mit 10 Jahren) in einer Reihe
    // bleiben: höchstens 144 bzw. 128 dp, sonst so breit, wie die Reihe passt
    // (mindestens die Ziel-Box, erst wenn die Fläche es erzwingt 48 dp).
    final breiteProBox = (verfuegbareBreite - (n - 1) * AppSpacing.s12) / n;
    final minBreite = breiteProBox < AppTouch.zielBox
        ? AppTouch.min
        : AppTouch.zielBox;
    return SortierenMasse(
      muenzGroesse: 84.0,
      kisteBreite: breiteProBox.clamp(minBreite, 144.0).toDouble(),
      kisteHoehe: 128.0,
      kisteBeispielGroesse: 56.0,
      fachBreite: breiteProBox.clamp(minBreite, 128.0).toDouble(),
      fachBasisHoehe: AppTouch.zielBox,
      fachStufe: 16.0,
      fachInhaltGroesse: 64.0,
      zeilenAbstand: AppSpacing.s24,
      kistenAbstand: AppSpacing.s12,
      kisteInnenPadding: AppSpacing.s12,
    );
  }

  const kistenAbstand = AppSpacing.s12;
  const zeilenAbstand = AppSpacing.s12;
  const innenPadding = AppSpacing.s8;
  final gesamtLuecken = (n - 1) * kistenAbstand;

  // Breite je Kiste bzw. Fach: so breit wie möglich (bis zum Tablet-Maß),
  // nach unten auf die minimale Ziel-Box begrenzt, außer die Gesamtbreite
  // erzwingt schmalere Kisten (mindestens AppTouch.min = 48 dp).
  final breiteProBox = (verfuegbareBreite - gesamtLuecken) / n;
  final minBreite = breiteProBox < AppTouch.zielBox
      ? AppTouch.min
      : AppTouch.zielBox;
  final kisteBreite = breiteProBox.clamp(minBreite, 144.0).toDouble();
  final fachBreite = breiteProBox.clamp(minBreite, 128.0).toDouble();

  // Höhe der Kisten (Entwurf Abschnitt 4: 104 dp auf Phone-Quer); reicht die
  // Höhe nicht einmal für 48 + 12 + 104 = 164 dp, fällt sie auf 96 dp zurück.
  final kisteHoehe = verfuegbareHoehe >= 164.0 ? 104.0 : AppTouch.zielBox;
  final kisteBeispielGroesse = kisteHoehe >= 104.0 ? 38.0 : 32.0;

  // Münzdurchmesser: clamp(48…64) dp (Entwurf Abschnitt 4).
  final muenzGroesse = (verfuegbareHoehe - kisteHoehe - zeilenAbstand)
      .clamp(AppTouch.min, AppTouch.ziehObjekt)
      .toDouble();

  // Phase 2 (Regal): aufsteigende Fächer ab 96 dp, sodass auch das höchste
  // Fach zusammen mit der Münz-Reihe und dem Zeilenabstand hineinpasst.
  final maxFachHoehe = verfuegbareHoehe - muenzGroesse - zeilenAbstand;
  final stufen = n > 1 ? n - 1 : 1;
  final roheStufe = (maxFachHoehe - AppTouch.zielBox) / stufen;
  final fachStufe = roheStufe <= 0
      ? 0.0
      : roheStufe.floorToDouble().clamp(0.0, 16.0).toDouble();

  return SortierenMasse(
    muenzGroesse: muenzGroesse,
    kisteBreite: kisteBreite,
    kisteHoehe: kisteHoehe,
    kisteBeispielGroesse: kisteBeispielGroesse,
    fachBreite: fachBreite,
    fachBasisHoehe: AppTouch.zielBox,
    fachStufe: fachStufe,
    fachInhaltGroesse: 44.0,
    zeilenAbstand: zeilenAbstand,
    kistenAbstand: kistenAbstand,
    kisteInnenPadding: innenPadding,
  );
}

/// Abgeleitete Layout-Informationen des [SpielGeruest] nach Safe Area.
class SpielGeruestMasse {
  const SpielGeruestMasse({
    required this.verfuegbareBreite,
    required this.verfuegbareHoehe,
    required this.kompakt,
  });

  /// Nutzbare Breite nach Safe Area (dp).
  final double verfuegbareBreite;

  /// Nutzbare Höhe nach Safe Area (dp).
  final double verfuegbareHoehe;

  /// `true`, wenn [verfuegbareHoehe] < [spielGeruestKompaktHoehe] (Phone-Quer).
  final bool kompakt;
}

class _SpielGeruestScope extends InheritedWidget {
  const _SpielGeruestScope({required this.masse, required super.child});

  final SpielGeruestMasse masse;

  @override
  bool updateShouldNotify(_SpielGeruestScope oldWidget) =>
      masse.kompakt != oldWidget.masse.kompakt ||
      masse.verfuegbareBreite != oldWidget.masse.verfuegbareBreite ||
      masse.verfuegbareHoehe != oldWidget.masse.verfuegbareHoehe;
}

/// Gemeinsames Layout-Gerüst für Spiel-Screens (UI-Überholung 2, Teil 3 – AP1,
/// Entwurf Abschnitt 1 und 2): `SafeArea → Column[kopf, Expanded(inhalt),
/// fusszeile]`.
///
/// Überlappungsfreiheit entsteht strukturell statt über Schichtreihenfolge:
/// Kopfzeile, Spielbereich (`inhalt`) und Fußzeile bekommen eigene Flex-Slots,
/// kein Element liegt als fixiertes Overlay über dem Inhalt, und der Screen
/// kommt ohne Scrollable aus.
///
/// Bei verfügbarer Höhe unter [spielGeruestKompaktHoehe] (480 dp, Phone-Quer)
/// schaltet das Gerüst auf kompakte Abstände und die feste 64-dp-Fußzeile um;
/// ab 480 dp (Tablets) bleibt das bisherige Layout erhalten (optional über
/// [tabletMittelteil], z. B. für die 320-dp-Seitenpalte im Querformat).
class SpielGeruest extends StatelessWidget {
  const SpielGeruest({
    super.key,
    required this.kopf,
    required this.inhalt,
    this.fusszeile,
    this.tabletMittelteil,
    this.tabletPadding,
    this.tabletLuecke,
    this.overlay,
  });

  /// Kopfzeile des Screens (über dem Spielbereich).
  final Widget kopf;

  /// Spielbereich zwischen Kopf- und Fußzeile (bekommt den restlichen Platz).
  final Widget inhalt;

  /// Fußzeile unter dem Spielbereich (im Kompaktmodus fest
  /// [spielGeruestFusszeileKompaktHoehe] = 64 dp hoch).
  final Widget? fusszeile;

  /// Optionaler Mittelteil-Builder für das Tablet-Layout (Höhe ≥ 480 dp), z. B.
  /// um die bestehende Seitenpalte im Tablet-Querformat beizubehalten. Wird im
  /// Kompaktmodus (< 480 dp) nie verwendet – dort gilt stets `Column[kopf,
  /// Expanded(inhalt), fusszeile]`.
  final Widget Function(BuildContext context, BoxConstraints mass)?
  tabletMittelteil;

  /// Optionales Außenpadding im Tablet-Layout (≥ 480 dp); `null` → Standard
  /// `(16, 12, 16, 12)`. Im Kompaktmodus gilt stets `(12, 4, 12, 4)`.
  final EdgeInsetsGeometry? tabletPadding;

  /// Optionaler Abstand zwischen Kopfzeile und Mittelteil im Tablet-Layout
  /// (≥ 480 dp); `null` → [AppSpacing.s12]. Im Kompaktmodus gilt stets
  /// [AppSpacing.s8].
  final double? tabletLuecke;

  /// Optionales modales Overlay über dem Screen (durchgereicht an
  /// [ScreenScaffold]).
  final Widget? overlay;

  /// Liefert die aktuellen [SpielGeruestMasse] des umgebenden [SpielGeruest],
  /// oder `null`, wenn das Widget außerhalb eines [SpielGeruest] hängt.
  static SpielGeruestMasse? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SpielGeruestScope>()?.masse;

  /// Ob das umgebende [SpielGeruest] im kompakten Phone-Quer-Modus läuft.
  static bool istKompakt(BuildContext context) =>
      maybeOf(context)?.kompakt ?? false;

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      overlay: overlay,
      body: LayoutBuilder(
        builder: (context, mass) {
          final kompakt = istSpielGeruestKompakt(mass.maxHeight);
          final geruestMasse = SpielGeruestMasse(
            verfuegbareBreite: mass.maxWidth,
            verfuegbareHoehe: mass.maxHeight,
            kompakt: kompakt,
          );
          final aussenPadding = kompakt
              ? const EdgeInsets.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.s4,
                  AppSpacing.s12,
                  AppSpacing.s4,
                )
              : tabletPadding ??
                    const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s12,
                      AppSpacing.s16,
                      AppSpacing.s12,
                    );
          final luecke = kompakt
              ? AppSpacing.s8
              : (tabletLuecke ?? AppSpacing.s12);

          Widget mittelteil;
          if (!kompakt && tabletMittelteil != null) {
            mittelteil = LayoutBuilder(builder: tabletMittelteil!);
          } else {
            final fuss = fusszeile;
            mittelteil = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(key: const Key('spiel_feld'), child: inhalt),
                if (fuss != null) ...[
                  SizedBox(
                    key: const Key('companion_abstand'),
                    height: luecke,
                  ),
                  SizedBox(
                    key: const Key('companion_flaeche'),
                    height: spielFusszeilenHoehe(mass.maxHeight),
                    child: fuss,
                  ),
                ],
              ],
            );
          }

          return _SpielGeruestScope(
            masse: geruestMasse,
            child: Padding(
              padding: aussenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  kopf,
                  if (luecke > 0) SizedBox(height: luecke),
                  Expanded(child: mittelteil),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Feste 64-dp-Fußzeile für alle Screens mit Kosmo-Leiste im kompakten
/// Phone-Querformat (UI-Überholung 2, Teil 3 – AP1/AP3): optional ein linker
/// Slot (z. B. Fortschritts-Chip in Minispielen), daneben Rakete (`maskottchen`,
/// 56×64 dp) und Hinweis-Leiste (`hinweis-leiste`, `Expanded`, 48–64 dp hoch,
/// vertikal mittig, bis 3 Zeilen à 16 sp ohne Abschneiden).
class SpielGeruestFusszeile extends StatelessWidget {
  const SpielGeruestFusszeile({
    super.key,
    required this.kosmoText,
    this.kosmoEreignisNr,
    this.sprache,
    this.links,
  });

  /// Aktueller Hinweistext für Kosmo (Anzeige und Sprachausgabe).
  final String kosmoText;

  /// Optionale Ereignis-Nummer für wiederholtes Vorlesen desselben Tipps.
  final int? kosmoEreignisNr;

  /// Optionale Sprachausgabe; `null` → aus dem `ServiceScope`.
  final SpeechService? sprache;

  /// Optionaler führender Baustein links vor der Rakete (z. B. der
  /// Fortschritts-Chip in Minispielen).
  final Widget? links;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (links != null) ...[
          links!,
          const SizedBox(width: AppSpacing.s12),
        ],
        Expanded(
          child: Companion(
            text: kosmoText,
            ereignisNr: kosmoEreignisNr,
            sprache: sprache,
            size: spielGeruestFusszeileKompaktHoehe,
            figurBreite: 56,
            maxLines: 3,
            blasenHoehe: spielGeruestFusszeileKompaktHoehe,
            abstand: AppSpacing.s8,
            textStil: AppText.hinweisLeiste,
            kompakt: true,
          ),
        ),
      ],
    );
  }
}
