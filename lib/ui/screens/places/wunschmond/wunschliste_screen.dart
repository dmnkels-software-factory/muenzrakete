import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt2_schwierigkeit.dart';
import '../../../../core/spiele/wunschliste_logik.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/muenz_reihe.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';

/// Ort „Wunschliste“ auf dem Wunschmond (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP3): Die Kachel öffnet direkt das Spiel
/// ([WunschlisteScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt.
class WunschlisteOrt extends Place {
  const WunschlisteOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_wunschliste`).
  static const String idWert = 'wunschliste';

  @override
  String get id => idWert;

  @override
  String get name => 'Wunschliste';

  @override
  String get unterzeile => 'Wünsche sortieren';

  /// Geschenk mit Sortier-Pfeil – ohne Lesen erkennbar, um was es geht (wie
  /// seit AP1, damals noch als geschlossene Kachel).
  @override
  Widget get pictogram => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SymbolBild(Symbol.geschenk, groesse: 64),
      SizedBox(width: AppSpacing.s8),
      SymbolBild(Symbol.sortieren, groesse: 56),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const WunschlisteScreen();
}

/// Minispiel „Wunschliste“ (AP3, Akzeptanzkriterium 1): Auf dem Tisch liegen
/// die Wünsche des Kindes als Karten – Bild plus Preis als Münz-Reihe – in
/// ungeordneter Reihenfolge. Nach „Los!“ zieht das Kind sie in die Rangleiste
/// (große Fächer von „erst der billigste“ nach „teuer“) oder tippt sie an:
/// Der billigste der übrigen rastet ein, ein anderer springt zurück
/// (Wackler, Kosmo erklärt ohne Vorwurf). Stehen alle in der Reihe, tippt das
/// Kind einen Wunsch als Sparziel an – das Herz markiert ihn –, und darunter
/// erscheinen die Tage bis zum Ziel: je Tag eine Sonne (ab Stufe 3 zusätzlich
/// die Ziffer „N Tage“), eine nach der anderen. Danach feiert die Belohnung
/// den Ort; er gilt als geschafft (Sterne, Fortschrittsring, Freischaltung,
/// Raketenteil über den bestehenden Mechanismus). „Nochmal“ legt eine neue
/// Liste mit neu gemischten Preisen auf (auch in der Belohnung).
///
/// Alles ohne Lesen: Preise als Münzen (Stufen 1–2 zählbare 1-€-Stücke, ab
/// Stufe 3 die größte Münze mit Ziffer), Reihenfolge als Pfeil von einer
/// Münze zu vielen, das Sparziel als Herz, die Tage als Sonnen; Kosmo erklärt
/// jeden Schritt per Sprachausgabe ([KosmoTexte.wunschliste…]).
///
/// Aufbau im [MinigameRahmen] (wie Eisdiele und Rennen): Kopfzeile mit
/// Zurück-Kreis (zur Spielwelt) und den zwei Schritten als Fortschritts-Chip
/// (Sortieren, Sparziel); Spielfeld in fester Größe (688 × 576 dp, auf
/// kleineren Flächen maßstäblich verkleinert) mit Tisch, Rangleiste,
/// Tages-Zeile und der Knopf-Zeile („Los!“, 64 dp hoch); Kosmo in der
/// reservierten Fläche mit der Bild-Demo (1 € → 2 € → 5 €: erst billig, dann
/// teuer).
class WunschlisteScreen extends StatefulWidget {
  const WunschlisteScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie Eisdiele und
  /// Rennen): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Bild-Dateien (tools/gen_welt2_bilder.dart): die Sonne je Tag und das
  /// Herz des Sparziels.
  static const String sonneBild = 'assets/images/sonne.png';
  static const String herzBild = 'assets/images/herz.png';

  /// Entwurfsgröße des Spielfelds (dp): Breite der Karten-Reihen und Höhe
  /// aus Tisch, Rangleiste, Tages-Zeile und Knopf-Zeile (516 dp Inhalt,
  /// der Rest verteilt sich zwischen den vier Zeilen) – passt auf dem
  /// Fire HD 10 (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe jeder Karte und jedes Fachs der Rangleiste (dp): Ab Stufe 3 trägt
  /// die Karte unter dem Bild (64 dp) und der Münz-Reihe (24 dp) die Preis-
  /// Ziffer in 40 sp ([AppText.zahl], Entwurf: „Zahlen ab Stufe 3 40–56 sp“,
  /// 52 dp Zeile) – 64 + 8 + 24 + 4 + 52 = 152 dp Inhalt plus 2 × 8 dp Rand.
  static const double karteHoehe = 176;

  /// Abstand zwischen Karten und Fächern (dp).
  static const double kartenAbstand = AppSpacing.s12;

  /// Höhe der Tages-Zeile (dp) – eine Sonne ist 40 dp hoch.
  static const double tageHoehe = 64;

  /// Wie lange die Sonnen am Anfang brauchen, bevor die erste leuchtet, und
  /// wie viel Zeit zwischen zwei Sonnen liegt (Entwurf: „Sterne erscheinen
  /// nacheinander (je 150 ms Versatz)“).
  static const Duration tageAnlauf = Duration(milliseconds: 300);
  static const Duration tagAbstand = Duration(milliseconds: 150);

  /// Zufall für Preise, Bilder und Tisch-Reihenfolge; `null` → der Zufall
  /// der App. Tests geben einen Seed.
  final Random? random;

  @override
  State<WunschlisteScreen> createState() => _WunschlisteScreenState();
}

class _WunschlisteScreenState extends State<WunschlisteScreen>
    with SingleTickerProviderStateMixin {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final WunschlisteZustand _spiel;

  /// Zahlen ab der dritten Stufe neben den Münz-Reihen (Spezifikation).
  late final bool _mitZiffer;

  /// Stückelung der Stufen 1–2 (Tabelle 1, „gezählt, nicht gerechnet“): Jeder
  /// ganze Euro ist ein eigenes 1-€-Stück; ab Stufe 3 ([_mitZiffer]) die
  /// größte Münze mit Ziffer.
  late final bool _einEuroStuecke;

  /// Größe eines Stücks auf den Karten (dp): Stufe 1 groß und eine Zeile,
  /// Stufe 2 kleiner und in Reihen zu fünf (10 € als zehn 1-€-Stücke), ab
  /// Stufe 3 die größte Münze mit Ziffer darunter.
  late final double _muenzGroesse;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Legungs-Versuch lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.wunschlisteAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs und der abgelehnte Wunsch: Seine Karte
  /// auf dem Tisch wackelt ([Wackler]); ein eingerasteter Wunsch oder
  /// „Nochmal“ bringt beides zurück.
  int _wackelNr = 0;
  Wunsch? _wackelWunsch;

  /// Wurde der Erfolg schon in den Spielstand geschrieben? (einmal)
  bool _belohnt = false;

  /// Das Aufleuchten der Sonnen (0 → 1): Sonne für Sonne erscheint die
  /// Tages-Zeile; erst danach erscheint die Belohnung – das Kind sieht die
  /// Tage bis zu seinem Wunsch, bevor die Feier es verdeckt (wie das Abheben
  /// der Rakete im Rennen).
  late final AnimationController _tage;

  /// Steht die Belohnung schon da?
  bool _belohnungSichtbar = false;

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  @override
  void initState() {
    super.initState();
    _tage = AnimationController(
      vsync: this,
      duration: WunschlisteScreen.tageAnlauf,
    )..addStatusListener(_beimTage);
  }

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
    _muenzGroesse = switch (stufe) {
      1 => 36,
      _ => 24,
    };
    _spiel = WunschlisteZustand(
      werte: WunschlisteRegeln.fuer(profil.stufe),
      random: widget.random,
    );
  }

  @override
  void dispose() {
    _spiel.dispose();
    _tage.dispose();
    super.dispose();
  }

  /// Die Sonnen sind aufgeleuchtet (der Controller ist durchgelaufen): Jetzt
  /// erscheint die Belohnung.
  void _beimTage(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() => _belohnungSichtbar = true);
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Das Sparziel steht: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: WunschlisteScreen.belohnungXp,
        centGewinn: WunschlisteScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.wunschmond,
        ort: WunschlisteOrt.idWert,
      ),
    );
  }

  /// „Los!“: Die Wünsche dürfen gelegt werden. Kosmo hat gerade erklärt
  /// und schweigt hier.
  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind legt [wunsch] an die Reihe (Ziehen auf ein Fach oder Tipp auf
  /// die Karte): Der billigste der übrigen rastet ein – Kosmo lobt, beim
  /// letzten würdigt er die ganze Reihe –; ein anderer springt zurück, seine
  /// Karte wackelt, Kosmo erklärt ohne Vorwurf.
  void _legen(Wunsch wunsch) {
    switch (_spiel.legen(wunsch)) {
      case WunschErgebnis.ok:
        _sound?.play(SoundEffekt.muenze);
        _sag(
          _spiel.phase == WunschlistePhase.waehlen
              ? KosmoTexte.wunschlisteSortiert
              : KosmoTexte.wunschlisteRichtig,
        );
      case WunschErgebnis.falsch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _wackelWunsch = wunsch;
        });
        _sag(KosmoTexte.wunschlisteFalsch);
      case WunschErgebnis.geschlossen:
        break;
    }
  }

  /// Das Kind tippt [wunsch] als Sparziel an: Das Herz markiert ihn, die
  /// Sonnen leuchten einen nach dem anderen auf, Kosmo nennt die Tage – und
  /// der Erfolg steht sofort im Spielstand.
  void _waehlen(Wunsch wunsch) {
    if (_spiel.waehlen(wunsch) != WahlErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    _belohnen();
    _sag(KosmoTexte.wunschlisteGespart(_spiel.tageBisZiel));
    _tage.duration =
        WunschlisteScreen.tageAnlauf +
        WunschlisteScreen.tagAbstand * _spiel.tageBisZiel;
    _tage.forward(from: 0);
  }

  /// „Nochmal“ – aus der Belohnung: eine frische Liste (neu gemischte Preise,
  /// Bilder und Tisch-Reihenfolge) im Intro; die Sitzungs-Merker der
  /// Oberfläche (Wackler, Belohnung geschrieben, Sonnen) stehen wieder am
  /// Anfang, Kosmo erklärt erneut.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != WunschlistePhase.geschafft) return;
    _tage.reset();
    setState(() {
      _belohnt = false;
      _belohnungSichtbar = false;
      _wackelNr = 0;
      _wackelWunsch = null;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.wunschlisteAnleitung);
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
        screenKey: const Key('ort_screen_wunschliste'),
        titel: 'Wunschliste',
        phase: _schritte(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        // Die Belohnung erscheint erst, wenn die Sonnen aufgeleuchtet sind
        // (`_beimTage`) – bis dahin sieht das Kind die Tage bis zum Wunsch.
        overlay: _belohnungSichtbar && _spiel.phase == WunschlistePhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: WunschlisteScreen.belohnungXp,
                centGewinn: WunschlisteScreen.belohnungCent,
                titel: 'Sparziel ausgesucht!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_waehlen]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const SymbolBild(
                  Symbol.geschenk,
                  key: Key('wunschliste_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: die zwei Schritte als Symbole – Sortieren (Pfeil)
  /// und Sparziel (Herz) –, der laufende mit der Tipphand, der geschaffte mit
  /// Häkchen, der kommende gedämpft.
  Widget _schritte() => Row(
    key: const Key('wunschliste_schritte'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _schritt(
        1,
        const SymbolBild(Symbol.sortieren, groesse: 28),
        dran: _spiel.phase == WunschlistePhase.sortieren,
        fertig:
            _spiel.phase == WunschlistePhase.waehlen ||
            _spiel.phase == WunschlistePhase.geschafft,
      ),
      const SizedBox(width: AppSpacing.s8),
      _schritt(
        2,
        Image.asset(
          WunschlisteScreen.herzBild,
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
        dran: _spiel.phase == WunschlistePhase.waehlen,
        fertig: _spiel.phase == WunschlistePhase.geschafft,
      ),
    ],
  );

  Widget _schritt(int nr, Widget kind, {required bool dran, required bool fertig}) {
    return Opacity(
      key: Key('wunschliste_schritt_$nr'),
      opacity: dran || fertig ? 1 : 0.35,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          kind,
          if (dran) ...[
            const SizedBox(width: AppSpacing.s4),
            const SymbolBild(Symbol.tippen, groesse: 20),
          ],
          if (fertig) ...[
            const SizedBox(width: AppSpacing.s4),
            const SymbolBild(Symbol.haken, groesse: 20),
          ],
        ],
      ),
    );
  }

  /// Bild-Demo ohne Worte neben Kosmo: 1 € → 2 € → 5 € – erst der billigste,
  /// dann immer teurer.
  Widget _demo() => const Row(
    key: Key('wunschliste_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      SymbolBild(Symbol.sortieren, groesse: 40),
      SizedBox(width: AppSpacing.s12),
      GeldStueckWidget(cent: 100, groesse: 36),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      GeldStueckWidget(cent: 200, groesse: 36),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      GeldStueckWidget(cent: 500, groesse: 36),
    ],
  );

  /// Breite einer Karte (und eines Fachs): die Feldbreite abzüglich der
  /// Abstände, gerecht verteilt.
  double get _karteBreite =>
      (WunschlisteScreen.feldBreite -
          (_spiel.werte.anzahl - 1) * WunschlisteScreen.kartenAbstand) /
      _spiel.werte.anzahl;

  /// Das Spielfeld in Entwurfsgröße; ist die Fläche kleiner, verkleinert es
  /// sich maßstäblich (die Tablet-Größen zeigen es 1:1).
  Widget _spielfeld() => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: WunschlisteScreen.feldBreite,
      height: WunschlisteScreen.feldHoehe,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [_tisch(), _rangleiste(), _tageZeile(), _knoepfe()],
      ),
    ),
  );

  /// Der Tisch: Die Wünsche in Liege-Reihenfolge; gelegte lassen ihren Platz
  /// als gedämpftes Fragezeichen frei, damit die übrigen nicht wandern.
  Widget _tisch() => SizedBox(
    width: WunschlisteScreen.feldBreite,
    child: Row(
      key: const Key('wunschliste_tisch'),
      children: [
        for (final (i, wunsch) in _spiel.tisch.indexed) ...[
          if (i > 0) const SizedBox(width: WunschlisteScreen.kartenAbstand),
          _tischPlatz(wunsch),
        ],
      ],
    ),
  );

  Widget _tischPlatz(Wunsch wunsch) {
    if (_spiel.gelegt(wunsch)) {
      return _platz(
        key: Key('wunschliste_platz_${wunsch.bild}'),
        inhalt: const SymbolBild(Symbol.frage, groesse: 48, gedaempft: true),
      );
    }
    if (_spiel.phase != WunschlistePhase.sortieren) {
      // Intro: Die Karten liegen schon da, lassen sich aber noch nicht legen.
      return _karte(wunsch, key: Key('wunschliste_karte_${wunsch.bild}'));
    }
    return Wackler(
      nr: _wackelWunsch == wunsch ? _wackelNr : 0,
      child: _ZiehKarte(
        key: Key('wunschliste_karte_${wunsch.bild}'),
        daten: wunsch,
        label: 'Wunsch ${wunsch.bild}, ${wunsch.cent ~/ 100} Euro',
        kind: _karte(wunsch),
        zug: Transform.scale(scale: 1.06, child: _karte(wunsch)),
        // Tipp auf die Karte = an die nächste Stelle legen (wer nicht ziehen
        // will, tippt); falsch springt sie genauso zurück.
        beimAntippen: () => _legen(wunsch),
      ),
    );
  }

  /// Eine Wunsch-Karte: Bild oben, Preis als Münz-Reihe darunter (Stufen 1–2
  /// zählbare 1-€-Stücke, ab Stufe 3 die größte Münze mit Ziffer). Den
  /// Schlüssel `wunschliste_karte_<bild>` trägt im Intro die Karte selbst, beim
  /// Sortieren das Zieh-Objekt darum ([_ZiehKarte]); innerhalb des Zieh-
  /// Objekts bleibt die Karte ohne Schlüssel.
  Widget _karte(Wunsch wunsch, {Key? key}) => _platz(
    key: key,
    inhalt: _kartenInhalt(wunsch),
  );

  /// Der Inhalt einer Karte (Bild und Preis) – auf dem Tisch in der eigenen
  /// Glas-Karte ([_karte]), im Fach der Rangleiste im Fach selbst. Stufen
  /// 1–2: der Preis als zählbare 1-€-Stücke, höchstens fünf je Zeile; ab
  /// Stufe 3: die größte Münze zuerst in einer Zeile und die Ziffer darunter
  /// – in 40 sp ([AppText.zahl]), damit ältere Kinder den Preis auf einen
  /// Blick lesen (Entwurf: „Zahlen ab Stufe 3 40–56 sp“; Sichtprüfung zu
  /// PR #37: 20 sp waren zu klein).
  Widget _kartenInhalt(Wunsch wunsch) => Column(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Image.asset(
        wunsch.asset,
        key: Key('wunschliste_bild_${wunsch.bild}'),
        height: 64,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
      const SizedBox(height: AppSpacing.s8),
      MuenzReihe(
        cent: wunsch.cent,
        groesse: _muenzGroesse,
        einEuroStuecke: _einEuroStuecke,
        maxProZeile: _mitZiffer ? null : 5,
      ),
      if (_mitZiffer) ...[
        const SizedBox(height: AppSpacing.s4),
        Text(
          key: const Key('muenz_reihe_ziffer'),
          MuenzReihe.kurz(wunsch.cent),
          style: AppText.zahl,
        ),
      ],
    ],
  );

  /// Die Fläche einer Karte / eines Fachs: Glas-Karte in Kartenbreite und
  /// -höhe mit [inhalt] mittig.
  Widget _platz({Key? key, required Widget inhalt}) => SizedBox(
    key: key,
    width: _karteBreite,
    height: WunschlisteScreen.karteHoehe,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.glassRand)),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s8),
        child: Center(child: inhalt),
      ),
    ),
  );

  /// Die Rangleiste: über den Fächern die Lesart ohne Worte – eine Münze,
  /// Pfeil, drei Münzen („erst der billigste, dann teuer“) –, darunter die
  /// [anzahl] Fächer. Jedes Fach nimmt jede Karte entgegen; eingelegt wird
  /// immer an die nächste freie Stelle, und nur der billigste der übrigen
  /// rastet ein.
  Widget _rangleiste() => SizedBox(
    width: WunschlisteScreen.feldBreite,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _lesart(),
        const SizedBox(height: AppSpacing.s8),
        Row(
          key: const Key('wunschliste_reihe'),
          children: [
            for (var i = 0; i < _spiel.werte.anzahl; i++) ...[
              if (i > 0) const SizedBox(width: WunschlisteScreen.kartenAbstand),
              _fach(i),
            ],
          ],
        ),
      ],
    ),
  );

  Widget _lesart() => const Row(
    key: Key('wunschliste_lesart'),
    mainAxisSize: MainAxisSize.min,
    children: [
      SymbolBild(Symbol.sortieren, groesse: 28),
      SizedBox(width: AppSpacing.s12),
      GeldStueckWidget(cent: 100, groesse: 28),
      SizedBox(width: AppSpacing.s8),
      SymbolBild(Symbol.pfeilRechts, groesse: 24),
      SizedBox(width: AppSpacing.s8),
      GeldStueckWidget(cent: 100, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      GeldStueckWidget(cent: 100, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      GeldStueckWidget(cent: 100, groesse: 28),
    ],
  );

  /// Fach [i] der Rangleiste: Drop-Ziel (nimmt jede Karte, weiter an
  /// [_legen]); zeigt den gelegten Wunsch (in der Wahl-Phase antippbar: das
  /// Sparziel, mit Herz markiert), im nächsten freien die Tipphand, sonst
  /// ein gedämpftes Fragezeichen.
  Widget _fach(int i) {
    final gelegt = i < _spiel.reihe.length ? _spiel.reihe[i] : null;
    final dran =
        gelegt == null &&
        i == _spiel.reihe.length &&
        _spiel.phase == WunschlistePhase.sortieren;
    final waehlbar = _spiel.phase == WunschlistePhase.waehlen;
    final Widget inhalt;
    if (gelegt == null) {
      inhalt = Center(
        child: dran
            ? const SymbolBild(Symbol.tippen, key: Key('wunschliste_fach_dran'), groesse: 48)
            : const SymbolBild(Symbol.frage, groesse: 48, gedaempft: true),
      );
    } else {
      // Die Karte füllt das Fach (gleiche Maße wie auf dem Tisch, derselbe
      // Schlüssel `wunschliste_karte_<bild>` wie dort); in der Wahl-Phase ist
      // das ganze Fach die Tippfläche, das Herz sitzt oben rechts im Fach.
      inhalt = Stack(
        fit: StackFit.expand,
        children: [
          KeyedSubtree(
            key: Key('wunschliste_karte_${gelegt.bild}'),
            child: Center(child: _kartenInhalt(gelegt)),
          ),
          // Die Tippfläche liegt über der Karte (das Bild der Karte würde
          // sonst den Tipp verschlucken) und füllt das ganze Fach.
          if (waehlbar)
            Positioned.fill(
              child: GestureDetector(
                key: Key('wunschliste_ziel_${gelegt.bild}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _waehlen(gelegt),
              ),
            ),
          if (_spiel.sparziel == gelegt)
            Positioned(
              top: AppSpacing.s4,
              right: AppSpacing.s4,
              child: Image.asset(
                WunschlisteScreen.herzBild,
                key: const Key('wunschliste_herz'),
                width: 44,
                height: 44,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ),
        ],
      );
    }
    return _Fach(
      key: Key('wunschliste_fach_$i'),
      breite: _karteBreite,
      hoehe: WunschlisteScreen.karteHoehe,
      // In der Wahl-Phase leuchtet der Rand: Jetzt wird getippt, nicht gezogen.
      rand: waehlbar ? AppColors.primaerHell : AppColors.glassRand,
      onNehmen: _legen,
      inhalt: inhalt,
    );
  }

  /// Die Tages-Zeile: vor der Wahl ein gedämpftes Fragezeichen; mit dem
  /// Sparziel leuchtet Sonne um Sonne auf – je Tag eine –, am Ende steht ab
  /// Stufe 3 die Ziffer „N Tage“ daneben – in 40 sp ([AppText.zahl], Entwurf:
  /// „Zahlen ab Stufe 3 40–56 sp“); die 52-dp-Zeile passt in die 64-dp-Zeile.
  Widget _tageZeile() {
    if (_spiel.phase != WunschlistePhase.geschafft) {
      return const SizedBox(
        key: Key('wunschliste_tage'),
        height: WunschlisteScreen.tageHoehe,
        child: Center(child: SymbolBild(Symbol.frage, groesse: 40, gedaempft: true)),
      );
    }
    final tage = _spiel.tageBisZiel;
    return SizedBox(
      key: const Key('wunschliste_tage'),
      height: WunschlisteScreen.tageHoehe,
      child: AnimatedBuilder(
        animation: _tage,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < tage; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s8),
              Opacity(
                // Sonne i leuchtet, sobald die Animation ihre Schwelle
                // erreicht hat; davor steht sie gedämpft.
                opacity: _tage.value >= (i + 1) / (tage + 2) ? 1 : 0.3,
                child: Image.asset(
                  WunschlisteScreen.sonneBild,
                  key: Key('wunschliste_tag_$i'),
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ],
            if (_mitZiffer) ...[
              const SizedBox(width: AppSpacing.s12),
              Opacity(
                opacity: _tage.isCompleted ? 1 : 0,
                child: Text(
                  key: const Key('wunschliste_tage_ziffer'),
                  '$tage ${tage == 1 ? 'Tag' : 'Tage'}',
                  style: AppText.zahl,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Die Knopf-Zeile: „Los!“ im Intro; ihr Platz bleibt in jeder Phase gleich
  /// hoch, damit das Spielfeld nicht springt. Der Knopf ist weiß – sein Pfeil
  /// ist der Koralle-Pfeil für den weißen CTA-Knopf ([Symbol.pfeilRechtsAktion],
  /// wie „Juhu!“ in der Bank): Das weiße Play-Symbol wäre auf ihm unsichtbar
  /// (Sichtprüfung zu PR #37 – Symbole brauchen Kontrast ≥ 3:1).
  Widget _knoepfe() => SizedBox(
    key: const Key('wunschliste_knoepfe'),
    width: WunschlisteScreen.feldBreite,
    height: AppTouch.ziehObjekt,
    child: _spiel.phase == WunschlistePhase.intro
        ? PrimaryCtaButton(
            key: const Key('wunschliste_los'),
            label: 'Los!',
            symbol: Symbol.pfeilRechtsAktion,
            vollerBreite: true,
            hoehe: AppTouch.ziehObjekt,
            onTap: _los,
          )
        : null,
  );
}

/// Ein Fach der Rangleiste: `DragTarget` für Wunsch-Karten mit dem Aussehen
/// der Glas-Karte und einem dicken Rand (gedämpft, in der Wahl-Phase hell;
/// schwebt eine Karte darüber, gold). Die Breite und Höhe entsprechen einer
/// Karte, damit der Wunsch ohne Größenwechsel einrastet.
class _Fach extends StatelessWidget {
  const _Fach({
    super.key,
    required this.breite,
    required this.hoehe,
    required this.rand,
    required this.onNehmen,
    required this.inhalt,
  });

  final double breite;
  final double hoehe;
  final Color rand;
  final void Function(Wunsch wunsch) onNehmen;
  final Widget inhalt;

  @override
  Widget build(BuildContext context) {
    return DragTarget<Wunsch>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => onNehmen(details.data),
      builder: (context, kandidat, abgelehnt) {
        final aktiv = kandidat.isNotEmpty;
        // Der Rand ist ein Vordergrund (`foregroundDecoration`): Er liegt im
        // Innenabstand und kostet keinen Platz – die Karte im Fach hat
        // dieselbe Innenfläche wie auf dem Tisch.
        final runde = const BorderRadius.all(Radius.circular(AppRadius.karte));
        return AnimatedContainer(
          duration: AppMotion.schnell,
          curve: AppMotion.kurve,
          width: breite,
          height: hoehe,
          decoration: BoxDecoration(
            color: AppColors.karte,
            borderRadius: runde,
            boxShadow: AppShadows.karte,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: runde,
            border: Border.all(
              color: aktiv ? AppColors.gold : rand,
              width: aktiv ? 8 : 5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s8),
            child: inhalt,
          ),
        );
      },
    );
  }
}

/// Zieh-Objekt einer Wunsch-Karte (AP3): Ummantelt Flutters `Draggable<Wunsch>`
/// wie der Baustein `GameDragItem` – Anker folgt dem Finger, nur ein Finger
/// zugleich, an der Stelle der Karte bleibt eine halbtransparente Spur –, aber
/// **ohne** dessen Tipp-Hinweis „Halte die Münze fest und zieh sie“: Eine
/// Wunsch-Karte ist keine Münze, und ein Tipp legt sie hier bewusst an die
/// nächste Stelle ([beimAntippen]) – wer nicht ziehen will, tippt. Deshalb
/// baut die Wunschliste das Zieh-Stück selbst statt über den Münze-Baustein
/// (`muenze_antippen_hinweis_test`, AK3: Jeder `GameDragItem` ist ein Spiel
/// mit ziehbaren Münzen und reicht den Münze-Hinweis weiter – hier wäre er
/// ein falscher Rat).
class _ZiehKarte extends StatelessWidget {
  const _ZiehKarte({
    super.key,
    required this.daten,
    required this.kind,
    required this.zug,
    required this.beimAntippen,
    this.label,
  });

  /// Was beim Loslassen übergeben wird (der Wunsch der Karte).
  final Wunsch daten;

  /// Die ruhende Karte.
  final Widget kind;

  /// Vergrößerte Darstellung während des Zugs (Rückmeldung unter dem Finger).
  final Widget zug;

  /// Aktion beim Antippen der ruhenden Karte (ohne Ziehen): legt sie an die
  /// nächste Stelle.
  final VoidCallback beimAntippen;

  /// Label für Screenreader.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Draggable<Wunsch>(
        data: daten,
        maxSimultaneousDrags: 1,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: zug,
        childWhenDragging: Opacity(opacity: 0.35, child: kind),
        // Der Tipp-Knoten liegt innerhalb des `Draggable`: In der Gesture-
        // Arena gewinnt der Tipp nur, wenn der Finger ohne Bewegung abhebt;
        // überschreitet er die Erkennungsschwelle, startet der Zug.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: beimAntippen,
          child: kind,
        ),
      ),
    );
  }
}
