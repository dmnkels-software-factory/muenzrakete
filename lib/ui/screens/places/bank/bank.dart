import 'dart:async';
import 'dart:math' show min;

import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/registry/minigame_registry.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt1_orte.dart';
import '../../minigames/sparabenteuer/sparabenteuer_werfen.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/game_drag_item.dart';
import '../../../widgets/minigame_karte.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/sparschwein.dart';
import '../../../widgets/spiel_geruest.dart';
import '../../../widgets/back_circle_button.dart';
import '../../../widgets/symbol_bild.dart';

/// Ort „Bank“ (AK8, AP7; Gestalt nach der UI-Überholung AP4, Entwurf
/// Abschnitt 4 „Sparschwein/Bank“).
///
/// Seit AP7 ist die Bank aktiv: Das Kind zieht Münzen aus seinem Geldsack
/// (sein echtes Taschengeld) in das Sparschwein – der Kontostand
/// aktualisiert sich sofort und der Füllstand wächst sichtbar (AK24). Das
/// Erreichen des Sparziels wird gefeiert (AK23). Die Startkarte des
/// Sparabenteuer-Minispiels kommt aus der Minigame-Registry.
///
/// Die Bank hat seit der UI-Überholung ihren eigenen Rahmen ([BankRahmen])
/// nach den harten Regeln des Entwurfs: Kopfzeile mit Zurück-Kreis (56 dp)
/// und Titel, SafeArea über [ScreenScaffold], alle interaktiven Elemente im
/// normalen Fluss (Zieh-Objekte ≥ 64 dp, Drop-Ziel ≥ 48 dp) – Hochformat
/// Sparziel oben und Geldsack über dem Schwein, Querformat Geldsack links
/// und Schwein mit Sparziel rechts. Gestaltung ausschließlich aus dem
/// zentralen Design-System. Die übrigen Orte laufen weiter im alten
/// gemeinsamen OrtRahmen (Altlast bis AP6).
class BankOrt extends Place {
  const BankOrt();

  @override
  String get id => Welt1Orte.bank;

  @override
  String get name => 'Bank';

  @override
  String get unterzeile => 'Sparen & Zinsen';

  @override
  Widget get pictogram => const Sparschwein(size: 150);

  @override
  Widget buildScreen(BuildContext context) {
    // Der Einstieg entsteht aus der Registry: Ist das Minispiel nicht
    // angemeldet, fehlt die Karte – die Bank selbst läuft weiter (Anf. 4).
    final spiel = minigameRegistry.finde(SparAbenteuerWerfen.idWert);
    // Sparziel-Feier (AK23): Die Flag im Spielstand entscheidet – so wird
    // das Ziel auch gefeiert, wenn es außerhalb der Bank erreicht wurde
    // (z. B. durch eine Sparabenteuer-Runde), und „Juhu!“ bestätigt sie
    // dauerhaft (auch über einen App-Neustart hinweg). Sie läuft über den
    // modalen Overlay-Slot des Rahmens: Eingaben darunter sind blockiert,
    // Überlappungen mit Bedienelementen der Bank sind ausgeschlossen.
    final stand = ZustandScope.maybeOf(context);
    return BankRahmen(
      szene: const BankSzene(),
      aktion: spiel == null
          ? null
          : MinigameKarte(
              key: const Key('bank_minigame_karte'),
              minigame: spiel,
            ),
      aktionKompakt: spiel == null
          ? null
          : MinigameKarte(
              key: const Key('bank_minigame_karte'),
              minigame: spiel,
              kompakt: true,
            ),
      overlay: (stand != null && stand.sparzielUngefeiert)
          ? SparzielFeier(beimWeiter: () => unawaited(stand.sparzielGefeiert()))
          : null,
    );
  }
}

/// Rahmen des Bank-Screens (UI-Überholung AP4): Kopfzeile aus 56-dp-Zurück-
/// Kreis (Key `ort_zurueck_button`) und Titel, Szene mit echten Beschrän-
/// kungen (die Bank baut ihr Layout selbst responsiv auf), Fußzeile mit
/// Kosmo und der Startkarte des Sparabenteuer-Minispiels (Hochformat unter
/// der Szene, Querformat nebeneinander – dort ist Höhe knapp) – kein
/// `Stack`/`Positioned` für Interaktives, SafeArea über [ScreenScaffold],
/// modale Overlays über dessen Overlay-Slot.
///
/// Abstände (UI-Überholung 2, Teil 2 – AP8, Kriterium 5): Zwischen den
/// getrennten Blöcken – Kopfzeile, Szene, Startkarte des Minispiels und
/// Kosmo-Leiste – liegen in allen vier Prüfgrößen mindestens 12 dp. Wird
/// der Platz knapp, gibt die Szene die Höhe an das Sparschwein weiter
/// (siehe [BankSzene]); die Abstände bleiben fest.
class BankRahmen extends StatelessWidget {
  const BankRahmen({
    super.key,
    required this.szene,
    this.aktion,
    this.aktionKompakt,
    this.overlay,
  });

  /// Bankszene (responsiver eigener Aufbau).
  final Widget szene;

  /// Optionale Aktion unter der Szene – die Startkarte des Minispiels.
  final Widget? aktion;

  /// Optionale kompakte Startkarte (56 dp hoch) für die Kopfzeile im
  /// Phone-Querformat; `null` → verwendet [aktion].
  final Widget? aktionKompakt;

  /// Modales Overlay über dem ganzen Screen (`Positioned.fill`-Wurzel, z. B.
  /// die Sparziel-Feier).
  final Widget? overlay;

  Future<void> _zurueckZurUebersicht(BuildContext context) async {
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      await nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Gemeinsames SpielGeruest (UI-Überholung 2, Teil 3 – AP3): auf Tablets
    // unverändertes Layout (pixelidentisch zu den Tablet-Goldens), im
    // Phone-Querformat (< 480 dp) kompakte 56-dp-Kopfzeile mit Startkarte,
    // Szene ohne Scrollen und 64-dp-Fußzeile.
    return SpielGeruest(
      key: const Key('ort_screen_bank'),
      overlay: overlay,
      kopf: _BankKopf(
        zurueck: () => _zurueckZurUebersicht(context),
        aktionKompakt: aktionKompakt ?? aktion,
      ),
      inhalt: Center(child: szene),
      fusszeile: const SpielGeruestFusszeile(kosmoText: KosmoTexte.bank),
      tabletMittelteil: (context, mass) {
        final geruest = SpielGeruest.maybeOf(context);
        final quer = geruest != null
            ? geruest.verfuegbareBreite > geruest.verfuegbareHoehe
            : mass.maxWidth > mass.maxHeight;
        const kosmo = Companion(text: KosmoTexte.bank, size: 84);
        final fusszeile = quer
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(child: kosmo),
                  const SizedBox(width: AppSpacing.s24),
                  ?aktion,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (aktion != null) ...[
                    Center(child: aktion!),
                    // Mindestabstand getrennter Blöcke (AP8, Kriterium 5):
                    // 12 dp zwischen der Startkarte und der Kosmo-Leiste.
                    const SizedBox(height: AppSpacing.s12),
                  ],
                  // Hochformat: nichts rechts neben Kosmo – die Leiste
                  // füllt die Breite.
                  kosmo,
                ],
              );

        // Zwischen Kopfzeile, Szene und Fußzeile liegen je 12 dp (AP8,
        // Kriterium 5): Die Szene füllt bei knappem Platz ihren Slot ganz,
        // dann sind diese Innenabstände der gesamte Abstand der Blöcke.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: Center(child: szene)),
            const SizedBox(height: AppSpacing.s12),
            fusszeile,
          ],
        );
      },
    );
  }
}

/// Kopfzeile der Bank: Zurück-Kreis (56 dp) und Titel; im kompakten
/// Phone-Querformat steht die kompakte 56-dp-Startkarte des Minispiels rechts
/// in derselben Zeile, damit der Spielbereich die volle Höhe bekommt.
class _BankKopf extends StatelessWidget {
  const _BankKopf({required this.zurueck, this.aktionKompakt});

  final VoidCallback zurueck;
  final Widget? aktionKompakt;

  @override
  Widget build(BuildContext context) {
    final kompakt = SpielGeruest.istKompakt(context);
    return ConstrainedBox(
      key: const Key('spiel-kopf'),
      constraints: const BoxConstraints(minHeight: spielGeruestKopfHoehe),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          BackCircleButton(
            key: const Key('ort_zurueck_button'),
            symbol: Symbol.haus,
            semantischesLabel: 'Zurück zur Spielwelt',
            onTap: zurueck,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: kompakt
                ? Text(
                    'Bank',
                    style: AppText.kopfTitelKompakt,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  )
                : const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Bank', style: AppText.titel),
                  ),
          ),
          if (kompakt && aktionKompakt != null) ...[
            const SizedBox(width: AppSpacing.s12),
            aktionKompakt!,
          ],
        ],
      ),
    );
  }
}

/// Fasst gleiche Geldstücke in der Reihenfolge ihres ersten Auftretens
/// zusammen (z. B. `[2000, 2000, 200]` → `[(cent: 2000, anzahl: 2),
/// (cent: 200, anzahl: 1)]`).
///
/// Begrenzt den kompakten Geldsack im Phone-Querformat auch bei hohen
/// Beträgen (z. B. 123,45 € mit sechs 20-€-Scheinen) auf höchstens die
/// vorhandenen Euro-Nennwerte – ohne Scrollen und ohne Touch-Targets unter
/// [AppTouch.min] (48 dp).
List<({int cent, int anzahl})> stapelGeldstuecke(List<int> stuecke) {
  final zaehler = <int, int>{};
  for (final cent in stuecke) {
    zaehler[cent] = (zaehler[cent] ?? 0) + 1;
  }
  return [
    for (final eintrag in zaehler.entries)
      (cent: eintrag.key, anzahl: eintrag.value),
  ];
}

/// Die Bankszene: Sparziel-Anzeige (Kontostand mit Münz-Füllstand im
/// Schwein), Geldsack mit ziehbarem Taschengeld und das große Sparschwein
/// als Drop-Ziel.
///
/// Der Aufbau ist responsiv über einen LayoutBuilder (die Szene bekommt vom
/// Rahmen echte Beschränkungen): Hochformat stapelt Sparziel, Geldsack und
/// Schwein untereinander, Querformat stellt den Geldsack neben Schwein und
/// Sparziel – Zieh-Objekt und Drop-Ziel bleiben so immer gleichzeitig
/// sichtbar und per Drag erreichbar.
///
/// Wird eine Münze im Geldsack nur angetippt (Issue „Münze nur angetippt“,
/// AP1), sagt Kosmo über [KosmoZusatzHinweis], dass man sie ziehen muss –
/// ohne Fehler, ohne Betrag; nach einer Einzahlung zeigt er wieder seine
/// Bank-Anleitung.
class BankSzene extends StatefulWidget {
  const BankSzene({super.key});

  @override
  State<BankSzene> createState() => _BankSzeneState();
}

class _BankSzeneState extends State<BankSzene> {
  /// Münze aus dem Geldsack in das Sparschwein gezogen (AK24): Der Betrag
  /// wandert sofort vom Taschengeld ins Sparschwein und wird gesichert;
  /// Zuhörer bauen die Szene mit dem neuen Kontostand sofort neu auf. Erreicht
  /// genau diese Einzahlung das Sparziel, setzt der Spielstand die Feier-Flag
  /// – der Rahmen zeigt die Feier dann im selben Neuaufbau (AK23).
  bool _einzahlen(int cent) {
    final stand = ZustandScope.maybeOf(context);
    if (stand == null) return false;
    unawaited(stand.zahleEin(cent));
    // Die Münze wurde gezogen: Kosmos Hinweis zum Ziehen aus einem Tipp
    // (siehe [_muenzeAntippen]) hat gewirkt – die Blase zeigt wieder die
    // Bank-Anleitung, ohne sie neu vorzulesen.
    KosmoZusatzHinweis.instanz.zuruecksetzen();
    return true;
  }

  /// Ein Tipp auf eine Münze im Geldsack (Issue „Münze nur angetippt: keine
  /// Hilfe, dass man ziehen muss“, AP1): Kosmo zeigt und spricht
  /// [KosmoTexte.zieheMuenze]. Der Tipp zählt nichts und ändert keinen Betrag
  /// – erst das Ziehen zahlt ein ([_einzahlen]).
  static void _muenzeAntippen() =>
      KosmoZusatzHinweis.instanz.zeigen(KosmoTexte.zieheMuenze);

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    final ziel = stand?.sparzielCent ?? 0;
    final gespart = stand?.sparschweinCent ?? 0;
    final taschengeld = stand?.taschengeldCent ?? 0;
    final fortschritt = ziel <= 0
        ? 0.0
        : (gespart / ziel).clamp(0.0, 1.0).toDouble();
    // Anzeige-Klemme (Issue „Sparziel bleibt nach der Feier bei 5 €“, AP3,
    // K8): Solange die Feier offen ist (sparzielUngefeiert), zeigt die
    // Sparziel-Zeile links nie mehr als das Ziel – „5,00 € / 5,00 €“ statt
    // „11,40 € / 5,00 €“. In Cent gerechnet, nie auf formatiertem Text.
    // Rechter Betrag und Balken bleiben unverändert; nach der Feier liegt
    // das Ziel über dem Stand (AP1), und die Klemme ändert nichts mehr.
    // Liegt der Stand nicht über dem Ziel (exakter Treffer), zeigt links
    // auch die Klemme den Stand.
    final angezeigt = stand?.sparzielUngefeiert ?? false
        ? min(gespart, ziel)
        : gespart;

    // Der Geldsack zeigt das eigene Taschengeld als Münzen und Scheine.
    final sackStuecke = Geld.stueckeln(taschengeld);

    // Querformat nach dem GERÄTE-Seitenverhältnis (MediaQuery), nicht nach
    // dem Platz der Szene: Hochformat mit Systemleisten hat ebenfalls einen
    // breiteren als hohen Szenen-Slot und bleibt trotzdem Hochformat
    // (Entwurf: Portrait untereinander, Landscape nebeneinander).
    final groesse = MediaQuery.sizeOf(context);
    final quer = groesse.width > groesse.height;

    final kompakt = SpielGeruest.istKompakt(context);

    return LayoutBuilder(
      builder: (context, mass) {
        if (kompakt) {
          // Kompaktes Phone-Querformat (< 480 dp Höhe): Links der Geldsack über
          // die volle Spielbereich-Höhe (gleiche Stückelungen gestapelt,
          // Münzen ≥ 48 dp, ohne FittedBox-Schrumpfen), rechts Sparziel-Anzeige
          // über dem Sparschwein (wie im Tablet-Querformat) – passt auch bei
          // großen Beträgen ohne Überlauf und ohne Scrollen in 188–226 dp Höhe.
          final schweinBreite = ((mass.maxHeight - 96.0) / 0.72)
              .clamp(AppTouch.zielBox, 164.0)
              .toDouble();
          final sparziel = _sparzielAnzeige(
            ziel: ziel,
            angezeigt: angezeigt,
            fortschritt: fortschritt,
            kompakt: true,
          );
          final geldsack = _geldsackKarte(sackStuecke, kompakt: true);
          final schwein = _sparschweinKarte(
            fortschritt,
            groesse: schweinBreite,
            kompakt: true,
          );
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(child: geldsack),
              const SizedBox(width: AppSpacing.s12),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  sparziel,
                  const SizedBox(height: AppSpacing.s8),
                  schwein,
                ],
              ),
            ],
          );
        }

        // Das Schwein passt seine Größe der verfügbaren Höhe an: In
        // Querformat mit Systemleisten (1280×800, Slot ~383 dp) wäre die
        // Karte sonst zu hoch. Zurückgehalten werden die Flächen, die neben
        // bzw. über dem Schwein stehen (Sparziel-Karte ~104, Geldsack-Karte
        // ~284, Abstände); die Karte selbst braucht 56 plus 0,72 × Breite.
        // Die Untergrenze bleibt weit über dem harten 48-dp-Minimum des
        // Drop-Ziels, die Obergrenze ist die Normalgröße 320.
        final reserviert = quer ? 172.0 : 468.0;
        final schweinBreite = (((mass.maxHeight - reserviert) / 0.72))
            .clamp(200.0, 320.0)
            .toDouble();
        final sparziel = _sparzielAnzeige(
          ziel: ziel,
          angezeigt: angezeigt,
          fortschritt: fortschritt,
          kompakt: false,
        );
        final geldsack = _geldsackKarte(sackStuecke, kompakt: false);
        final schwein = _sparschweinKarte(
          fortschritt,
          groesse: schweinBreite,
          kompakt: false,
        );

        Widget inhalt;
        if (quer) {
          inhalt = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(child: Center(child: geldsack)),
                  const SizedBox(width: AppSpacing.s16),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      sparziel,
                      const SizedBox(height: AppSpacing.s12),
                      schwein,
                    ],
                  ),
                ],
              ),
            ],
          );
        } else {
          // Hochformat: Kontostand oben zentral, dann Geldsack und Schwein
          // untereinander (Entwurf: Portrait untereinander).
          inhalt = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              sparziel,
              const SizedBox(height: AppSpacing.s12),
              geldsack,
              const SizedBox(height: AppSpacing.s12),
              schwein,
            ],
          );
        }

        // Fallback für Flächen UNTERHALB der Zielauflösungen (z. B. die
        // Standard-Testfläche 800×600 der Unit-Tests): Der Inhalt wird
        // gleichmäßig eingeschraubt, statt zu überlaufen. Auf allen vier
        // Ziel-Varianten (800×1280, 1920×1200, Hoch/Quer) passt der Inhalt
        // naturgroß – der Skalierungsfaktor bleibt dort 1, die Touch-Targets
        // werden nie verkleinert.
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(width: mass.maxWidth, child: inhalt),
        );
      },
    );
  }

  /// Sparziel-Anzeige (der „Kontostand“ der Bank, Entwurf Abschnitt 4):
  /// Geschenk-Piktogramm, Fortschrittsbalken und Betrag (links / Ziel) in
  /// Display-Größe – der Kontostand aktualisiert sich mit jeder Einzahlung
  /// sofort (AK24) und ist ohne Lesekenntnisse als wachsender Balken und
  /// Münzstapel im Schwein sichtbar.
  ///
  /// [angezeigt] ist der linke Betrag in Cent: der Stand, während die Feier
  /// offen ist aber höchstens das Ziel (Anzeige-Klemme, AP3 – siehe
  /// [build]); der Balken ([fortschritt]) und der rechte Betrag ([ziel])
  /// bleiben davon unberührt.
  Widget _sparzielAnzeige({
    required int ziel,
    required int angezeigt,
    required double fortschritt,
    required bool kompakt,
  }) {
    return DecoratedBox(
      key: const Key('sparziel_anzeige'),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: kompakt
            ? const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s4,
              )
            : const EdgeInsets.all(AppSpacing.s16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: kompakt ? 32 : AppTouch.min,
              height: kompakt ? 32 : AppTouch.min,
              decoration: const BoxDecoration(
                color: AppColors.hintergrund,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              // Dasselbe Geschenk-Symbol wie in der Feier unten.
              child: SymbolBild(Symbol.geschenk, groesse: kompakt ? 20 : 30),
            ),
            SizedBox(width: kompakt ? AppSpacing.s8 : AppSpacing.s12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: kompakt ? AppSpacing.s8 : AppSpacing.s16,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.chip),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          stops: [fortschritt, fortschritt],
                          colors: const [AppColors.gold, AppColors.bahn],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        key: const Key('sparziel_betrag'),
                        '${Geld.anzeigen(angezeigt)} / ${Geld.anzeigen(ziel)}',
                        style: kompakt ? AppText.fliessFett : AppText.display,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Der Geldsack des Kindes: das eigene Taschengeld als ziehbare Münzen und
  /// Scheine (AK24). Ohne Taschengeld zeigt er freundlich, dass erst gespielt
  /// werden muss. Die Stücke liegen in einer `Wrap` – bei viel Taschengeld
  /// wächst die Karte in die zweite Reihe, statt die Touch-Targets
  /// zusammenzuschieben; im kompakten Phone-Querformat werden gleiche
  /// Stückelungen mit Anzahl-Abzeichen gestapelt (höchstens ein Eintrag je
  /// Nennwert), damit auch hohe Beträge sicher ohne Scrollen hineinpassen.
  Widget _geldsackKarte(List<int> stuecke, {required bool kompakt}) {
    final stapel = kompakt ? stapelGeldstuecke(stuecke) : const [];
    final kompaktGroesse = stapel.length > 4 ? AppTouch.min : 52.0;
    return DecoratedBox(
      key: const Key('geldsack'),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (kompakt)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/geldsack.png',
                    width: 32,
                    height: 26,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  const Text('Geldsack', style: AppText.fliessFett),
                ],
              )
            else ...[
              const Text('Geldsack', style: AppText.karte),
              const SizedBox(height: AppSpacing.s4),
              Image.asset(
                'assets/images/geldsack.png',
                width: 150,
                height: 120,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ],
            SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
            if (stuecke.isEmpty)
              Text(
                key: const Key('geldsack_leer'),
                'leer – spiele ein Minispiel!',
                style: kompakt
                    ? AppText.hinweisLeiste.copyWith(
                        fontWeight: FontWeight.w700,
                      )
                    : AppText.fliessFett,
              )
            else if (kompakt)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.s4,
                runSpacing: AppSpacing.s4,
                children: [
                  for (final eintrag in stapel)
                    _kompaktGeldsackStueck(
                      cent: eintrag.cent,
                      anzahl: eintrag.anzahl,
                      groesse: kompaktGroesse,
                    ),
                ],
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.s4,
                runSpacing: AppSpacing.s4,
                children: [
                  for (final cent in stuecke)
                    ZiehbaresGeldstueck(
                      cent: cent,
                      keyPraefix: 'geldsack',
                      groesse: 84,
                      minGroesse: AppTouch.ziehObjekt,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      beimAntippen: _muenzeAntippen,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Ziehbares Geldstück im kompakten Geldsack: bei `anzahl == 1` ein einzelnes
  /// [ZiehbaresGeldstueck], bei `anzahl > 1` ein [GameDragItem] mit
  /// nicht-überlappendem Anzahl-Abzeichen (z. B. „6×“) neben dem Geldstück.
  Widget _kompaktGeldsackStueck({
    required int cent,
    required int anzahl,
    required double groesse,
  }) {
    if (anzahl <= 1) {
      return ZiehbaresGeldstueck(
        cent: cent,
        keyPraefix: 'geldsack',
        groesse: groesse,
        minGroesse: AppTouch.min,
        padding: EdgeInsets.zero,
        beimAntippen: _muenzeAntippen,
      );
    }
    return GameDragItem<int>(
      key: Key('geldsack_$cent'),
      daten: cent,
      label:
          '${Geld.wertzahl(cent)} ${Geld.einheit(cent)} ziehen '
          '($anzahl vorhanden)',
      minGroesse: AppTouch.min,
      beimAntippen: _muenzeAntippen,
      kind: ColoredBox(
        color: Colors.transparent,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GeldStueckWidget(cent: cent, groesse: groesse),
            const SizedBox(width: AppSpacing.s4),
            DecoratedBox(
              key: Key('geldsack_anzahl_$cent'),
              decoration: const BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.all(
                  Radius.circular(AppRadius.chip),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Text(
                  '$anzahl×',
                  style: AppText.hinweisLeiste.copyWith(
                    color: AppColors.textAufGold,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                ),
              ),
            ),
          ],
        ),
      ),
      zug: GeldStueckWidget(cent: cent, groesse: groesse + 12),
    );
  }

  /// Das große Sparschwein: Drop-Ziel mit sichtbarem Füllstand (AK22/AK24).
  /// [groesse] ist die Breite des Schweins (Normalgröße 320, in Querformat
  /// mit Systemleisten angepasst – siehe LayoutBuilder oben).
  Widget _sparschweinKarte(
    double fortschritt, {
    double groesse = 320,
    required bool kompakt,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s16),
        child: SparschweinZiel(
          size: groesse,
          fuellstand: fortschritt,
          beiEinzahlung: _einzahlen,
        ),
      ),
    );
  }
}

/// Feier, wenn das echte Sparziel erreicht ist (AK23): Geschenk pulsiert,
/// Sterne strahlen, Erfolgs-Jingle und Kosmos Lob – alles endlich animiert,
/// damit `pumpAndSettle` in Tests endet. Der Weiter-Button (56 dp,
/// „Candy-Button“) schließt die Feier.
class SparzielFeier extends StatefulWidget {
  const SparzielFeier({super.key, required this.beimWeiter});

  final VoidCallback beimWeiter;

  @override
  State<SparzielFeier> createState() => _SparzielFeierState();
}

class _SparzielFeierState extends State<SparzielFeier>
    with SingleTickerProviderStateMixin {
  /// Entry-Puls des Geschenks (≤ 300 ms und nur transform, Entwurf
  /// Abschnitt 5 – danach steht die Feier still, Goldens bleiben gleich).
  late final AnimationController _puls = AnimationController(
    vsync: this,
    duration: AppMotion.entry,
  );

  bool _gefeiert = false;

  @override
  void initState() {
    super.initState();
    _puls.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gefeiert) return;
    _gefeiert = true;
    // Einmalig beim Erscheinen: Jingle und Kosmo Lob (AK23).
    final dienste = ServiceScope.maybeOf(context);
    dienste?.sound.play(SoundEffekt.erfolg);
    dienste?.sprache.speak(KosmoTexte.sparzielErreicht);
  }

  @override
  void dispose() {
    _puls.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      key: const Key('sparziel_feier'),
      child: ColoredBox(
        color: AppColors.scrim,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s8),
            child: Center(
              // Skaliert die Feier-Karte auf den Platz der Bankszene herunter –
              // der Weiter-Button bleibt so immer voll sichtbar und antippbar.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.karte,
                borderRadius: BorderRadius.all(
                  Radius.circular(AppRadius.panel),
                ),
                boxShadow: AppShadows.dialog,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s32,
                  AppSpacing.s24,
                  AppSpacing.s32,
                  AppSpacing.s24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _puls,
                      builder: (context, kind) {
                        final t = Curves.easeOutBack.transform(_puls.value);
                        return Transform.scale(
                          scale: 0.4 + 0.6 * t,
                          child: kind,
                        );
                      },
                      child: const SymbolBild(Symbol.geschenk, groesse: 110),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Juhu!',
                      style: AppText.display.copyWith(color: AppColors.primaer),
                    ),
                    Text('Dein Sparziel ist erreicht!', style: AppText.karte),
                    const SizedBox(height: AppSpacing.s8),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SymbolBild(Symbol.stern, groesse: 54),
                        SymbolBild(Symbol.stern, groesse: 66),
                        SymbolBild(Symbol.stern, groesse: 54),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    PrimaryCtaButton(
                      key: const Key('sparziel_feier_weiter'),
                      label: 'Juhu!',
                      symbol: Symbol.pfeilRechtsAktion,
                      onTap: widget.beimWeiter,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    ),
    );
  }
}
