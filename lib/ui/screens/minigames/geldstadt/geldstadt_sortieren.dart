import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/welt1_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt1_orte.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/game_drop_zone.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/spiel_geruest.dart';
import '../../../widgets/spiel_uhr.dart';
import '../../../widgets/wackler.dart';
import '../../../widgets/symbol_bild.dart';

/// Minispiel „Geldstadt: Münzen und Scheine“ (AK13–AK16, AP5; Gestalt nach
/// UI-Überholung AP2).
///
/// Zwei Phasen, beide per Drag-and-drop:
/// 1. **Zuordnen**: Geldstücke oben, unten Kisten mit Beispiel-Stück und
///    Wertzahl – jedes Stück in die Kiste mit der gleichen Zahl ziehen.
/// 2. **Sortieren**: die Stücke in ein Regal mit aufsteigenden Fächern
///    legen: der kleinste Wert zuerst, dann immer größere.
///
/// Layout nach den harten Regeln des Entwurfs (Abschnitt 4): Spielfeld
/// zentriert und maximal 720 dp breit, Zieh-Objekte ≥ 64 dp, Ziel-Boxen
/// ≥ 96×96 dp mit dickem Farbrand – Zieh-Objekte als Reihe oben, die
/// Ziel-Boxen darunter in einer Reihe (bis [GeldstadtSortieren.kistenJeReihe])
/// bzw. einem gleichmäßigen Raster, in beiden Formaten (Entwurf
/// `05_spiel_zuordnen_quer`; UI-Überholung 2, Teil 2 – AP8: vorher standen im
/// Querformat drei Kisten als 2 + 1 in zwei Spalten seitlich).
///
/// Falsche Versuche bestrafen nie (Anforderung 14): Die Kiste wackelt kurz,
/// Kosmo gibt einen freundlichen Tipp (Text + Sprachausgabe, AK15), das Stück
/// fliegt zurück und kann sofort wieder abgelegt werden. Nach dem Abschluss
/// feiert das Belohnungs-Overlay mit Sternen, XP und Taschengeld (AK16) und
/// bietet „Nochmal“/„Weiter“ (Entwurf: Ergebnis-Screen).
class GeldstadtSortieren extends Minigame {
  const GeldstadtSortieren();

  /// Stabile ID – Teil der Route `/spiel/<id>` und der Test-Keys.
  static const String idWert = 'geldstadt_sortieren';

  /// Ort, für den dieses Minispiel den Fortschritt schreibt (Issue „Sechs
  /// neue Welten …“, AP1): die Geldstadt in der ersten Welt.
  static const String ortIdWert = Welt1Orte.geldstadt;

  /// Bis so viele Ziel-Boxen stehen in einer Reihe (Kriterium 15: eine
  /// Reihe oder ein gleichmäßiges Raster, nie 2 + 1): Fünf Fächer à 128 dp
  /// plus vier Zwischenräume (48 dp) brauchen 688 dp und passen in das
  /// Spielfeld (720 dp) immer; die Kisten der Zuordnungs-Phase werden mit
  /// fünf Stück entsprechend schmaler ([berechneSortierenMasse]). Alle
  /// Aufgaben-Sets haben höchstens fünf Stücke (AP7: 3–6 Runden nach Alter).
  static const int kistenJeReihe = 5;

  /// Belohnung pro Abschluss (Entwurf: Balancing): +40 XP und +0,50 €.
  static const int belohnungXp = 40;
  static const int belohnungCent = 50;

  /// Setzt den Aufgaben-Zähler zurück, sodass der nächste Durchlauf wieder mit
  /// Set 1 beginnt (Test-Hook: Abnahmetests spielen deterministisch).
  @visibleForTesting
  static void rundeZuruecksetzen() => _rundenZaehler = 0;

  @override
  String get id => idWert;

  @override
  String get name => 'Münzen sortieren';

  /// Zuordnen und Sortieren in einem – mittlere Schwierigkeit (2 Sterne).
  @override
  int get schwierigkeit => 2;

  @override
  Widget get pictogram => const _Piktogramm();

  @override
  Widget buildScreen(BuildContext context) => const GeldstadtSortierenScreen();
}

/// Zählt mit, welches Set als nächstes dran ist (pro App-Sitzung).
int _rundenZaehler = 0;

enum _Phase { zuordnen, sortieren, fertig }

class GeldstadtSortierenScreen extends StatefulWidget {
  const GeldstadtSortierenScreen({super.key});

  @override
  State<GeldstadtSortierenScreen> createState() =>
      _GeldstadtSortierenScreenState();
}

class _GeldstadtSortierenScreenState extends State<GeldstadtSortierenScreen> {
  late final List<int> _sortiert;
  late final List<int> _stuecke;
  late final List<int> _sortierStuecke;

  /// Fach-Index → gelegtes Stück (Phase 2).
  final Map<int, int> _fachInhalt = <int, int>{};

  _Phase _phase = _Phase.zuordnen;

  /// Fehlversuche (falsches Ablegen); steuern die Sternevergabe. Zugleich
  /// die fortlaufende Nummer des letzten Fehler-Ereignisses an Kosmo
  /// (`kosmoEreignisNr`, 0 = noch keins): Macht das Kind denselben Fehler
  /// wieder, bleibt der Tipp derselbe, und Kosmo liest ihn trotzdem erneut
  /// vor (AP10, AK21).
  int _fehler = 0;

  /// Welches Ziel zuletzt falsch bedient wurde (fürs Wackeln) und der gerade
  /// gezeigte freundliche Tipp (AK15).
  String? _erschuettertZiel;
  String? _tipp;

  /// Belohnung des Durchlaufs – gesetzt, wenn das Spiel geschafft ist.
  int _sternGewinn = 0;

  /// Zeitdruck nach Alter (Issue „Sechs neue Welten …“, AP7): Das Profil
  /// wird beim Start gelesen (R7) – `null` bei 6–7 Jahren, dann gibt es keine
  /// Uhr. Jedes richtig gelegte Stück zählt als Zug und startet die Uhr neu
  /// ([_zug]); läuft sie ab, ermutigt Kosmo (zählt wie ein Fehlversuch für
  /// die Sterne), und die Uhr beginnt von vorn.
  Duration? _zeitLimit;
  int _zug = 0;

  /// Wurden Aufgaben-Set und Zeitlimit schon aus dem Profil gelesen? (Die
  /// Abhängigkeit vom Spielstand meldet jede Änderung – gelesen wird nur beim
  /// Start; ein laufendes Spiel behält sein Set und sein Limit bis zum Ende.)
  bool _gestartet = false;

  /// Liest das Aufgaben-Set und den Zeitdruck beim Start aus dem
  /// Schwierigkeits-Profil des Kindes (Issue „Sechs neue Welten …“, AP7, R7):
  /// so viele Geldstücke, wie die Altersstufe Runden nennt
  /// ([GeldstadtRegeln.aufgaben]), im Wertbereich der Stufe.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gestartet) return;
    _gestartet = true;
    final profil =
        ZustandScope.maybeOf(context)?.schwierigkeit ?? schwierigkeitsProfil(null);
    _zeitLimit = zeitLimitFuer(profil.zeitdruck);
    final saetze = GeldstadtRegeln.aufgaben(profil);
    final set = saetze[_rundenZaehler % saetze.length];
    _rundenZaehler++;
    _sortiert = [...set]..sort();
    _stuecke = set.reversed.toList(); // nicht in Zielreihenfolge
    _sortierStuecke = [
      for (var i = 1; i <= _sortiert.length; i++)
        _sortiert[i % _sortiert.length],
    ];
  }

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  /// Kosmos aktueller Hinweis: Tipp vor Anleitung (AK15), sonst die
  /// Phasen-Anleitung (AK14).
  String get _anleitung =>
      _tipp ??
      (_phase == _Phase.sortieren
          ? KosmoTexte.geldstadtSortieren
          : KosmoTexte.geldstadtZuordnen);

  /// Fester Aufgabentext in der Kopfzeile (Entwurf `05_spiel_zuordnen_quer` /
  /// `06_spiel_sortieren_quer`, UI-Überholung 2, Teil 3 – AP1): vollständig
  /// ohne Laufzeitkürzung („…“).
  String get _aufgabentext => _phase == _Phase.sortieren
      ? 'Lege die Stücke ins Regal: zuerst der kleinste Wert, dann immer größere.'
      : 'Ziehe jedes Geldstück in die Kiste mit der gleichen Zahl.';

  void _zuordnenRichtig(int cent) {
    _sound?.play(SoundEffekt.muenze);
    setState(() {
      _stuecke.remove(cent);
      _tipp = null;
      _zug++;
      if (_stuecke.isEmpty) _phase = _Phase.sortieren;
    });
  }

  void _falschAblegen({required String ziel, required String tipp}) {
    _sound?.play(SoundEffekt.hinweis);
    setState(() {
      _fehler++;
      _erschuettertZiel = ziel;
      _tipp = tipp;
    });
  }

  /// Die Uhr ist abgelaufen (AP7): Kosmo ermutigt, die Uhr startet neu; der
  /// Fehlversuch zählt wie ein falsch belegtes Fach (AK15, kein Abzug).
  void _zeitAbgelaufen() {
    _sound?.play(SoundEffekt.hinweis);
    setState(() {
      _fehler++;
      _erschuettertZiel = null;
      _tipp = KosmoTexte.zeitUm;
      _zug++;
    });
  }

  void _sortierenRichtig(int index, int cent) {
    _sound?.play(SoundEffekt.muenze);
    setState(() {
      _sortierStuecke.remove(cent);
      _fachInhalt[index] = cent;
      _tipp = null;
      _zug++;
      if (_sortierStuecke.isEmpty) _abschliessen();
    });
  }

  /// Letztes Fach richtig: Belohnung in den Spielstand schreiben (AK16,
  /// Anforderung 10 und 13) und Overlay zeigen. Der Ort gilt damit als
  /// geschafft (Fortschritt je Ort, Issue „Sechs neue Welten …“, AP1).
  void _abschliessen() {
    _phase = _Phase.fertig;
    _sternGewinn = GameState.sterneFuerFehler(_fehler);
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: GeldstadtSortieren.belohnungXp,
        centGewinn: GeldstadtSortieren.belohnungCent,
        sterneGewinn: _sternGewinn,
        welt: Welt1Orte.welt,
        ort: GeldstadtSortieren.ortIdWert,
      ),
    );
  }

  Future<void> _zurueckZumOrt(BuildContext context) async {
    _sound?.play(SoundEffekt.klick);
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  /// „Nochmal“ (Entwurf: Ergebnis-Screen): gleiche Route noch einmal – der
  /// Screen baut sich frisch auf, das nächste Aufgaben-Set wartet schon.
  void _nochmal(BuildContext context) {
    _sound?.play(SoundEffekt.klick);
    Navigator.of(context)
        .pushReplacementNamed(MrRoutes.spiel(GeldstadtSortieren.idWert));
  }

  @override
  Widget build(BuildContext context) {
    return MinigameRahmen(
      screenKey: const Key('spiel_screen_${GeldstadtSortieren.idWert}'),
      titel: 'Münzen sortieren',
      aufgabentext: _aufgabentext,
      phase: _phaseAnzeige(kompakt: false),
      phaseKompakt: _phaseAnzeige(kompakt: true),
      zurueck: () => _zurueckZumOrt(context),
      spielfeld: _spielBereich(),
      kosmoText: _anleitung,
      kosmoEreignisNr: _fehler,
      demo: _demo(),
      // Unter der Feier bleibt das volle Regal sichtbar (letzte Phase).
      overlay: _phase == _Phase.fertig
          ? BelohnungsOverlay(
              sterne: _sternGewinn,
              xpGewinn: GeldstadtSortieren.belohnungXp,
              centGewinn: GeldstadtSortieren.belohnungCent,
              beimNochmal: () => _nochmal(context),
            )
          : null,
    );
  }

  /// Phasen-Chip mit Uhr (AP7): ab 8 Jahren steht rechts vom Chip die
  /// Spiel-Uhr, nach Spielende nicht mehr.
  Widget _phaseAnzeige({required bool kompakt}) => phaseMitUhr(
    phase: _phasenChip(kompakt: kompakt),
    zeitLimit: _zeitLimit,
    zug: _zug,
    beiAbgelaufen: _zeitAbgelaufen,
    kompakt: kompakt,
    fertig: _phase == _Phase.fertig,
  );

  /// Phasen-Chip: Piktogramm + Text, nicht interaktiv – nur Orientierung.
  /// Im kompakten Phone-Querformat 40 dp hoch für die 64-dp-Fußzeile
  /// (Entwurf Abschnitt 4).
  Widget _phasenChip({required bool kompakt}) {
    final sortieren = _phase != _Phase.zuordnen;
    return Container(
      key: Key(sortieren ? 'phase_sortieren' : 'phase_zuordnen'),
      height: kompakt ? 40 : null,
      padding: kompakt
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s4,
            )
          : const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s8,
            ),
      decoration: BoxDecoration(
        color: AppColors.blau.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.chip)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SymbolBild(
            sortieren ? Symbol.sortieren : Symbol.kiste,
            groesse: kompakt ? 22 : 26,
          ),
          SizedBox(width: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          Text(
            sortieren ? 'Sortieren' : 'Zuordnen',
            style: kompakt
                ? AppText.hinweisLeiste.copyWith(fontWeight: FontWeight.w700)
                : AppText.fliessFett,
          ),
        ],
      ),
    );
  }

  Widget _spielBereich() {
    // Unter dem Belohnungs-Overlay bleibt die letzte Szene sichtbar.
    final sortieren = _phase != _Phase.zuordnen;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, mass) {
          final kompakt = SpielGeruest.istKompakt(context);
          final masse = berechneSortierenMasse(
            verfuegbareBreite: mass.maxWidth,
            verfuegbareHoehe: mass.maxHeight,
            anzahlKisten: _sortiert.length,
            kompakt: kompakt,
          );
          return sortieren
              ? _regalBereich(masse, kompakt: kompakt)
              : _zuordnenBereich(masse, kompakt: kompakt);
        },
      ),
    );
  }

  /// Phase 1 (AK13): Zieh-Objekte oben, Kisten in einer Reihe darunter
  /// (beide Formate, Entwurf `05_spiel_zuordnen_quer`).
  Widget _zuordnenBereich(SortierenMasse masse, {required bool kompakt}) {
    final ziele = [
      for (final cent in _sortiert)
        _Kiste(
          cent: cent,
          breite: masse.kisteBreite,
          hoehe: masse.kisteHoehe,
          beispielGroesse: masse.kisteBeispielGroesse,
          innenPadding: masse.kisteInnenPadding,
          wackelNr: _erschuettertZiel == 'kiste$cent' ? _fehler : 0,
          onRichtig: () => _zuordnenRichtig(cent),
          onFalsch: () => _falschAblegen(
            ziel: 'kiste$cent',
            tipp: KosmoTexte.geldstadtTippKiste,
          ),
        ),
    ];
    return _feld(
      stuecke: _stuecke,
      ziele: ziele,
      masse: masse,
      kompakt: kompakt,
    );
  }

  /// Phase 2 (AK13): Regal mit aufsteigenden Fächern – Fach 0 nimmt den
  /// kleinsten Wert, das letzte Fach den größten; alle Fächer in einer Reihe.
  Widget _regalBereich(SortierenMasse masse, {required bool kompakt}) {
    final ziele = [
      for (var i = 0; i < _sortiert.length; i++)
        _Fach(
          index: i,
          erwartet: _sortiert[i],
          inhalt: _fachInhalt[i],
          breite: masse.fachBreite,
          hoehe: masse.fachHoehe(i),
          inhaltGroesse: masse.fachInhaltGroesse,
          innenPadding: masse.kisteInnenPadding,
          kompakt: kompakt,
          wackelNr: _erschuettertZiel == 'fach$i' ? _fehler : 0,
          onRichtig: () => _sortierenRichtig(i, _sortiert[i]),
          onFalsch: (cent) => _falschAblegen(
            ziel: 'fach$i',
            tipp: cent > _sortiert[i]
                ? KosmoTexte.geldstadtTippRechts
                : KosmoTexte.geldstadtTippLinks,
          ),
        ),
    ];
    return _feld(
      stuecke: _sortierStuecke,
      ziele: ziele,
      masse: masse,
      kompakt: kompakt,
    );
  }

  /// Spielfeld beider Phasen in beiden Formaten (Entwurf
  /// `05_spiel_zuordnen_quer`): Zieh-Objekte als Reihe oben, die Ziel-Boxen
  /// darunter in einer Reihe bzw. einem gleichmäßigen Raster
  /// ([GeldstadtSortieren.kistenJeReihe]) – nie als 2 + 1 wie vorher im
  /// Querformat (UI-Überholung 2, Teil 2 – AP8, Kriterium 15).
  Widget _feld({
    required List<int> stuecke,
    required List<Widget> ziele,
    required SortierenMasse masse,
    required bool kompakt,
  }) {
    final reihe = Wrap(
      alignment: WrapAlignment.center,
      spacing: masse.kistenAbstand,
      runSpacing: masse.kistenAbstand,
      children: [
        for (final cent in stuecke)
          ZiehbaresGeldstueck(
            cent: cent,
            groesse: masse.muenzGroesse,
            minGroesse: kompakt ? AppTouch.min : AppTouch.ziehObjekt,
            padding: EdgeInsets.symmetric(
              horizontal: kompakt ? AppSpacing.s4 : 9,
            ),
            aussenKey: Key('muenze-$cent'),
          ),
      ],
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Center(child: reihe),
        SizedBox(height: masse.zeilenAbstand),
        _raster(ziele, abstand: masse.kistenAbstand),
      ],
    );
  }

  /// Ziel-Boxen in einer Reihe (bis vier Kisten, 12 dp zwischen ihnen, in
  /// Leserichtung) – die Reihe ist so breit wie ihre Kisten und steht mittig
  /// im Spielfeld. Mehr als vier Kisten brechen wie vorher über `Wrap` um.
  Widget _raster(List<Widget> kacheln, {required double abstand}) {
    if (kacheln.length > GeldstadtSortieren.kistenJeReihe) {
      return Wrap(
        key: const Key('kisten-raster'),
        alignment: WrapAlignment.center,
        spacing: abstand,
        runSpacing: abstand,
        children: kacheln,
      );
    }
    return Row(
      key: const Key('kisten-raster'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, kachel) in kacheln.indexed) ...[
          if (i > 0) SizedBox(width: abstand),
          kachel,
        ],
      ],
    );
  }

  /// Anleitung als Bild ohne Worte (AK14): Phase 1 zeigt Stück → Kiste mit
  /// gleicher Zahl, Phase 2 klein → groß. Rein lesbar, nicht interaktiv.
  Widget _demo() {
    return Container(
      key: const Key('anleitung_demo'),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
        boxShadow: AppShadows.karte,
      ),
      child: _phase == _Phase.zuordnen
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GeldStueckWidget(cent: 10, groesse: 40),
                const SymbolBild(Symbol.pfeilRechts, groesse: 30),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.blau.withValues(alpha: 0.12),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadius.chip),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text('10', style: AppText.karte),
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const GeldStueckWidget(cent: 5, groesse: 28),
                const SymbolBild(Symbol.pfeilRechts, groesse: 24),
                const GeldStueckWidget(cent: 50, groesse: 40),
                const SymbolBild(Symbol.pfeilRechts, groesse: 24),
                const GeldStueckWidget(cent: 200, groesse: 52),
                const SymbolBild(Symbol.aufwaerts, groesse: 30),
              ],
            ),
    );
  }
}

/// Kiste der Phase 1: zeigt ein Beispiel-Stück und die Wertzahl; nimmt jedes
/// Stück an und bewertet erst beim Loslassen (freundlich, AK15). Ziel-Box
/// nach Entwurf: mindestens 96×96 dp mit dickem Farbrand.
///
/// Alle Kisten sind gleich groß ([breite] × [hoehe], berechnet durch
/// [berechneSortierenMasse]): auf Tablets 144×128 dp, im kompakten
/// Phone-Querformat 104 dp hoch und responsiv bis 144 dp breit.
class _Kiste extends StatelessWidget {
  const _Kiste({
    required this.cent,
    required this.breite,
    required this.hoehe,
    required this.beispielGroesse,
    required this.innenPadding,
    required this.onRichtig,
    required this.onFalsch,
    this.wackelNr = 0,
  });

  final int cent;
  final double breite;
  final double hoehe;
  final double beispielGroesse;
  final double innenPadding;
  final int wackelNr;
  final VoidCallback onRichtig;
  final VoidCallback onFalsch;

  @override
  Widget build(BuildContext context) {
    return Wackler(
      nr: wackelNr,
      child: KeyedSubtree(
        key: Key('kiste-$cent'),
        child: GameDropZone<int>(
          key: Key('kiste_$cent'),
          breite: breite,
          hoehe: hoehe,
          padding: EdgeInsets.all(innenPadding),
          onNehmen: (daten) => daten == cent ? onRichtig() : onFalsch(),
          inhalt: (context, aktiv) => Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GeldStueckWidget(cent: cent, groesse: beispielGroesse),
              const SizedBox(height: AppSpacing.s4),
              Text(
                '${Geld.wertzahl(cent)} ${Geld.einheit(cent)}',
                style: AppText.karte,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Regal-Fach der Phase 2: aufsteigende Höhe (alle ≥ 96 dp), Fach [index]
/// erwartet den [index]-kleinsten Wert. Korrekt gelegte Stücke bleiben
/// sichtbar liegen – die Fläche tintet sich grün (Erfolg ohne Worte). Die
/// Fächer stehen wie die Kisten in einer Reihe mit 12 dp dazwischen.
class _Fach extends StatelessWidget {
  const _Fach({
    required this.index,
    required this.erwartet,
    required this.inhalt,
    required this.breite,
    required this.hoehe,
    required this.inhaltGroesse,
    required this.innenPadding,
    required this.kompakt,
    required this.onRichtig,
    required this.onFalsch,
    this.wackelNr = 0,
  });

  final int index;
  final int erwartet;
  final int? inhalt;
  final double breite;
  final double hoehe;
  final double inhaltGroesse;
  final double innenPadding;
  final bool kompakt;
  final int wackelNr;
  final VoidCallback onRichtig;
  final void Function(int cent) onFalsch;

  @override
  Widget build(BuildContext context) {
    return Wackler(
      nr: wackelNr,
      child: GameDropZone<int>(
        key: Key('fach_$index'),
        hoehe: hoehe,
        breite: breite,
        padding: EdgeInsets.all(innenPadding),
        flaeche: inhalt != null
            ? AppColors.primaer.withValues(alpha: 0.14)
            : null,
        onNehmen: (daten) {
          if (daten == erwartet) {
            onRichtig();
          } else {
            onFalsch(daten);
          }
        },
        inhalt: (context, aktiv) => Center(
          child: inhalt != null
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: GeldStueckWidget(
                    cent: inhalt!,
                    groesse: inhaltGroesse,
                  ),
                )
              : SymbolBild(
                  Symbol.frage,
                  groesse: kompakt ? 32 : 40,
                  gedaempft: true,
                ),
        ),
      ),
    );
  }
}

/// Piktogramm des Minigame-Einstiegs: drei Münzen, aufsteigend – auch ohne
/// Lesen verständlich (Anforderung 6). Liegt auf der getönten Vorschau-
/// Fläche der Auswahl-Karte (Bereichsfarbe Blau).
class _Piktogramm extends StatelessWidget {
  const _Piktogramm();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        GeldStueckWidget(cent: 10, groesse: 42),
        SizedBox(width: 4),
        GeldStueckWidget(cent: 50, groesse: 52),
        SizedBox(width: 4),
        GeldStueckWidget(cent: 100, groesse: 64),
      ],
    );
  }
}
