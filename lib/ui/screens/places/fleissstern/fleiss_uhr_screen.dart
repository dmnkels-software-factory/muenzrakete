import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/fleiss_uhr_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt5_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/muenz_reihe.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/uhr_anzeige.dart';
import 'fleissstern_orte.dart';

/// Minispiel „Fleiß-Uhr“ auf dem Fleißstern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP11 „Mehr Arbeit, mehr Lohn, einfache Uhr“): Kosmo erklärt
/// den Ort („Mehr Arbeit bringt mehr Lohn! Tippe eine Aufgabe an – aber die
/// Uhr läuft weiter!“) und das Kind erledigt nach „Los!“ die Aufgabenkarten
/// der Altersstufe ([UhrWerte.aufgaben]: drei bis fünf) eine nach der
/// anderen: Jeder Tipp startet eine kurze Arbeit ([FleissUhrScreen.
/// aktionsDauer], als Ring um das Bild sichtbar), nach der der Haken auf der
/// Karte steht und der Lohn der Aufgabe als Münze in den Topf wandert.
/// Währenddessen läuft die einfache Uhr ([UhrAnzeige], ein Kreisbogen, der
/// sich mit der vergangenen Zeit füllt; Ticken bei 25 / 50 / 75 %, Glocke am
/// Ende) weiter – jede Arbeit kostet Zeit, und die anderen Karten warten.
///
/// Sind alle Aufgaben erledigt, bevor der Ring geschlossen ist, feiert die
/// Belohnung den Ort (Sterne nach der übrig behaltenen Zeit, Fortschritt,
/// Freischaltung der Zinsinsel und Raketenteil über den bestehenden
/// Mechanismus). Läuft die Uhr vorher voll, bietet Kosmo „Nochmal“ an – die
/// Runde beginnt von vorn (leerer Topf, Uhr auf null, „Los!“). „Nochmal“ in
/// der Feier startet ebenfalls eine neue Runde.
///
/// Alles ohne Lesen: Aufgabe, Haken und Arbeit als Bilder, der Lohn als
/// Münz-Reihe (ab Altersstufe 3 zusätzlich als Ziffer), die Zeit als
/// Kreisbogen, der Fortschritt als Haken-Reihe über den Aufgaben; Kosmo
/// erklärt jeden Schritt per Sprachausgabe ([KosmoTexte.uhr…]). Zeitlimit,
/// Zahl der Aufgaben und Lohn richten sich nach der Altersstufe
/// ([UhrRegeln]: 90 / 80 / 70 s, 3 / 4 / 5 Aufgaben, 3 / 4 / 6 €).
///
/// Aufbau im [MinigameRahmen] (wie „Jobs“): Kopfzeile mit Zurück-Kreis (zur
/// Spielwelt), dem Fortschritt als Haken-Reihe; Spielfeld in fester Größe
/// (688 × 576 dp, auf kleineren Flächen maßstäblich verkleinert) mit dem
/// Topf (Geldsack mit dem Lohn links, die Uhr rechts – Münz-Reihe gegen
/// Kreisbogen), den Aufgabenkarten und der Knopf-Zeile („Los!“ / „Nochmal“,
/// 64 dp hoch); Kosmo in der reservierten Fläche mit der Bild-Demo
/// (Gießkanne → Münze, Uhr).
///
/// Die Logik ([UhrZustand]) hat keinen Timer: Der Screen tickt die Uhr im
/// Sekundentakt ([_FleissUhrScreenState._zeitSchritt]) und meldet das Ende
/// der Arbeit vom Ring-Controller – dadurch bleibt die Logik im Unit-Test
/// vollständig prüfbar, und `pumpAndSettle` kommt in Widget-Tests zur Ruhe
/// (ein Frame je Sekunde, der Ring ist endlich).
///
/// Schlüssel (für Tests): `ort_screen_fleissUhr`, `uhr_los`, `uhr_nochmal`,
/// `uhr_knoepfe`, `uhr_fortschritt`, `uhr_fortschritt_$i` (Haken je Aufgabe),
/// `uhr_lohntopf`, `uhr_lohntopf_bild`, `uhr_lohn` (Münz-Reihe des Topfs),
/// `uhr_anzeige` (die Uhr), `uhr_anzeige_bogen` (Kreisbogen),
/// `uhr_anzeige_ziffer` (Sekunden ab Stufe 3), `uhr_anzeige_bild` (Uhr-Bild),
/// `uhr_aufgaben` (die Karten-Reihe), `uhr_karte_$i` (Karte),
/// `uhr_karte_fläche_$i` (Tippfläche; im Intro, bei erledigten Karten und
/// während einer anderen Arbeit gesperrt), `uhr_karte_bild_$i`,
/// `uhr_karte_lohn_$i` (Münz-Reihe der Aufgabe), `uhr_karte_haken_$i`
/// (Haken nach erledigter Arbeit), `uhr_karte_aktion_$i` (der Ring der
/// laufenden Arbeit), `uhr_abzeichen` (in der Belohnung).
class FleissUhrScreen extends StatefulWidget {
  const FleissUhrScreen({super.key});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie „Jobs“): +30 XP
  /// und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Topf-Karte (dp): Geldsack, Münz-Reihe und die Uhr.
  static const double topfHoehe = 120;

  /// Höhe der Szene (dp): die Aufgabenkarten.
  static const double szeneHoehe = 352;

  /// Höhe der Knopf-Zeile (dp).
  static const double knopfHoehe = AppTouch.ziehObjekt;

  /// Wie lange eine Arbeit dauert (Entwurf: „Kurzaktion 2 s“) – die Zeit,
  /// die jede Aufgabe von der Uhr kostet.
  static const Duration aktionsDauer = Duration(seconds: 2);

  /// Die Aufgaben der Fleiß-Uhr in Reihenfolge der Karten (Bild und Name);
  /// der Ort zeigt die ersten `UhrWerte.aufgaben` davon. Die Bilder sind die
  /// der Jobs (tools/gen_welt5_bilder.dart) und das vorhandene Teddy – alles
  /// ohne Lesen erkennbar.
  static const List<({String name, String bild})> aufgaben = [
    (name: 'Blumen gießen', bild: 'assets/images/giesskanne.png'),
    (name: 'Roboter putzen', bild: 'assets/images/schwamm.png'),
    (name: 'Pakete sortieren', bild: 'assets/images/paket.png'),
    (name: 'Kiste tragen', bild: 'assets/images/kiste.png'),
    (name: 'Spielzeug aufräumen', bild: 'assets/images/teddy.png'),
  ];

  /// Bild-Dateien.
  static const String uhrBild = FleissUhrOrt.uhrBild;
  static const String topfBild = 'assets/images/geldsack.png';

  /// Größe des Aufgaben-Bilds auf der Karte (dp; in einer schmalen Karte
  /// verkleinert).
  static const double bildGroesse = 160;

  /// Größe der Münzen auf den Karten und im Topf (dp).
  static const double kartenMuenzGroesse = 32;
  static const double topfMuenzGroesse = 36;

  /// Durchmesser der Uhr im Topf (dp).
  static const double uhrGroesse = 96;

  /// Durchmesser des Haken-Abzeichens auf einer erledigten Karte (dp).
  static const double hakenGroesse = AppTouch.comfort;

  /// Deckkraft einer erledigten Karte und der Karten, die während einer
  /// Arbeit warten.
  static const double gedaempftOpazitaet = 0.55;

  @override
  State<FleissUhrScreen> createState() => _FleissUhrScreenState();
}

class _FleissUhrScreenState extends State<FleissUhrScreen>
    with SingleTickerProviderStateMixin {
  /// Der Zustand der Runde – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; eine laufende Runde behält sie bis zum Ende.
  late final UhrZustand _spiel;

  /// Zeigt Lohn und Sekunden zusätzlich als Ziffer (ab Altersstufe 3) und
  /// stückelt die Stufen 1–2 in 1-€-Stücke (Tabelle 1: gezählt, nicht
  /// gerechnet).
  late bool _mitZiffer;
  late bool _einEuroStuecke;

  bool _gestartet = false;

  /// Tickt die Uhr im Sekundentakt, solange die Runde läuft.
  Timer? _uhrTimer;

  /// Die laufende Arbeit: der Ring an der Karte füllt sich in
  /// [FleissUhrScreen.aktionsDauer]; am Ende meldet er der Logik den Erfolg.
  late final AnimationController _arbeit = AnimationController(
    vsync: this,
    duration: FleissUhrScreen.aktionsDauer,
  )..addStatusListener(_arbeiteStatus);

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.uhrAnleitung;
  int _kosmoEreignis = 0;

  /// Wurde der Erfolg schon in den Spielstand geschrieben? (einmal)
  bool _belohnt = false;

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  List<int> get _loehne => _spiel.werte.lohnCentJeAufgabe;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gestartet) return;
    _gestartet = true;
    final profil =
        ZustandScope.maybeOf(context)?.schwierigkeit ??
        schwierigkeitsProfil(null);
    final stufe = tabellenStufe(profil.stufe);
    _mitZiffer = stufe >= 3;
    _einEuroStuecke = stufe < 3;
    _spiel = UhrZustand(werte: UhrRegeln.fuer(profil.stufe));
  }

  @override
  void dispose() {
    _uhrTimer?.cancel();
    _arbeit.dispose();
    _spiel.dispose();
    super.dispose();
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Alle Aufgaben vor Ablauf der Uhr erledigt: Belohnung und Ort in den
  /// Spielstand – Sterne, Fortschrittsring, Freischaltung und Raketenteil
  /// folgen aus dem bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: FleissUhrScreen.belohnungXp,
        centGewinn: FleissUhrScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.fleissStern,
        ort: FleissUhrOrt.idWert,
      ),
    );
  }

  /// „Los!“: Die Uhr beginnt, Kosmo ruft zur ersten Aufgabe.
  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
    _uhrStarten();
    _sag(KosmoTexte.uhrLos);
  }

  void _uhrStarten() {
    _uhrTimer?.cancel();
    _uhrTimer = Timer.periodic(const Duration(seconds: 1), (_) => _zeitSchritt());
  }

  void _uhrStoppen() {
    _uhrTimer?.cancel();
    _uhrTimer = null;
  }

  /// Eine Sekunde vergangen: Die Logik zählt und kennt die Viertel-Marken
  /// (Ticken) und das Ende (Glocke, „Nochmal“).
  void _zeitSchritt() {
    if (!mounted) return;
    switch (_spiel.zeitSchritt()) {
      case UhrSchritt.normal:
        break;
      case UhrSchritt.viertel:
        _sound?.play(SoundEffekt.klick);
      case UhrSchritt.abgelaufen:
        _uhrStoppen();
        _arbeit.stop();
        _arbeit.reset();
        _sound?.play(SoundEffekt.hinweis);
        _sag(KosmoTexte.uhrZeitUm);
    }
  }

  /// Das Kind tippt die Karte [index] an: Die Arbeit beginnt (Ring), die
  /// anderen Karten warten.
  void _aufgabeTippen(int index) {
    if (!_spiel.aufgabeStarten(index)) return;
    _sound?.play(SoundEffekt.klick);
    _arbeit.forward(from: 0);
  }

  void _arbeiteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _aufgabeFertig();
  }

  /// Die Arbeit ist fertig: Haken und Münze; war es die letzte Aufgabe,
  /// steht die Uhr still und die Belohnung feiert den Ort, sonst nennt Kosmo
  /// den Lohn im Topf.
  void _aufgabeFertig() {
    if (!_spiel.aufgabeFertig()) return;
    _sound?.play(SoundEffekt.muenze);
    if (_spiel.phase == UhrPhase.geschafft) {
      _uhrStoppen();
      _belohnen();
      _sag(KosmoTexte.uhrFertig);
    } else {
      _sag(KosmoTexte.uhrAufgabeFertig(_spiel.lohnCent));
    }
  }

  /// „Nochmal“ nach der vollen Uhr: eine neue Runde im Intro („Los!“).
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != UhrPhase.nochmal) return;
    _spiel.nochmal();
    _sag(KosmoTexte.uhrNochmal);
  }

  /// „Nochmal“ in der Feier: eine neue Runde im Intro, die Sitzungs-Merker
  /// stehen wieder am Anfang.
  void _neu() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != UhrPhase.geschafft) return;
    setState(() => _belohnt = false);
    _spiel.neu();
    _sag(KosmoTexte.uhrNochmal);
  }

  Future<void> _zurueck(BuildContext context) async {
    _sound?.play(SoundEffekt.klick);
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      await nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_gestartet) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _spiel,
      builder: (context, _) => MinigameRahmen(
        screenKey: const Key('ort_screen_fleissUhr'),
        titel: 'Fleiß-Uhr',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == UhrPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: FleissUhrScreen.belohnungXp,
                centGewinn: FleissUhrScreen.belohnungCent,
                titel: 'Alle Aufgaben geschafft!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_aufgabeFertig]) –
                // Blase und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _neu,
                abzeichen: const _Bild(
                  FleissUhrScreen.uhrBild,
                  key: Key('uhr_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritt-Chip: je Aufgabe ein Zeichen – erledigte mit Haken, die
  /// laufende mit der Tipphand, offene als leerer Stern (ohne Lesen zählbar).
  Widget _fortschritt() => Row(
    key: const Key('uhr_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _loehne.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          _spiel.istErledigt(i)
              ? Symbol.haken
              : _spiel.arbeit == i
              ? Symbol.tippen
              : Symbol.sternLeer,
          key: Key('uhr_fortschritt_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Gießkanne → Münze („Arbeit bringt
  /// Lohn“), daneben die Uhr („die Zeit läuft“).
  Widget _demo() => Row(
    key: const Key('uhr_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(FleissUhrScreen.aufgaben.first.bild, groesse: 48),
      const SymbolBild(Symbol.pfeilRechts, groesse: 24),
      const SizedBox(width: AppSpacing.s4),
      MuenzReihe(
        cent: _loehne.first,
        groesse: 36,
        einEuroStuecke: true,
      ),
      const SizedBox(width: AppSpacing.s16),
      const _Bild(FleissUhrScreen.uhrBild, groesse: 48),
    ],
  );

  /// Das Spielfeld in Entwurfsgröße; ist die Fläche kleiner, verkleinert es
  /// sich maßstäblich (die Tablet-Größen zeigen es 1:1). Das
  /// [RepaintBoundary] hält die Neuzeichnungen auf dem Feld (Entwurf
  /// Abschnitt 6), wie bei den anderen Spielen.
  Widget _spielfeld() => RepaintBoundary(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: FleissUhrScreen.feldBreite,
        height: FleissUhrScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_topf(), _szene(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Der Topf: Geldsack mit dem Lohn als Münz-Reihe (Stufen 1–2 in
  /// zählbaren 1-€-Stücken, ab Stufe 3 mit Ziffer) links, rechts die einfache
  /// Uhr – der Kreisbogen füllt sich mit der vergangenen Zeit; so stehen
  /// Lohn und Zeit nebeneinander, ohne Lesen zu vergleichen.
  Widget _topf() => _karte(
    key: const Key('uhr_lohntopf'),
    hoehe: FleissUhrScreen.topfHoehe,
    kind: Row(
      children: [
        const _Bild(
          FleissUhrScreen.topfBild,
          key: Key('uhr_lohntopf_bild'),
          groesse: 64,
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: MuenzReihe(
              key: const Key('uhr_lohn'),
              cent: _spiel.lohnCent,
              groesse: FleissUhrScreen.topfMuenzGroesse,
              mitZiffer: _mitZiffer,
              einEuroStuecke: _einEuroStuecke,
              zifferStil: AppText.karte,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        UhrAnzeige(
          limit: _spiel.werte.zeitLimit,
          vergangene: _spiel.vergangeneSekunden,
          groesse: FleissUhrScreen.uhrGroesse,
          mitZiffer: _mitZiffer,
          kind: const _Bild(
            FleissUhrScreen.uhrBild,
            key: Key('uhr_anzeige_bild'),
            groesse: 64,
          ),
        ),
      ],
    ),
  );

  /// Die Szene: die Aufgabenkarten in einer Reihe (im Intro nicht wählbar).
  Widget _szene() => SizedBox(
    width: FleissUhrScreen.feldBreite,
    height: FleissUhrScreen.szeneHoehe,
    child: Row(
      key: const Key('uhr_aufgaben'),
      children: [
        for (var i = 0; i < _loehne.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s16),
          Expanded(child: _karteAufgabe(i)),
        ],
      ],
    ),
  );

  /// Eine Aufgabenkarte: Bild, Lohn als Münz-Reihe; im Spiel tippbar, während
  /// der Arbeit mit Ring und hellem Rand, nach der Arbeit mit Haken und
  /// gedämpft. Gesperrte Flächen (Intro, erledigt, andere Arbeit läuft) sind
  /// nicht treffbar.
  Widget _karteAufgabe(int i) {
    final erledigt = _spiel.istErledigt(i);
    final inArbeit = _spiel.arbeit == i;
    final waehlbar = _spiel.uhrLaeuft && !erledigt && _spiel.arbeit == null;
    final aufgabe = FleissUhrScreen.aufgaben[i];
    final kachel = _karte(
      key: Key('uhr_karte_$i'),
      hell: inArbeit,
      kind: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _Bild(
                      aufgabe.bild,
                      key: Key('uhr_karte_bild_$i'),
                      groesse: FleissUhrScreen.bildGroesse,
                    ),
                  ),
                ),
                if (inArbeit)
                  Positioned.fill(child: _arbeitsRing(i)),
                if (erledigt)
                  Center(
                    child: Container(
                      key: Key('uhr_karte_haken_$i'),
                      width: FleissUhrScreen.hakenGroesse,
                      height: FleissUhrScreen.hakenGroesse,
                      decoration: const BoxDecoration(
                        color: AppColors.karte,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: SymbolBild(Symbol.haken, groesse: 40),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          MuenzReihe(
            key: Key('uhr_karte_lohn_$i'),
            cent: _loehne[i],
            groesse: FleissUhrScreen.kartenMuenzGroesse,
            mitZiffer: _mitZiffer,
            einEuroStuecke: _einEuroStuecke,
            zifferStil: AppText.karte,
          ),
        ],
      ),
    );
    final gedampft =
        erledigt || (_spiel.arbeit != null && !inArbeit);
    final optisch = Opacity(
      opacity: gedampft ? FleissUhrScreen.gedaempftOpazitaet : 1,
      child: kachel,
    );
    if (!waehlbar) {
      return KeyedSubtree(
        key: Key('uhr_karte_fläche_$i'),
        child: IgnorePointer(child: optisch),
      );
    }
    return GestureDetector(
      key: Key('uhr_karte_fläche_$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _aufgabeTippen(i),
      child: optisch,
    );
  }

  /// Der Ring der laufenden Arbeit über dem Aufgaben-Bild: Das Bild tritt
  /// hinter einen dunklen Schleier, der Ring füllt sich in
  /// [FleissUhrScreen.aktionsDauer] (endlich), quadratisch, damit er rund
  /// bleibt – so groß wie die Bildfläche der Karte.
  Widget _arbeitsRing(int i) => LayoutBuilder(
    builder: (context, mass) {
      final durchmesser = mass.biggest.shortestSide - AppSpacing.s8;
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            key: Key('uhr_karte_schleier_$i'),
            color: AppColors.hintergrund.withValues(alpha: 0.6),
          ),
          Center(
            child: SizedBox.square(
              dimension: durchmesser,
              child: AnimatedBuilder(
                animation: _arbeit,
                builder: (context, _) => CircularProgressIndicator(
                  key: Key('uhr_karte_aktion_$i'),
                  value: _arbeit.value,
                  strokeWidth: AppSpacing.s8,
                  color: AppColors.primaerHell,
                  backgroundColor: AppColors.bahn,
                  strokeCap: StrokeCap.round,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  /// Die Knopf-Zeile: „Los!“ im Intro; „Nochmal“ nach der vollen Uhr; sonst
  /// leer, die Zeile hält ihre Höhe, damit nichts springt. In der Feier deckt
  /// die Belohnung das Feld. Das Symbol des weißen „Nochmal“-Knopfs steht in
  /// Koralle auf der Pille (der weiße Kreispfeil wäre unsichtbar).
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      UhrPhase.intro => PrimaryCtaButton(
        key: const Key('uhr_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: FleissUhrScreen.knopfHoehe,
        onTap: _los,
      ),
      UhrPhase.nochmal => PrimaryCtaButton(
        key: const Key('uhr_nochmal'),
        label: 'Nochmal',
        symbol: Symbol.nochmal,
        symbolFarbe: AppColors.aktionText,
        vollerBreite: true,
        hoehe: FleissUhrScreen.knopfHoehe,
        onTap: _nochmal,
      ),
      UhrPhase.spielen || UhrPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('uhr_knoepfe'),
      height: FleissUhrScreen.knopfHoehe,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }

  /// Die Fläche einer Karte: Glas-Karte mit [kind] mittig; [hell] → heller
  /// Rand (die Karte mit der laufenden Arbeit).
  Widget _karte({
    Key? key,
    required Widget kind,
    double? hoehe,
    bool hell = false,
  }) => SizedBox(
    key: key,
    height: hoehe,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(
          BorderSide(
            color: hell ? AppColors.primaerHell : AppColors.glassRand,
            width: hell ? 3 : 1,
          ),
        ),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Center(child: kind),
      ),
    ),
  );
}

/// Ein Bild aus `assets/images/` in der Kantenlänge [groesse].
class _Bild extends StatelessWidget {
  const _Bild(this.pfad, {super.key, required this.groesse});

  final String pfad;
  final double groesse;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: groesse,
    child: Image.asset(
      pfad,
      width: groesse,
      height: groesse,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    ),
  );
}
