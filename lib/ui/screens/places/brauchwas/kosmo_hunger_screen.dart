import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/kosmo_hunger_logik.dart';
import '../../../../core/spiele/welt3_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';

/// Ort „Kosmo hat Hunger“ auf Brauchwas (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP6): Die Kachel öffnet direkt das Spiel
/// ([KosmoHungerScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt. Die
/// Liste der drei Brauchwas-Orte liegt in `brauchwas_orte.dart`; seit diesem
/// Paket sind alle drei Orte des Brauchwas spielbar.
class KosmoHungerOrt extends Place {
  const KosmoHungerOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_kosmoHunger`).
  static const String idWert = 'kosmoHunger';

  /// Kosmo mit knurrendem Bauch (tools/gen_welt3_bilder.dart, AP6).
  static const String kosmoHungerBild = 'assets/images/kosmo_hunger.png';

  /// Kosmo satt und froh (Herz).
  static const String kosmoSattBild = 'assets/images/kosmo_satt.png';

  /// Kosmo mit Zahnweh (traurig, Zahnweh-Symbol).
  static const String kosmoZahnwehBild = 'assets/images/kosmo_zahnweh.png';

  /// Der Teller, auf dem die Snacks stehen.
  static const String tellerBild = 'assets/images/teller.png';

  /// Das Zahnweh-Symbol (Zahn mit rotem Blitz).
  static const String zahnwehSymbol = 'assets/images/zahnweh.png';

  /// Das Herz (vorhandene Datei) – die Folge eines gesunden Tellers.
  static const String herzSymbol = 'assets/images/herz.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Kosmo hat Hunger';

  @override
  String get unterzeile => 'Brot oder Bonbon?';

  /// Kosmo mit knurrendem Bauch und einem Brot – ohne Lesen erkennbar, um
  /// was es geht („Füttere Kosmo: Was ist gut für ihn?“).
  @override
  Widget get pictogram => const Row(
    key: Key('kosmoHunger_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(
        kosmoHungerBild,
        key: Key('kosmoHunger_piktogramm_kosmo'),
        groesse: 96,
      ),
      SizedBox(width: AppSpacing.s8),
      _Bild(
        'assets/images/brot.png',
        key: Key('kosmoHunger_piktogramm_brot'),
        groesse: 64,
      ),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const KosmoHungerScreen();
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

/// Minispiel „Kosmo hat Hunger“ (AP6): Kosmo erklärt das Spiel („Kosmo hat
/// Hunger! Was ist gut für ihn?“) und steht mit knurrendem Bauch da. Auf dem
/// Tisch stehen zwei (ab Stufe 3: drei) Teller – gesunde Sachen (Brot, Apfel)
/// und eine Süßigkeit (Bonbon, Schokolade) als Bilder. Das Kind tippt einen
/// Teller an: Kosmo isst. Ein gesunder Teller macht Kosmo satt und froh –
/// er lacht, ein Herz erscheint, Kosmo lobt. Eine Süßigkeit schmeckt ihm
/// erst (er lacht, Kosmo: „Mmh, süß!“), dann bekommt er Zahnweh – trauriges
/// Gesicht, Zahnweh-Symbol, Kosmo erklärt ohne Vorwurf; die Runde zählt als
/// Fehlversuch. „Weiter“ bringt die nächste Runde (Kosmo hat wieder Hunger,
/// frische Teller); nach der letzten Runde feiert die Belohnung (Sterne über
/// die Fehlversuche, Fortschritt und Raketenteil über den bestehenden
/// Mechanismus). „Nochmal“ legt ein neues Spiel auf.
///
/// Alles ohne Lesen: Kosmos Stimmung als Gesicht, die Folge als Herz- oder
/// Zahnweh-Symbol, die Snacks als Bilder auf Tellern, der Fortschritt als
/// Stimmungs-Reihe (je Runde ein Fach: Fragezeichen offen, Herz froh, Zahn
/// Zahnweh) im Kopf und neben Kosmo; Kosmo erklärt jeden Schritt per
/// Sprachausgabe ([KosmoTexte.kosmoHunger…]). Runden und Teller richten sich
/// nach der Altersstufe ([KosmoHungerWerte]: 3 / 4 / 4 Runden, 2 / 2 / 3
/// Teller, davon 1 / 1 / 2 gesund).
///
/// Aufbau im [MinigameRahmen] (wie die Spiele des Wunschmonds und die
/// anderen Brauchwas-Spiele): Kopfzeile mit Zurück-Kreis (zur Spielwelt) und
/// der Fortschritt als Stimmungs-Reihe; Spielfeld in fester Größe
/// (688 × 576 dp, auf kleineren Flächen maßstäblich verkleinert) mit Kosmo
/// und der Stimmungs-Reihe, den Tellern und der Knopf-Zeile („Los!“ /
/// „Weiter!“, 64 dp hoch); Kosmo in der reservierten Fläche mit der Bild-Demo
/// (Brot → Kosmo froh → Herz).
class KosmoHungerScreen extends StatefulWidget {
  const KosmoHungerScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie die anderen Spiele
  /// des Brauchwas): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Zeile mit Kosmo und der Stimmungs-Reihe (dp).
  static const double kopfZeileHoehe = 200;

  /// Höhe der Teller-Zeile (dp).
  static const double tellerZeileHoehe = 232;

  /// Größe des Kosmo-Bilds (dp).
  static const double kosmoGroesse = 168;

  /// Größe des Folge-Symbols (Herz, Zahnweh) neben Kosmo (dp).
  static const double folgeGroesse = 96;

  /// Größe der Fächer der Stimmungs-Reihe (dp) – mindestens ein Touch-Ziel
  /// ≥ 48 dp, auch wenn sie nur Anzeige sind.
  static const double fachGroesse = 56;

  /// Größe des Teller-Bilds (dp; die Ellipse liegt im unteren Teil).
  static const double tellerGroesse = 200;

  /// Größe des Snack-Bilds auf dem Teller (dp).
  static const double snackGroesse = 128;

  /// Wo der Snack auf dem Teller liegt (dp vom unteren Rand des Teller-Bilds).
  static const double snackAbstandUnten = 56;

  /// Dauer der Folge einer Süßigkeit: Kosmo lacht, dann kommt die Zahnweh
  /// (endlich; die Uhr des Screens, keine Spiel-Uhr).
  static const Duration suessFolgeDauer = Duration(milliseconds: 1100);

  /// Zufall für Teller-Auswahl und Reihenfolge; `null` → der Zufall der App.
  /// Tests geben einen Seed.
  final Random? random;

  @override
  State<KosmoHungerScreen> createState() => _KosmoHungerScreenState();
}

class _KosmoHungerScreenState extends State<KosmoHungerScreen>
    with SingleTickerProviderStateMixin {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final KosmoHungerZustand _spiel;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.kosmoHungerAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Moments, in dem eine Folge erschien – das Symbol
  /// neben Kosmo springt auf (endliche Pop-Animation, je Folge neu).
  int _folgeNr = 0;

  /// Wurde der Erfolg schon in den Spielstand geschrieben? (einmal)
  bool _belohnt = false;

  /// Die Folge einer Süßigkeit (Kosmo lacht → Zahnweh): ein endlicher
  /// Timer als Animation, bei der ersten Süßigkeit angelegt und dann immer
  /// wieder verwendet (ein Ticker je Screen); nach
  /// [KosmoHungerScreen.suessFolgeDauer] steht der zweite Teil. Beim
  /// Verlassen des Screens freigegeben.
  AnimationController? _suessFolge;

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gestartet) return;
    _gestartet = true;
    final profil =
        ZustandScope.maybeOf(context)?.schwierigkeit ??
        schwierigkeitsProfil(null);
    _spiel = KosmoHungerZustand(
      werte: KosmoHungerRegeln.fuer(profil.stufe),
      random: widget.random,
    );
  }

  @override
  void dispose() {
    _suessFolge?.dispose();
    _spiel.dispose();
    super.dispose();
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Kosmo ist satt: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: KosmoHungerScreen.belohnungXp,
        centGewinn: KosmoHungerScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.brauchwas,
        ort: KosmoHungerOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind tippt einen Teller an: Ein gesunder macht Kosmo froh (Herz,
  /// Lob); eine Süßigkeit lässt ihn erst lachen, dann kommt die Zahnweh –
  /// der zweite Teil nach der Folge-Animation.
  void _waehlen(Snack snack) {
    switch (_spiel.waehlen(snack)) {
      case KosmoHungerErgebnis.geschlossen:
        return;
      case KosmoHungerErgebnis.gesund:
        _sound?.play(SoundEffekt.muenze);
        setState(() => _folgeNr++);
        _sag(KosmoTexte.kosmoHungerGesund(snack.name));
      case KosmoHungerErgebnis.suess:
        _sound?.play(SoundEffekt.klick);
        _sag(KosmoTexte.kosmoHungerSuess);
        _starteSuessFolge();
    }
  }

  /// Die Folge einer Süßigkeit: Kosmo lacht (Teil 1), nach der Dauer kommt
  /// die Zahnweh (Teil 2) mit Hinweis-Ton, dem Zahnweh-Symbol und Kosmos
  /// Satz. Der Controller ist endlich und wird je Folge neu gestartet.
  void _starteSuessFolge() {
    final controller =
        _suessFolge ??= AnimationController(
            vsync: this,
            duration: KosmoHungerScreen.suessFolgeDauer,
          )..addStatusListener(_suessFolgeZuEnde);
    controller
      ..reset()
      ..forward();
  }

  /// Das Ende der Folge-Animation: der zweite Teil (Zahnweh).
  void _suessFolgeZuEnde(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!mounted) return;
    _spiel.folgeTeil2();
    _sound?.play(SoundEffekt.hinweis);
    setState(() => _folgeNr++);
    _sag(KosmoTexte.kosmoHungerZahnweh);
  }

  /// „Weiter“ nach einer Folge: nächste Runde (Kosmo hat wieder Hunger) oder
  /// nach der letzten Runde die Feier – Kosmo jubelt, mit mehr Zahnweh- als
  /// frohen Runden bleibt er beim freundlichen Hinweis.
  void _weiter() {
    switch (_spiel.weiter()) {
      case KosmoHungerWeiterErgebnis.geschlossen:
        return;
      case KosmoHungerWeiterErgebnis.naechsteRunde:
        _sound?.play(SoundEffekt.klick);
        _sag(KosmoTexte.kosmoHungerNaechsteRunde);
      case KosmoHungerWeiterErgebnis.geschafft:
        _sound?.play(SoundEffekt.erfolg);
        _belohnen();
        _sag(
          _spiel.endStimmung == KosmoStimmung.zahnweh
              ? KosmoTexte.kosmoHungerFertigZahnweh
              : KosmoTexte.kosmoHungerFertig,
        );
    }
  }

  /// „Nochmal“ – aus der Belohnung: ein neues Spiel mit frischen Tellern,
  /// gleich im Spiel; die Sitzungs-Merker der Oberfläche stehen wieder am
  /// Anfang, Kosmo sagt die Regel.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != KosmoHungerPhase.geschafft) return;
    _suessFolge?.reset();
    setState(() {
      _belohnt = false;
      _folgeNr = 0;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.kosmoHungerAnleitung);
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
        screenKey: const Key('ort_screen_kosmoHunger'),
        titel: 'Kosmo hat Hunger',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == KosmoHungerPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: KosmoHungerScreen.belohnungXp,
                centGewinn: KosmoHungerScreen.belohnungCent,
                titel: 'Kosmo ist satt!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_weiter]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: _Bild(
                  _spiel.endStimmung == KosmoStimmung.zahnweh
                      ? KosmoHungerOrt.kosmoZahnwehBild
                      : KosmoHungerOrt.kosmoSattBild,
                  key: const Key('kosmoHunger_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Das Bild von Kosmo in seiner [KosmoStimmung].
  String get _kosmoAsset => switch (_spiel.stimmung) {
    KosmoStimmung.hunger => KosmoHungerOrt.kosmoHungerBild,
    KosmoStimmung.froh => KosmoHungerOrt.kosmoSattBild,
    KosmoStimmung.zahnweh => KosmoHungerOrt.kosmoZahnwehBild,
  };

  /// Das Symbol einer Stimmung in der Stimmungs-Reihe: Herz (froh) oder
  /// Zahn (Zahnweh).
  static String reihenSymbol(KosmoStimmung stimmung) =>
      stimmung == KosmoStimmung.zahnweh
      ? KosmoHungerOrt.zahnwehSymbol
      : KosmoHungerOrt.herzSymbol;

  /// Fortschritts-Chip: die Stimmungs-Reihe klein – je Runde ein Fach, offene
  /// als gedämpftes Fragezeichen (ohne Lesen zählbar, wie viele Runden noch
  /// kommen).
  Widget _fortschritt() => Row(
    key: const Key('kosmoHunger_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.runden; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        _fachInhalt(i, groesse: 28),
      ],
    ],
  );

  /// Der Inhalt des Fachs [i]: Fragezeichen (offen), Herz oder Zahn.
  Widget _fachInhalt(int i, {required double groesse}) {
    final stimmung = i < _spiel.stimmungen.length ? _spiel.stimmungen[i] : null;
    if (stimmung == null) {
      return SymbolBild(
        Symbol.frage,
        key: Key('kosmoHunger_fortschritt_$i'),
        groesse: groesse,
        gedaempft: true,
      );
    }
    return _Bild(
      reihenSymbol(stimmung),
      key: Key('kosmoHunger_fortschritt_$i'),
      groesse: groesse,
    );
  }

  /// Bild-Demo ohne Worte neben Kosmo: Brot → Kosmo froh → Herz.
  Widget _demo() => const Row(
    key: Key('kosmoHunger_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild('assets/images/brot.png', groesse: 44),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      _Bild(KosmoHungerOrt.kosmoSattBild, groesse: 56),
      SizedBox(width: AppSpacing.s4),
      _Bild(KosmoHungerOrt.herzSymbol, groesse: 36),
    ],
  );

  /// Das Spielfeld in Entwurfsgröße; ist die Fläche kleiner, verkleinert es
  /// sich maßstäblich (die Tablet-Größen zeigen es 1:1). Das
  /// [RepaintBoundary] hält die Neuzeichnungen auf dem Feld (Entwurf
  /// Abschnitt 6: Kosmos Dauerschweben in der Fußzeile zeichnet das Feld
  /// nicht mit neu) – wie beim Einkaufswagen.
  Widget _spielfeld() => RepaintBoundary(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: KosmoHungerScreen.feldBreite,
        height: KosmoHungerScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_kopfZeile(), _tellerZeile(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Kosmo mit dem Folge-Symbol (links) und die Stimmungs-Reihe (rechts).
  Widget _kopfZeile() => SizedBox(
    width: KosmoHungerScreen.feldBreite,
    height: KosmoHungerScreen.kopfZeileHoehe,
    child: Row(
      key: const Key('kosmoHunger_kopfzeile'),
      children: [
        Expanded(flex: 3, child: _kosmoKarte()),
        const SizedBox(width: AppSpacing.s12),
        Expanded(flex: 2, child: _reihenKarte()),
      ],
    ),
  );

  /// Kosmo in seiner Stimmung (Blende 250 ms zwischen den Gesichtern) und
  /// rechts daneben die Folge der Wahl: das Herz (gesund) oder das
  /// Zahnweh-Symbol (Teil 2 der Süßigkeit) – springt auf.
  Widget _kosmoKarte() => _karte(
    key: const Key('kosmoHunger_kosmo_karte'),
    kind: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(
          key: const Key('kosmoHunger_kosmo'),
          dimension: KosmoHungerScreen.kosmoGroesse,
          child: AnimatedSwitcher(
            duration: AppMotion.normal,
            child: _Bild(
              _kosmoAsset,
              key: Key('kosmoHunger_kosmo_bild_${_spiel.stimmung.name}'),
              groesse: KosmoHungerScreen.kosmoGroesse,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        _folge(),
      ],
    ),
  );

  /// Die Folge der Wahl neben Kosmo: nichts, solange nicht gewählt ist (oder
  /// Kosmo über die Süßigkeit lacht); das Herz oder der Zahn springen auf
  /// (endliche Pop-Animation, je Folge neu).
  Widget _folge() {
    final gewaehlt = _spiel.gewaehlt;
    final symbol = gewaehlt == null
        ? null
        : gewaehlt.gesund
        ? KosmoHungerOrt.herzSymbol
        : (_spiel.folgeSchritt >= 2 ? KosmoHungerOrt.zahnwehSymbol : null);
    return SizedBox.square(
      key: const Key('kosmoHunger_folge'),
      dimension: KosmoHungerScreen.folgeGroesse,
      child: symbol == null
          ? null
          : TweenAnimationBuilder<double>(
              key: ValueKey<int>(_folgeNr),
              tween: Tween(begin: 0.3, end: 1.0),
              duration: AppMotion.entry,
              curve: AppMotion.kurve,
              builder: (context, t, kind) =>
                  Transform.scale(scale: t, child: kind),
              child: _Bild(
                symbol,
                key: Key(
                  symbol == KosmoHungerOrt.herzSymbol
                      ? 'kosmoHunger_folge_herz'
                      : 'kosmoHunger_folge_zahnweh',
                ),
                groesse: KosmoHungerScreen.folgeGroesse,
              ),
            ),
    );
  }

  /// Die Stimmungs-Reihe: je Runde ein Fach – offen (Fragezeichen), froh
  /// (Herz) oder Zahnweh (Zahn).
  Widget _reihenKarte() => _karte(
    key: const Key('kosmoHunger_reihe'),
    kind: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (var i = 0; i < _spiel.runden; i++)
          SizedBox.square(
            key: Key('kosmoHunger_reihe_$i'),
            dimension: KosmoHungerScreen.fachGroesse,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.karte,
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.glassRand),
                ),
              ),
              child: Center(
                child: _fachInhalt(
                  i,
                  groesse:
                      i < _spiel.stimmungen.length &&
                          _spiel.stimmungen[i] != null
                      ? 44
                      : 40,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  /// Die Teller der Runde nebeneinander.
  Widget _tellerZeile() => SizedBox(
    width: KosmoHungerScreen.feldBreite,
    height: KosmoHungerScreen.tellerZeileHoehe,
    child: Row(
      key: const Key('kosmoHunger_teller'),
      children: [
        for (final (i, snack) in _spiel.teller.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s12),
          Expanded(child: _teller(snack)),
        ],
      ],
    ),
  );

  /// Ein Teller mit seinem Snack: im Intro schon da, aber noch nicht wählbar;
  /// im Spiel die Tippfläche; nach der Wahl der gegessene Teller (leer,
  /// der Snack verblasst) oder – nicht gewählt – gedämpft.
  Widget _teller(Snack snack) {
    final gewaehlt = _spiel.gewaehlt;
    final gegessen = gewaehlt?.id == snack.id;
    final kind = _karte(
      hoehe: KosmoHungerScreen.tellerZeileHoehe,
      kind: Opacity(
        opacity: gewaehlt != null && !gegessen
            ? SymbolBild.platzhalterOpazitaet
            : 1,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            const _Bild(
              KosmoHungerOrt.tellerBild,
              key: Key('kosmoHunger_teller_teller'),
              groesse: KosmoHungerScreen.tellerGroesse,
            ),
            Positioned(
              bottom: KosmoHungerScreen.snackAbstandUnten,
              child: AnimatedSwitcher(
                duration: AppMotion.normal,
                child: gegessen
                    ? const SizedBox.square(
                        key: Key('kosmoHunger_leer'),
                        dimension: KosmoHungerScreen.snackGroesse,
                      )
                    : _Bild(
                        snack.asset,
                        key: Key('kosmoHunger_bild_${snack.id}'),
                        groesse: KosmoHungerScreen.snackGroesse,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
    if (_spiel.phase != KosmoHungerPhase.spielen || gewaehlt != null) {
      // Intro oder Folge: Der Teller steht da, lässt sich aber nicht wählen.
      return KeyedSubtree(
        key: Key('kosmoHunger_teller_${snack.id}'),
        child: kind,
      );
    }
    return Semantics(
      button: true,
      label: '${snack.name} für Kosmo',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('kosmoHunger_teller_${snack.id}'),
          onTap: () => _waehlen(snack),
          child: kind,
        ),
      ),
    );
  }

  /// Die Fläche einer Kachel: Glas-Karte in [hoehe] mit [kind] mittig.
  Widget _karte({Key? key, required Widget kind, double? hoehe}) => SizedBox(
    key: key,
    height: hoehe ?? KosmoHungerScreen.kopfZeileHoehe,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.glassRand)),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s8),
        child: Center(child: kind),
      ),
    ),
  );

  /// Die Knopf-Zeile: „Los!“ im Intro; im Spiel „Weiter!“ („Fertig!“ in der
  /// letzten Runde), sobald die Folge steht – während Kosmo über eine
  /// Süßigkeit lacht, gibt es noch kein Weiter; beim Wählen steht nichts da,
  /// die Zeile hält ihre Höhe, damit nichts springt. In der Feier deckt die
  /// Belohnung das Feld.
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      KosmoHungerPhase.intro => PrimaryCtaButton(
        key: const Key('kosmoHunger_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: AppTouch.ziehObjekt,
        onTap: _los,
      ),
      KosmoHungerPhase.spielen =>
        _spiel.gewaehlt != null && !_spiel.folgeLaueft
            ? PrimaryCtaButton(
                key: const Key('kosmoHunger_weiter'),
                label: _spiel.letzteRunde ? 'Fertig!' : 'Weiter!',
                symbol: _spiel.letzteRunde
                    ? Symbol.haken
                    : Symbol.pfeilRechtsAktion,
                vollerBreite: true,
                hoehe: AppTouch.ziehObjekt,
                onTap: _weiter,
              )
            : null,
      KosmoHungerPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('kosmoHunger_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }
}
