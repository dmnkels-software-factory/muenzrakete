import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/rakete/raketen_regeln.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/sparschwein_rennen_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt2_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/entscheid_knopf.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/muenz_reihe.dart';
import '../../../widgets/preis_schild.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/raketen_ansicht.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/sparschwein.dart';
import '../../../widgets/spiel_uhr.dart';
import '../../../widgets/symbol_bild.dart';

/// Ort „Sparschwein-Rennen“ auf dem Wunschmond (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP2): Die Kachel öffnet direkt das Spiel
/// ([SparschweinRennenScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt.
class SparschweinRennenOrt extends Place {
  const SparschweinRennenOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_sparschweinRennen`).
  static const String idWert = 'sparschweinRennen';

  @override
  String get id => idWert;

  @override
  String get name => 'Sparschwein-Rennen';

  /// Vollständiger, kurzer Satz – wie bei den Nachbarkacheln („Sparen oder
  /// Eis?“, „Wünsche sortieren“); Review PR #35: kein abgebrochener Halbsatz.
  @override
  String get unterzeile => 'Sparen lässt die Rakete wachsen';

  /// Schwein mit Rakete – ohne Lesen erkennbar, um was es geht.
  @override
  Widget get pictogram => const Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      SymbolBild(Symbol.rakete, groesse: 56),
      SizedBox(width: AppSpacing.s4),
      Sparschwein(size: 110, mitMuenze: false),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const SparschweinRennenScreen();
}

/// Minispiel „Sparschwein-Rennen“ (AP2): Nach „Los!“ steht das Kind an
/// Station 1, wo eine Münze liegt, und entscheidet ohne Lesen – **Sparen**
/// (die Münze wandert ins Sparschwein, die Rakete des Kindes wächst um 15 %
/// je Euro) oder **Ausgeben** (die Münze ist weg – kurz sieht das Kind den
/// Blitz –, die Rakete bleibt, wie sie ist). Mit jeder Entscheidung fliegt
/// die Rakete zur nächsten Station. Das Rennen endet auf drei Wegen:
/// Zielbetrag im Schwein → Belohnung („Die Rakete hebt ab!“), der Ort gilt
/// als geschafft (Sterne, Fortschrittsring, Freischaltung, Raketenteil über
/// den bestehenden Mechanismus); Zeit um oder letzte Station ohne Ziel →
/// Kosmo sagt es ohne Vorwurf und bietet „Nochmal“ an. Beim Ziel hebt die
/// Rakete ab (Entwurf: „Ziel erreicht → Rakete hebt ab“): Sie fliegt in
/// [SparschweinRennenScreen.abhebeDauer] aus ihrem Slot, Kosmo sagt den
/// Erfolg dazu, und erst danach erscheint die Belohnung – das Kind sieht
/// die Folge seines Sparens, bevor die Feier es verdeckt. „Nochmal“ startet
/// eine frische Fahrt bei Station 1 mit der Rakete wieder über dem Schwein –
/// im Spielfeld ebenso wie über den „Nochmal“-Knopf der Belohnung. Die
/// Renndauer läuft als [SpielUhr] in der
/// Kopfzeile (die Logik selbst hat keinen Timer, siehe `RennenZustand`).
///
/// Aufbau im [MinigameRahmen] (wie die Eisdiele): Kopfzeile mit Zurück-Kreis
/// (zur Spielwelt), den Stationen als Fortschritts-Chip und der Uhr; Spielfeld
/// mit dem Ziel (Münz-Reihe und Füllbalken), der Station mit der Münze und
/// dem Sparschwein mit der Rakete darüber und dem Gesparten darüber, über den
/// Knöpfen („Los!“ / „Sparen“ + „Ausgeben“ / „Nochmal“, 64 dp hoch); Kosmo in
/// der reservierten Fläche mit der Bild-Demo (Münze → Schwein, Rakete
/// wächst). Beträge stehen nur als Münz-Reihen da: In den Stufen 1–2 ist
/// jeder ganze Euro ein eigenes 1-€-Stück (Ziel 2 € als zwei Münzen –
/// zählbar, wie das Gesparte im Schwein), ab der dritten Stufe die größte
/// Münze zusätzlich als Ziffer.
class SparschweinRennenScreen extends StatefulWidget {
  const SparschweinRennenScreen({super.key});

  /// Belohnung pro erfolgreicher Fahrt (Balancing wie die Eisdiele und die
  /// kurzen Minispiele der ersten Welt): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Bild-Datei des Blitzes (tools/gen_welt2_bilder.dart): „Ausgeben“.
  static const String blitzBild = 'assets/images/blitz.png';

  /// Wie lange die Rakete je Euro wächst (Entwurf: 350 ms).
  static const Duration wachsDauer = Duration(milliseconds: 350);

  /// Wie lange der Blitz an der Station steht, nachdem das Kind die Münze
  /// ausgegeben hat – endlich, damit der Bildschirm zur Ruhe kommt.
  static const Duration blitzDauer = Duration(milliseconds: 600);

  /// Höhe der Rakete ohne gesparte Euros (dp); sie wächst um 15 % je Euro
  /// ([RennenWerte.wachstumJeEuro]) – mit dem größten Ziel der App (4 €)
  /// auf das 1,6-Fache.
  static const double raketeHoehe = 105;

  /// Höhe des festen Slots über dem Schwein, in dem die Rakete wächst: Das
  /// 1,6-Fache von [raketeHoehe] (168 dp) passt auch im größten Zustand
  /// hinein, ohne die Karte zu verlassen.
  static const double raketeSlotHoehe = 170;

  /// Wie lange die Rakete beim Ziel nach oben hebt, bevor die Belohnung
  /// erscheint (Entwurf: Bewegung 150–400 ms; „Ziel erreicht → Rakete hebt
  /// ab“). Kosmo sagt den Erfolgssatz schon beim Start des Abhebens.
  static const Duration abhebeDauer = Duration(milliseconds: 400);

  /// Wie weit (dp) die Rakete beim Abheben nach oben fliegt: das 1,1-Fache
  /// des Slots – auch die größte Rakete (1,6 × [raketeHoehe]) ist damit
  /// vollständig aus dem Slot heraus, der sie beschneidet.
  static const double abhebeWeg = raketeSlotHoehe * 1.1;

  @override
  State<SparschweinRennenScreen> createState() =>
      _SparschweinRennenScreenState();
}

class _SparschweinRennenScreenState extends State<SparschweinRennenScreen>
    with SingleTickerProviderStateMixin {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final RennenZustand _spiel;

  /// Zahlen ab der dritten Stufe neben den Münz-Reihen (Spezifikation).
  late final bool _mitZiffer;

  /// Stückelung der Stufen 1–2 (Tabelle 1, „gezählt, nicht gerechnet“): Jeder
  /// ganze Euro ist ein eigenes 1-€-Stück – Ziel 2 € als zwei Münzen, das
  /// Gesparte ebenso –, damit das Kind Ziel und Gespartes zählen kann (Review
  /// zu PR #35). Ab Stufe 3 (`_mitZiffer`) die größte Münze mit Ziffer.
  late final bool _einEuroStuecke;

  bool _gestartet = false;

  /// Nummer der laufenden Fahrt: „Los!“ und „Nochmal“ zählen hoch und
  /// starten die Uhr damit neu, falls sie stehen bleibt.
  int _fahrt = 0;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jede
  /// Entscheidung lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.rennenAnleitung;
  int _kosmoEreignis = 0;

  /// Steht der Blitz an der Station (das Kind hat gerade ausgegeben)?
  bool _blitz = false;
  Timer? _blitzTimer;

  /// Wurde der Erfolg schon in den Spielstand geschrieben? (einmal je Fahrt)
  bool _belohnt = false;

  /// Das Abheben der Rakete beim Ziel: 0 → sie steht über dem Schwein,
  /// 1 → sie ist aus ihrem Slot herausgeflogen. Läuft einmal in der
  /// Geschafft-Phase ([SparschweinRennenScreen.abhebeDauer]); „Nochmal“ setzt
  /// ihn zurück. Die Logik kennt ihn nicht – er ist reine Oberfläche.
  late final AnimationController _abheben;

  /// Der Weg des Abhebens mit Anlauf (immer schneller, wie ein Start).
  late final CurvedAnimation _abhebenKurve;

  /// Steht die Belohnung schon da? Sie erscheint erst, wenn die Rakete
  /// abgehoben ist, damit das Kind die Folge seines Sparens sieht.
  bool _belohnungSichtbar = false;

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  @override
  void initState() {
    super.initState();
    _abheben = AnimationController(
      vsync: this,
      duration: SparschweinRennenScreen.abhebeDauer,
    )..addStatusListener(_beimAbheben);
    _abhebenKurve = CurvedAnimation(parent: _abheben, curve: Curves.easeIn);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gestartet) return;
    _gestartet = true;
    final profil =
        ZustandScope.maybeOf(context)?.schwierigkeit ??
        schwierigkeitsProfil(null);
    _mitZiffer = tabellenStufe(profil.stufe) >= 3;
    _einEuroStuecke = tabellenStufe(profil.stufe) < 3;
    _spiel = RennenZustand(werte: RennenRegeln.fuer(profil.stufe))
      ..addListener(_beimSpiel);
  }

  @override
  void dispose() {
    _blitzTimer?.cancel();
    _spiel.removeListener(_beimSpiel);
    _spiel.dispose();
    _abhebenKurve.dispose();
    _abheben.dispose();
    super.dispose();
  }

  /// Reagiert auf den Spielzustand: Kosmos Satz bei einem Misserfolg und beim
  /// Erfolg, der Erfolg im Spielstand, beim Ziel das Abheben der Rakete.
  /// Beim Erreichen des Ziels spricht allein Kosmos Leiste den Erfolgssatz –
  /// Blase und Sprachausgabe sagen denselben Satz, die Belohnung darüber
  /// schweigt (genau ein Satz); beim Fahren sagen die Knöpfe selbst.
  void _beimSpiel() {
    if (!mounted) return;
    switch (_spiel.phase) {
      case RennenPhase.intro:
        _sag(KosmoTexte.rennenAnleitung);
      case RennenPhase.geschafft:
        _sag(KosmoTexte.rennenGeschafft);
        _belohnen();
        _abheben.forward();
      case RennenPhase.nochmal:
        _sag(
          _spiel.ende == RennenEnde.zeitUm
              ? KosmoTexte.rennenZeitUm
              : KosmoTexte.rennenNichtGenug,
        );
      case RennenPhase.fahren:
        break;
    }
  }

  /// Die Rakete ist abgehoben (der Controller ist durchgelaufen): Jetzt
  /// erscheint die Belohnung.
  void _beimAbheben(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() => _belohnungSichtbar = true);
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Das Ziel ist im Schwein: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: SparschweinRennenScreen.belohnungXp,
        centGewinn: SparschweinRennenScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.wunschmond,
        ort: SparschweinRennenOrt.idWert,
      ),
    );
  }

  /// „Los!“: Station 1 mit der ersten Münze, die Uhr beginnt zu laufen.
  /// Kosmo hat das Rennen gerade erklärt und schweigt hier, damit die Uhr
  /// für das Kind mit voller Zeit startet.
  void _los() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != RennenPhase.intro) return;
    setState(() => _fahrt++);
    _spiel.start();
  }

  /// Sparen: Die Münze klingelt ins Schwein, die Rakete wächst; Kosmo sagt
  /// es – es sei denn, diese Entscheidung beendet das Rennen (Ziel oder
  /// letzte Station ohne Ziel → Kosmo bewertet über [_beimSpiel]).
  void _sparen() {
    if (_spiel.sparen() != RennenErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    if (_spiel.phase != RennenPhase.fahren) return;
    _sag(KosmoTexte.rennenGespart);
  }

  /// Ausgeben: Die Münze ist weg – der Blitz steht kurz an der Station –,
  /// die Rakete bleibt; Kosmo sagt es (bei Rennende über [_beimSpiel]).
  void _ausgeben() {
    if (_spiel.ausgeben() != RennenErgebnis.ok) return;
    _sound?.play(SoundEffekt.klick);
    _blitzZeigen();
    if (_spiel.phase != RennenPhase.fahren) return;
    _sag(KosmoTexte.rennenAusgegeben);
  }

  /// Der Blitz ersetzt die Münze für [SparschweinRennenScreen.blitzDauer].
  void _blitzZeigen() {
    _blitzTimer?.cancel();
    setState(() => _blitz = true);
    _blitzTimer = Timer(SparschweinRennenScreen.blitzDauer, () {
      if (mounted) setState(() => _blitz = false);
    });
  }

  /// Die Uhr ist abgelaufen: Das Rennen endet ohne Erfolg, Kosmo bietet
  /// „Nochmal“ an (die Logik entscheidet, ob sie noch läuft).
  void _zeitUm() => _spiel.zeitAbgelaufen();

  /// „Nochmal“ – aus der Nochmal-Phase (Knopf im Spielfeld) und aus der
  /// Belohnung („Nochmal“-Knopf des Overlays): eine frische Fahrt bei
  /// Station 1 mit leerem Schwein, kleiner Rakete und voller Uhr; die
  /// Sitzungs-Merker der Oberfläche stehen wieder am Anfang (die Rakete
  /// steht sofort wieder über dem Schwein), Kosmo erklärt das Rennen erneut.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != RennenPhase.nochmal &&
        _spiel.phase != RennenPhase.geschafft) {
      return;
    }
    _blitzTimer?.cancel();
    _belohnt = false;
    _abheben.reset();
    setState(() {
      _blitz = false;
      _belohnungSichtbar = false;
      _fahrt++;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.rennenAnleitung);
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
        screenKey: const Key('ort_screen_sparschweinRennen'),
        titel: 'Sparschwein-Rennen',
        phase: _phase(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        // Die Belohnung erscheint erst, wenn die Rakete abgehoben ist
        // (`_beimAbheben`) – bis dahin sieht das Kind sie steigen.
        overlay: _belohnungSichtbar && _spiel.phase == RennenPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: SparschweinRennenScreen.belohnungXp,
                centGewinn: SparschweinRennenScreen.belohnungCent,
                titel: 'Rakete hebt ab!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_beimSpiel]) –
                // Blase und Stimme sagen denselben Satz, die Belohnung
                // darüber schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const SymbolBild(
                  Symbol.rakete,
                  key: Key('rennen_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: die Stationen als Symbole – vorbeifliegende mit
  /// Stern, die laufende mit der Tipphand, kommende leer; während der Fahrt
  /// rechts daneben die Uhr mit der Renndauer (ab „Los!“ bis zum Ende).
  Widget _phase() {
    final stationen = Row(
      key: const Key('rennen_stationen'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= _spiel.werte.stationen; i++) ...[
          if (i > 1) const SizedBox(width: AppSpacing.s4),
          SymbolBild(
            _stationsSymbol(i),
            key: Key('rennen_station_$i'),
            groesse: 28,
          ),
        ],
      ],
    );
    if (_spiel.phase != RennenPhase.fahren) return stationen;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        stationen,
        const SizedBox(width: AppSpacing.s8),
        SpielUhr(
          limit: _spiel.werte.zeitLimit,
          zug: _fahrt,
          beiAbgelaufen: _zeitUm,
        ),
      ],
    );
  }

  Symbol _stationsSymbol(int station) => switch (_spiel.phase) {
    RennenPhase.intro => Symbol.sternLeer,
    RennenPhase.fahren when station == _spiel.station => Symbol.tippen,
    _ => station < _spiel.station ? Symbol.stern : Symbol.sternLeer,
  };

  /// Bild-Demo ohne Worte neben Kosmo: Münze → Sparschwein, Rakete wächst.
  Widget _demo() => Row(
    key: const Key('rennen_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      GeldStueckWidget(cent: _spiel.werte.stationCent, groesse: 48),
      const SizedBox(width: AppSpacing.s8),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s8),
      const Sparschwein(size: 72, mitMuenze: false),
      const SizedBox(width: AppSpacing.s16),
      const SymbolBild(Symbol.rakete, groesse: 40),
      const SymbolBild(Symbol.aufwaerts, groesse: 32),
    ],
  );

  Widget _spielfeld() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [_zielKarte(), _strecke(), _entscheidung()],
  );

  /// Das Ziel als Glas-Karte: Stern mit dem Zielbetrag als Münz-Reihe (ab
  /// Stufe 3 mit Ziffer) und der Füllbalken, der zeigt, wie viel davon schon
  /// im Schwein liegt.
  Widget _zielKarte() => DecoratedBox(
    key: const Key('rennen_ziel_karte'),
    decoration: const BoxDecoration(
      color: AppColors.karte,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
      border: Border.fromBorderSide(BorderSide(color: AppColors.glassRand)),
      boxShadow: AppShadows.karte,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      child: Row(
        children: [
          const SymbolBild(Symbol.stern, groesse: 40),
          const SizedBox(width: AppSpacing.s8),
          MuenzReihe(
            key: const Key('rennen_ziel'),
            cent: _spiel.werte.zielCent,
            groesse: 40,
            mitZiffer: _mitZiffer,
            zifferStil: AppText.karte,
            einEuroStuecke: _einEuroStuecke,
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: ClipRRect(
              key: const Key('rennen_fortschritt'),
              borderRadius: BorderRadius.circular(AppRadius.balken),
              child: SizedBox(
                height: AppSpacing.s16,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColors.bahn),
                    FractionallySizedBox(
                      widthFactor: _spiel.fortschritt,
                      child: const ColoredBox(
                        key: Key('rennen_fortschritt_fuellung'),
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// Die Strecke: links die Station mit der Münze (oder dem Blitz, nachdem
  /// das Kind ausgegeben hat), ein Pfeil, rechts das Sparschwein mit der
  /// Rakete des Kindes darüber und dem Gesparten als Münz-Reihe darunter.
  Widget _strecke() => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(child: _station()),
      const SymbolBild(Symbol.pfeilRechts, groesse: 48),
      const SizedBox(width: AppSpacing.s16),
      Expanded(child: _schweinKarte()),
    ],
  );

  /// Die Station: ein fester Platz, auf dem während der Fahrt die Münze
  /// liegt; gibt das Kind sie aus, steht kurz der Blitz da; vor „Los!“ und
  /// nach dem Ende ein gedämpftes Fragezeichen.
  Widget _station() => SizedBox(
    key: const Key('rennen_station_platz'),
    height: 128,
    child: Center(
      child: AnimatedSwitcher(
        duration: AppMotion.normal,
        child: KeyedSubtree(
          key: Key('rennen_station_$_stationInhaltName'),
          child: _stationInhalt(),
        ),
      ),
    ),
  );

  /// Welcher Inhalt steht an der Station (Schlüssel des Wechsels): die
  /// Münze, der Blitz nach dem Ausgeben oder der leere Platz.
  String get _stationInhaltName => switch (_spiel.phase) {
    RennenPhase.fahren when !_blitz => 'muenze',
    _ when _blitz => 'blitz',
    _ => 'leer',
  };

  Widget _stationInhalt() {
    if (_blitz) {
      return Image.asset(
        SparschweinRennenScreen.blitzBild,
        key: const Key('rennen_blitz_bild'),
        width: 96,
        height: 96,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
    }
    if (_spiel.phase == RennenPhase.fahren) {
      return MuenzReihe(
        key: const Key('rennen_muenze'),
        cent: _spiel.werte.stationCent,
        groesse: 96,
        mitZiffer: _mitZiffer,
        zifferStil: AppText.karte,
        einEuroStuecke: _einEuroStuecke,
      );
    }
    return const SymbolBild(
      Symbol.frage,
      key: Key('rennen_station_leer'),
      groesse: 96,
      gedaempft: true,
    );
  }

  /// Das Sparschwein mit der Rakete des Kindes: Sie wächst mit jedem
  /// gesparten Euro ([RennenZustand.raketeMassstab], 350 ms) in einem festen
  /// Slot, sodass sie auch groß in der Karte bleibt; beim Ziel hebt sie aus
  /// dem Slot ab ([SparschweinRennenScreen.abhebeWeg]; der Slot schneidet sie
  /// oben ab – sie fliegt heraus, ohne die Ziel-Karte zu übermalen). Darunter das
  /// Gesparte als Münz-Reihe ([PreisSchild], ab Stufe 3 mit Ziffer). Der
  /// Schlüssel `rennen_rakete` sitzt auf der Rakete selbst (innerhalb der
  /// Skalierungs-Stufe), damit ihre Größe auf dem Bildschirm gemessen wird;
  /// das Abheben verschiebt sie nur, ihre Größe bleibt messbar.
  Widget _schweinKarte() => PreisSchild(
    key: const Key('rennen_gespart'),
    preis: _spiel.gespartCent,
    mitZiffer: _mitZiffer,
    einEuroStuecke: _einEuroStuecke,
    kind: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRect(
          child: SizedBox(
            height: SparschweinRennenScreen.raketeSlotHoehe,
            child: Center(
              child: AnimatedBuilder(
                animation: _abhebenKurve,
                builder: (context, kind) => Transform.translate(
                  offset: Offset(
                    0,
                    -_abhebenKurve.value * SparschweinRennenScreen.abhebeWeg,
                  ),
                  child: kind!,
                ),
                child: AnimatedScale(
                  scale: _spiel.raketeMassstab,
                  duration: SparschweinRennenScreen.wachsDauer,
                  curve: AppMotion.kurve,
                  child: RaketenAnsicht(
                    key: const Key('rennen_rakete'),
                    teile: RaketenRegeln.teile(ZustandScope.maybeOf(context))
                        .toSet(),
                    hoehe: SparschweinRennenScreen.raketeHoehe,
                    schluesselPraefix: 'rennen_rakete',
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Sparschwein(
          key: const Key('rennen_schwein'),
          size: 150,
          mitMuenze: false,
          fuellstand: _spiel.fortschritt,
        ),
      ],
    ),
  );

  /// Die Knöpfe der Phase: „Los!“ im Intro, „Sparen“ / „Ausgeben“ während
  /// der Fahrt, „Nochmal“ nach einem Misserfolg – in der Geschafft-Phase
  /// hat allein die Belohnung Knöpfe.
  ///
  /// Alle sind Kinder der `Row` `rennen_knoepfe`: Ein voll breiter
  /// [PrimaryCtaButton] ist ein `SizedBox(width: double.infinity)` und braucht
  /// deshalb eine Breitengrenze – in der Reihe heißt das [Expanded] (wie in
  /// der Eisdiele). Alle Knöpfe sind [AppTouch.ziehObjekt] hoch. Der Pfeil von
  /// „Los!“ ist der Koralle-Pfeil für den weißen CTA-Knopf
  /// ([Symbol.pfeilRechtsAktion]) – das weiße Play-Symbol wäre auf ihm
  /// unsichtbar (Sichtprüfung zu PR #37).
  List<Widget> _knoepfe() => switch (_spiel.phase) {
    RennenPhase.intro => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('rennen_los'),
          label: 'Los!',
          symbol: Symbol.pfeilRechtsAktion,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _los,
        ),
      ),
    ],
    RennenPhase.fahren => [
      Expanded(
        child: EntscheidKnopf(
          key: const Key('rennen_sparen'),
          label: 'Sparen',
          bild: const Sparschwein(size: 72, mitMuenze: false),
          onTap: _sparen,
        ),
      ),
      const SizedBox(width: AppSpacing.s16),
      Expanded(
        child: EntscheidKnopf(
          key: const Key('rennen_ausgeben'),
          label: 'Ausgeben',
          bild: Image.asset(
            SparschweinRennenScreen.blitzBild,
            height: 48,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          onTap: _ausgeben,
        ),
      ),
    ],
    RennenPhase.geschafft => const [],
    RennenPhase.nochmal => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('rennen_nochmal'),
          label: 'Nochmal',
          symbol: Symbol.nochmal,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _nochmal,
        ),
      ),
    ],
  };

  /// Der Platz der Knöpfe bleibt in jeder Phase gleich hoch – auch in der
  /// Geschafft-Phase, in der es keine gibt: Das Spielfeld springt nicht,
  /// während die Rakete abhebt und die Belohnung noch nicht da ist.
  Widget _entscheidung() {
    final knoepfe = _knoepfe();
    return SizedBox(
      key: const Key('rennen_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: knoepfe),
    );
  }
}
