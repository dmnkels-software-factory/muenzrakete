import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/services/service_scope.dart';
import '../../../core/services/sound.dart';
import '../../../core/state/character.dart';
import '../../../core/state/game_state.dart';
import '../../../core/state/outfit.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/auto_scale_text.dart';
import '../../widgets/back_circle_button.dart';
import '../../widgets/character_view.dart';
import '../../widgets/companion.dart';
import '../../widgets/spiel_geruest.dart';
import '../../widgets/symbol_bild.dart';

/// Garderobe des Charakters (AP8, AK29/AK30 – Gestalt nach UI-Überholung AP3
/// und UI-Überholung 2, Teil 2 – AP7, Entwurf `10_ankleide_*`).
///
/// Layout nach Entwurf: Hochformat steht die Figur oben auf einer weißen
/// Karte (sanfte Idle-Bewegung), **direkt darunter** – mit 12 dp, ohne
/// Leerraum – die Karte mit der Kopf-Reihe; beide füllen die Fläche bis zur
/// Kosmo-Leiste im Verhältnis 2 : 3 (Vorschau : Liste,
/// [AppGarderobe.vorschauFlex]/[AppGarderobe.listeFlex]), die Kacheln der
/// Reihe wachsen mit ihrer Karte. Querformat steht die Figur links und die
/// Reihe rechts. Alle Bereiche liegen im normalen Fluss – **kein**
/// `Stack`/`Positioned` für Interaktives –, die Reihe scrollt, sollte sie je
/// mehr Platz brauchen, und die Figur skaliert sich herunter, deshalb kann
/// sich nichts überlappen und nichts überlaufen (geprüft bei 800×1280 und
/// 1920×1200, Hoch- und Querformat, in `test/ui`). Kopfzeile mit
/// Zurück-Kreis (56 dp) und Titel in der Bereichsfarbe Violett, SafeArea über
/// [ScreenScaffold], Kosmo erklärt unten per Text und Sprachausgabe.
///
/// Die Reihe „Kopf“ (AP7, Entwurf `10_ankleide_*`): „Ohne“, „Zauberhut“,
/// „Kappe“ und „Sternbrille“ stehen als Kacheln mit Kopf-Vorschau nebeneinander
/// (schmal: in zwei Spalten). Genau eine Auswahl ist aktiv; wählt das Kind ein
/// anderes Teil, wird das vorherige ausgezogen (Modell: [GameState.outfitAnlegen]),
/// ein Tipp auf das aktive Teil oder auf „Ohne“ zieht alles ab. Gesperrte
/// Teile zeigen Schloss plus Bedingung als Piktogramm (Rakete mit Level-Zahl
/// bzw. Stern mit Anzahl) und bleiben gesperrt – Kosmo erklärt freundlich, wie
/// sie freigeschaltet werden, ohne Vorwurf, ohne Kauf (Anforderung 14).
///
/// Bedienung unverändert (Keys stabil, die Abnahmetests bleiben grün): Der
/// Kleidungs-Knopf der Spielwelt (`charakter_ankleiden_button`) öffnet diese
/// Garderobe – die eigene Figur daneben ist nur Anzeige (Issue „Garderobe
/// oben rechts“, Variante A). Freigeschaltete Teile ziehen sich per Tipp an
/// beziehungsweise wieder aus – sofort an der großen Figur sichtbar und
/// gesichert (AK30). Der Haus-Button oben links führt zurück in die
/// Spielwelt.
class AnkleideScreen extends StatefulWidget {
  const AnkleideScreen({super.key});

  @override
  State<AnkleideScreen> createState() => _AnkleideScreenState();
}

class _AnkleideScreenState extends State<AnkleideScreen> {
  /// Kosmos aktueller Hinweis – reagiert auf gesperrte Tipps.
  String _kosmoText = KosmoTexte.ankleide;

  /// Fortlaufende Nummer des letzten Hinweis-Ereignisses (0 = noch keins):
  /// Tippt das Kind ein gesperrtes Teil zum zweiten Mal an, bleibt der Tipp
  /// derselbe, und Kosmo liest ihn über die neue Nummer trotzdem erneut vor
  /// (Issue „Spielstand sicher speichern …“, AP10 – AK21).
  int _kosmoEreignis = 0;

  void _kosmo(String text) => setState(() {
    _kosmoText = text;
    _kosmoEreignis++;
  });

  Future<void> _zurueck(BuildContext context) async {
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      await nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    final character = stand?.character;

    // Gemeinsames SpielGeruest (UI-Überholung 2, Teil 3 – AP3): auf Tablets
    // unverändertes Layout (pixelidentisch zu den Tablet-Goldens), im
    // Phone-Querformat (< 480 dp) ohne Scrollable mit 4 Kacheln nebeneinander
    // und 64-dp-Fußzeile.
    return SpielGeruest(
      key: const Key('ankleide_screen'),
      kopf: _Kopfzeile(zurueck: () => _zurueck(context)),
      inhalt: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 2, child: _figurKarte(stand, character, kompakt: true)),
          const SizedBox(width: AppSpacing.s12),
          Expanded(flex: 5, child: _auswahlKarteKompakt(stand, character)),
        ],
      ),
      fusszeile: SpielGeruestFusszeile(
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
      ),
      tabletMittelteil: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, mass) {
                // Querformat: Figur links, Reihe rechts (Entwurf
                // „Charakter“), beide Karten füllen die Höhe. Hochformat
                // (Entwurf `10_ankleide_hoch`, Flex 2:3): Vorschau-Karte
                // oben mit zwei Fünftel der Höhe, Auswahl-Karte direkt
                // darunter mit drei Fünfteln – beide füllen die Fläche bis
                // zur Kosmo-Leiste, die Kacheln der Reihe wachsen mit der
                // Karte.
                final quer = mass.maxWidth > mass.maxHeight;
                final figur = _figurKarte(stand, character, kompakt: false);
                if (quer) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: figur),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: _auswahlKarte(stand, character, fuellen: true),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    Expanded(flex: AppGarderobe.vorschauFlex, child: figur),
                    const SizedBox(height: AppSpacing.s12),
                    Expanded(
                      flex: AppGarderobe.listeFlex,
                      child: _auswahlKarte(
                        stand,
                        character,
                        fuellen: true,
                        kachelnWachsen: true,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          // Kosmo unten erklärt die Garderobe (AK11-Muster wie in der
          // Spielwelt: eigene Zeile im Fluss, nichts überlappt ihn). Die
          // Leiste füllt die Breite (AP3), nichts steht rechts daneben; 12 dp
          // Luft zur Karte darüber (AP7, Mindestabstand).
          const SizedBox(height: AppSpacing.s12),
          Companion(
            text: _kosmoText,
            ereignisNr: _kosmoEreignis,
            size: 84,
          ),
        ],
      ),
    );
  }

  /// Große Live-Vorschau: der eigene Charakter mit allen angezogenen Teilen
  /// auf einer weißen Karte (AK30 – jede Änderung ist sofort sichtbar). Die
  /// Figur wächst mit der Karte ([AppGarderobe.vorschauMin] bis
  /// [AppGarderobe.vorschauMax]), im Hochformat füllt sie die Höhe über der
  /// Kopf-Reihe.
  Widget _figurKarte(
    GameState? stand,
    Character? character, {
    required bool kompakt,
  }) {
    return DecoratedBox(
      // Key für die Screen-Prüfung (UI-Überholung 2, Teil 2): stabiler Name
      // der Karte in Befund-Liste und Testbericht.
      key: const Key('ankleide_figur_karte'),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
        boxShadow: AppShadows.karte,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
        child: Padding(
          padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s16),
          child: character == null
              ? Center(
                  child: Text(
                    'Erstelle zuerst deinen Charakter',
                    style: AppText.fliess,
                  ),
                )
              : Column(
                  children: [
                    Text(
                      'So siehst du aus!',
                      style: kompakt
                          ? AppText.hinweisLeiste.copyWith(
                              fontWeight: FontWeight.w800,
                            )
                          : AppText.karte,
                    ),
                    SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, mass) {
                          final hoehe = mass.maxHeight.isFinite
                              ? mass.maxHeight
                              : AppGarderobe.vorschauMax;
                          final size = kompakt
                              ? hoehe.clamp(96.0, 180.0).toDouble()
                              : hoehe
                                    .clamp(
                                      AppGarderobe.vorschauMin,
                                      AppGarderobe.vorschauMax,
                                    )
                                    .toDouble();
                          return Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _IdleFigur(
                                character: character,
                                outfits:
                                    stand?.angezogeneOutfits ??
                                    const <OutfitTeil>{},
                                size: size,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Kompakte Auswahl-Karte im Phone-Querformat (< 480 dp Höhe, AP3): alle
  /// vier Kopf-Kacheln stehen nebeneinander in einer Reihe ohne Scrollable,
  /// komplett sichtbar und sofort antippbar.
  Widget _auswahlKarteKompakt(GameState? stand, Character? character) {
    return DecoratedBox(
      key: const Key('ankleide_auswahl_karte'),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
        boxShadow: AppShadows.karte,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s8,
          ),
          child: stand == null || character == null
              ? const Center(
                  child: Text(
                    'Erstelle zuerst deinen Charakter',
                    style: AppText.fliess,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      OutfitKategorie.kopf.label.toUpperCase(),
                      key: const Key('ankleide_reihe_kopf'),
                      style: AppText.hinweis.copyWith(
                        color: AppColors.textGedaempft,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, kachel)
                            in _kopfAuswahl(
                              stand,
                              character,
                              vorschauGroesse: 48,
                              kompakt: true,
                            ).indexed) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.s8),
                          Expanded(child: _Erscheinen(nr: i, child: kachel)),
                        ],
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Karte mit der Kopf-Reihe: „Ohne“ und alle Teile der Kategorie Kopf als
  /// Kacheln nebeneinander (Entwurf `10_ankleide_*`). Mit [fuellen] füllt
  /// sie ihre Fläche (drei Fünftel der Höhe im Hochformat, volle Höhe neben
  /// der Vorschau im Querformat) und hält die Reihe mittig. Mit
  /// [kachelnWachsen] (Hochformat) wächst der Kopf-Ausschnitt jeder Kachel
  /// mit der Kachelbreite bis [AppGarderobe.kopfVorschauMax], damit die
  /// Kacheln die größere Karte füllen; ohne bleibt er bei
  /// [AppGarderobe.kopfVorschau] (Querformat unverändert). Bei knappem
  /// Platz scrollt sie (harte Layout-Regel „kein Overflow“).
  Widget _auswahlKarte(
    GameState? stand,
    Character? character, {
    required bool fuellen,
    bool kachelnWachsen = false,
  }) {
    return DecoratedBox(
      key: const Key('ankleide_auswahl_karte'),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel)),
        boxShadow: AppShadows.karte,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: stand == null || character == null
              ? Center(
                  child: Text(
                    'Erstelle zuerst deinen Charakter',
                    style: AppText.fliess,
                  ),
                )
              : LayoutBuilder(
                  builder: (context, mass) {
                    // Vier Kacheln in eine Reihe, so breit jede mindestens
                    // [AppGarderobe.kachelMinBreite] bleibt; sonst zwei
                    // Spalten (Querformat auf 1280 dp).
                    final spalten =
                        mass.maxWidth / AppGarderobe.spaltenVoll >=
                            AppGarderobe.kachelMinBreite
                        ? AppGarderobe.spaltenVoll
                        : AppGarderobe.spaltenSchmal;
                    // Kopf-Ausschnitt der Kacheln: Innenbreite der Kachel
                    // (Breite je Spalte minus Padding und Rand), quadratisch,
                    // zwischen dem festen Maß und dem Maximum.
                    final kachelBreite =
                        (mass.maxWidth - (spalten - 1) * AppSpacing.s12) /
                        spalten;
                    final vorschauGroesse = kachelnWachsen
                        ? (kachelBreite -
                                  2 * AppSpacing.s12 -
                                  2 * AppGarderobe.kachelRand)
                              .clamp(
                                AppGarderobe.kopfVorschau,
                                AppGarderobe.kopfVorschauMax,
                              )
                              .toDouble()
                        : AppGarderobe.kopfVorschau;
                    final kacheln = _kopfAuswahl(
                      stand,
                      character,
                      vorschauGroesse: vorschauGroesse,
                    );
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: fuellen ? mass.maxHeight : 0,
                        ),
                        child: Column(
                          mainAxisAlignment: fuellen
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              OutfitKategorie.kopf.label.toUpperCase(),
                              key: const Key('ankleide_reihe_kopf'),
                              style: AppText.hinweis.copyWith(
                                color: AppColors.textGedaempft,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s12),
                            _KopfReihe(
                              spalten: spalten,
                              kacheln: [
                                for (final (i, kachel) in kacheln.indexed)
                                  _Erscheinen(nr: i, child: kachel),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  /// Die Auswahl der Reihe „Kopf“: zuerst „Ohne“ (nichts auf dem Kopf), dann
  /// alle Kopf-Teile in Katalog-Reihenfolge. Genau eine Kachel ist aktiv
  /// ([GameState.outfitDerKategorie] liefert höchstens eines).
  /// [vorschauGroesse] ist die Kantenlänge des Kopf-Ausschnitts jeder Kachel.
  List<Widget> _kopfAuswahl(
    GameState stand,
    Character character, {
    required double vorschauGroesse,
    bool kompakt = false,
  }) {
    final angezogen = stand.outfitDerKategorie(OutfitKategorie.kopf);
    return [
      _AuswahlKachel(
        stand: stand,
        character: character,
        teil: null,
        aktiv: angezogen == null,
        kosmo: _kosmo,
        vorschauGroesse: vorschauGroesse,
        kompakt: kompakt,
      ),
      for (final teil in OutfitTeil.values.where(
        (t) => t.kategorie == OutfitKategorie.kopf,
      ))
        _AuswahlKachel(
          stand: stand,
          character: character,
          teil: teil,
          aktiv: angezogen == teil,
          kosmo: _kosmo,
          vorschauGroesse: vorschauGroesse,
          kompakt: kompakt,
        ),
    ];
  }
}

/// Kopfzeile: Zurück-Kreis (56 dp) zurück in die Spielwelt, daneben der
/// Titel. Wegfindung über Farbe und Bild (Violett ist die Bereichsfarbe
/// Charakter), der Text ist immer zusätzlich da. Das frühere Kleiderbügel-
/// Feld ohne Funktion ist entfernt (AP7, Entwurf `10_ankleide_*`).
class _Kopfzeile extends StatelessWidget {
  const _Kopfzeile({required this.zurueck});

  final VoidCallback zurueck;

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
            key: const Key('ankleide_zurueck_button'),
            symbol: Symbol.haus,
            semantischesLabel: 'Zurück zur Spielwelt',
            onTap: zurueck,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: kompakt
                ? Text(
                    'Deine Garderobe',
                    style: AppText.kopfTitelKompakt,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  )
                : const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Deine Garderobe', style: AppText.titel),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Eine Reihe von Kacheln: [spalten] nebeneinander mit 12 dp Luft, die
/// Kacheln teilen sich die Breite gleich; ein Rest füllt die letzte Reihe
/// auf, damit die Kacheln linksbündig im Raster bleiben.
class _KopfReihe extends StatelessWidget {
  const _KopfReihe({required this.spalten, required this.kacheln});

  final int spalten;
  final List<Widget> kacheln;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < kacheln.length; i += spalten) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              for (var j = i; j < i + spalten; j++) ...[
                if (j > i) const SizedBox(width: AppSpacing.s12),
                if (j < kacheln.length)
                  Expanded(child: kacheln[j])
                else
                  const Spacer(),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// Die große Figur mit sanfter Idle-Bewegung (Entwurf: „Idle-Animation als
/// 2-s-Loop, nur transform“).
///
/// Eine „Runde“ dauert 2 s und läuft bewusst **endlich** – einmal beim
/// Eintritt und einmal nach jeder Outfit-Änderung (kleine Freudenhüpfer): Eine
/// Endlos-Schleife würde `pumpAndSettle` in den Tests nie enden lassen und
/// Golden-Vergleiche unbezahlbar machen; der Entwurf verlangt beides
/// ausdrücklich (Abschnitt 7), deshalb die endliche Variante. Nur transform –
/// kein Relayout, und das [RepaintBoundary] hält die Neuzeichnungen auf der
/// Karte (Entwurf Abschnitt 6, Zielhardware).
class _IdleFigur extends StatefulWidget {
  const _IdleFigur({
    required this.character,
    required this.outfits,
    required this.size,
  });

  final Character character;

  /// Angezogene Outfit-Teile – jede Änderung löst eine neue Runde aus.
  final Set<OutfitTeil> outfits;

  /// Kantenlänge des Figuren-Rahmens; die Figur wächst damit mit ihrer Karte.
  final double size;

  @override
  State<_IdleFigur> createState() => _IdleFigurState();
}

class _IdleFigurState extends State<_IdleFigur>
    with SingleTickerProviderStateMixin {
  static const Duration _dauer = Duration(seconds: 2);

  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: _dauer,
  );

  @override
  void initState() {
    super.initState();
    _idle.forward();
  }

  @override
  void didUpdateWidget(covariant _IdleFigur oldWidget) {
    super.didUpdateWidget(oldWidget);
    final geaendert =
        oldWidget.outfits.length != widget.outfits.length ||
        !oldWidget.outfits.containsAll(widget.outfits);
    if (geaendert) _idle.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _idle,
      builder: (context, figur) {
        // Sanftes Wiegen und Hüpfen, das sich gegen Ende beruhigt.
        final t = _idle.value;
        final hop = math.sin(t * math.pi * 3) * 6 * (1 - t);
        final wiege = math.sin(t * math.pi * 2) * 0.02 * (1 - t);
        return Transform.translate(
          offset: Offset(0, -hop),
          child: Transform.rotate(angle: wiege, child: figur),
        );
      },
      child: RepaintBoundary(
        child: CharacterView(
          key: const Key('ankleide_vorschau'),
          character: widget.character,
          outfits: widget.outfits,
          size: widget.size,
        ),
      ),
    );
  }
}

/// Entry-Animation der Kacheln (≤ 300 ms, nur transform/opacity – Entwurf
/// Abschnitt 5; dadurch deterministische Goldens nach festem Pumpen).
/// [nr] versetzt die Kacheln leicht, der Endwert bleibt stabil, deshalb
/// laufen Rebuilds (z. B. Kosmos Textwechsel) die Animation nicht nochmal.
class _Erscheinen extends StatelessWidget {
  const _Erscheinen({required this.nr, required this.child});

  final int nr;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.entry,
      curve: AppMotion.kurve,
      builder: (context, t, kind) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (10 + 4 * nr) * (1 - t)),
          child: kind,
        ),
      ),
      child: child,
    );
  }
}

/// Eine Auswahl-Kachel der Reihe „Kopf“ (Entwurf `10_ankleide_*`): Kopf-
/// Vorschau des eigenen Charakters mit dem Teil (gesperrt: gedimmt), Name
/// und Status. Die aktive Kachel ist gefüllt („angezogen“ bzw. bei „Ohne“
/// „ausgewählt“), freie nicht angezogene laden zum Anziehen ein, gesperrte
/// zeigen Schloss und Bedingung als Piktogramm (AK29). Die ganze Kachel ist
/// das Touch-Target (deutlich über 48×48 dp) mit Druck-Rückmeldung (Scale
/// 0,96 für 100 ms).
///
/// [teil] ist `null` für die Auswahl „Ohne“ – kein Inventarobjekt, sondern
/// der Zustand „kein Kopf-Teil angezogen“ (AP7).
class _AuswahlKachel extends StatefulWidget {
  const _AuswahlKachel({
    required this.stand,
    required this.character,
    required this.teil,
    required this.aktiv,
    required this.kosmo,
    this.vorschauGroesse = AppGarderobe.kopfVorschau,
    this.kompakt = false,
  });

  final GameState stand;
  final Character character;

  /// Das Teil; `null` = „Ohne“.
  final OutfitTeil? teil;

  /// Ist diese Auswahl gerade aktiv (genau eine Kachel der Reihe ist es)?
  final bool aktiv;
  final ValueChanged<String> kosmo;

  /// Kantenlänge des Kopf-Ausschnitts (dp): das feste Maß der Kachel oder –
  /// im Hochformat – mit der Kachelbreite gewachsen; der Figuren-Maßstab
  /// dazu liegt im gleichen Verhältnis ([AppGarderobe.kopfMassstabFuer]).
  final double vorschauGroesse;

  /// Kompakte Darstellung für die 4er-Reihe im Phone-Querformat (< 480 dp).
  final bool kompakt;

  @override
  State<_AuswahlKachel> createState() => _AuswahlKachelState();
}

class _AuswahlKachelState extends State<_AuswahlKachel> {
  bool _gedrueckt = false;

  OutfitTeil? get teil => widget.teil;
  bool get ohneTeil => teil == null;
  bool get frei => ohneTeil || widget.stand.outfitFreigeschaltet(teil!);
  bool get aktiv => widget.aktiv;
  String get name => teil?.label ?? 'Ohne';
  String get schluessel => teil?.id ?? 'ohne';

  void _angetippt(BuildContext context) {
    final dienste = ServiceScope.maybeOf(context);
    final teil = this.teil;
    if (teil != null && !frei) {
      // Freundlich erklären, wie das Teil freigeschaltet wird (AK29,
      // Anforderung 14) – kein Vorwurf, nichts kostet Geld.
      dienste?.sound.play(SoundEffekt.hinweis);
      widget.kosmo(KosmoTexte.outfitGesperrt);
      return;
    }
    dienste?.sound.play(SoundEffekt.klick);
    if (teil == null) {
      // „Ohne“: alles auf dem Kopf ausziehen.
      widget.stand.outfitKategorieAblegen(OutfitKategorie.kopf);
    } else if (aktiv) {
      // Der zweite Tipp auf das aktive Teil zieht es aus (wie bisher).
      widget.stand.outfitAblegen(teil);
    } else {
      // Ersetzt das bisherige Kopf-Teil (Modell: ein Teil je Kategorie).
      widget.stand.outfitAnlegen(teil);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textFarbe = aktiv ? AppColors.primaerTextDunkel : AppColors.text;
    return Semantics(
      button: true,
      selected: aktiv,
      label: !frei
          ? '$name – noch gesperrt'
          : aktiv
          ? '$name – ${ohneTeil ? 'ausgewählt' : 'angezogen'}'
          : ohneTeil
          ? 'Ohne – nichts auf dem Kopf'
          : '$name anziehen',
      child: Listener(
        onPointerDown: (_) => setState(() => _gedrueckt = true),
        onPointerUp: (_) => setState(() => _gedrueckt = false),
        onPointerCancel: (_) => setState(() => _gedrueckt = false),
        child: AnimatedScale(
          scale: _gedrueckt ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: AppMotion.kurve,
          child: DecoratedBox(
            key: Key('outfit_karte_$schluessel'),
            decoration: BoxDecoration(
              // Aktiv: helle Primärfläche mit Rand als „ausgewählt“-Signal
              // (Entwurf: hervorgehobene Kachel); sonst Glas wie die Karte
              // darüber, mit feinem Rand.
              color: aktiv ? AppColors.primaerHell : AppColors.karte,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.karte),
              ),
              border: Border.all(
                color: aktiv ? AppColors.text : AppColors.glassRand,
                width: aktiv ? AppGarderobe.kachelRand : 1,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.karte),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _angetippt(context),
                child: Padding(
                  padding: EdgeInsets.all(
                    widget.kompakt ? AppSpacing.s8 : AppSpacing.s12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _vorschau(),
                      SizedBox(
                        height: widget.kompakt ? AppSpacing.s4 : AppSpacing.s8,
                      ),
                      // Name in einer Zeile (verkleinert statt umgebrochen).
                      AutoScaleText(
                        name,
                        style: (widget.kompakt
                                ? AppText.hinweisLeiste.copyWith(
                                    fontWeight: FontWeight.w800,
                                  )
                                : AppText.karte)
                            .copyWith(color: textFarbe),
                        mindestGroesse: widget.kompakt
                            ? 12
                            : AppText.kachelNameMin,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      // Status-Zeile: bei einer Zeile Status bleibt unten
                      // Luft – alle Kacheln der Reihe sind gleich hoch.
                      SizedBox(
                        height: widget.kompakt
                            ? 36
                            : AppGarderobe.statusHoehe,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: _status(textFarbe),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Kopf-Vorschau: der eigene Charakter mit dem Teil, ausgeschnitten auf
  /// den Kopf (Hut, Kappe, Brille und Gesicht füllen die Fläche, der Körper
  /// bleibt draußen – Entwurf `10_ankleide_*`) auf getönter Fläche in der
  /// Bereichsfarbe Violett. Auch gesperrte Teile zeigen, was das Kind
  /// bekommt – nur gedimmt. Die Fläche ist
  /// [widget.vorschauGroesse] quadratisch; der Figuren-Maßstab dazu liegt
  /// im festen Verhältnis ([AppGarderobe.kopfMassstabFuer]).
  Widget _vorschau() {
    const radius = BorderRadius.all(Radius.circular(AppRadius.button));
    final groesse = widget.vorschauGroesse;
    final massstab = AppGarderobe.kopfMassstabFuer(groesse);
    return Container(
      // Key für Layout-Tests (Größe des Ausschnitts je Format).
      key: Key('outfit_vorschau_$schluessel'),
      width: groesse,
      height: groesse,
      decoration: BoxDecoration(
        color: AppColors.violett.withValues(alpha: 0.14),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        // Die Ebenen liegen in [massstab] vor: Die Figur steht oben im
        // Bild, der Ausschnitt zeigt genau diesen oberen Teil.
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minWidth: massstab,
          maxWidth: massstab,
          minHeight: massstab,
          maxHeight: massstab,
          child: Opacity(
            opacity: frei ? 1.0 : 0.45,
            child: CharacterView(
              character: widget.character,
              outfits: {?teil},
              size: massstab,
              semanticLabel: 'Vorschau $name',
            ),
          ),
        ),
      ),
    );
  }

  /// Bedingung als Piktogramm-Reihe für gesperrte Teile: Rakete mit
  /// Level-Zahl oder Stern mit Anzahl – ohne Lesen verstehbar (AK29).
  Widget _bedingung(Color textFarbe) {
    final kompakt = widget.kompakt;
    final reihe = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SymbolBild(
          teil!.benoetigtesLevel > 0 ? Symbol.rakete : Symbol.stern,
          key: Key('outfit_gesperrt_$schluessel'),
          groesse: kompakt ? 18 : 26,
        ),
        const SizedBox(width: AppSpacing.s4),
        Text(
          key: Key('outfit_bedingung_$schluessel'),
          teil!.benoetigtesLevel > 0
              ? 'Level ${teil!.benoetigtesLevel}'
              : '${teil!.benoetigteSterne}',
          style: (kompakt
                  ? AppText.hinweis.copyWith(fontWeight: FontWeight.w700)
                  : AppText.fliessFett)
              .copyWith(color: textFarbe),
        ),
        SizedBox(width: kompakt ? AppSpacing.s4 : AppSpacing.s8),
        SymbolBild(Symbol.schloss, groesse: kompakt ? 16 : 22),
      ],
    );
    return kompakt ? FittedBox(fit: BoxFit.scaleDown, child: reihe) : reihe;
  }

  /// Status: gesperrt (Bedingung), aktiv (Häkchen) oder Einladung.
  Widget _status(Color textFarbe) {
    final kompakt = widget.kompakt;
    if (!frei) return _bedingung(textFarbe);
    if (aktiv) {
      final reihe = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SymbolBild(Symbol.haken, groesse: kompakt ? 18 : 26),
          const SizedBox(width: AppSpacing.s4),
          Text(
            key: Key('outfit_angelegt_$schluessel'),
            ohneTeil ? 'ausgewählt' : 'angezogen',
            style: (kompakt
                    ? AppText.hinweis.copyWith(fontWeight: FontWeight.w700)
                    : AppText.fliessFett)
                .copyWith(color: textFarbe),
          ),
        ],
      );
      return kompakt ? FittedBox(fit: BoxFit.scaleDown, child: reihe) : reihe;
    }
    return Text(
      ohneTeil ? 'Kein Zubehör' : 'zum Anziehen antippen',
      textAlign: TextAlign.center,
      style: (kompakt
              ? AppText.hinweis.copyWith(fontSize: 12, height: 1.2)
              : AppText.fliess)
          .copyWith(color: AppColors.textGedaempft),
    );
  }
}
