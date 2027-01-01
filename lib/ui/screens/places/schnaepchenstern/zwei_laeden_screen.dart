import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt4_schwierigkeit.dart';
import '../../../../core/spiele/zwei_laeden_logik.dart';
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
import '../../../widgets/wackler.dart';

/// Ort „Zwei Läden“ auf dem Schnäppchen-Stern (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP7): Die Kachel öffnet direkt das Spiel
/// ([ZweiLaedenScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt. Die
/// Liste der drei Schnäppchen-Stern-Orte liegt in `schnaepchenstern_orte.dart`
/// (mit den beiden noch nicht gebauten Orten bis AP8 und AP9).
class ZweiLaedenOrt extends Place {
  const ZweiLaedenOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_zweiLaeden`).
  static const String idWert = 'zweiLaeden';

  /// Bild-Datei des roten Ladens (tools/gen_welt4_bilder.dart).
  static const String ladenRotBild = 'assets/images/laden_rot.png';

  /// Bild-Datei des blauen Ladens (tools/gen_welt4_bilder.dart).
  static const String ladenBlauBild = 'assets/images/laden_blau.png';

  /// Schlüssel der Münz-Reihe eines Laden-Preises (für Tests und Layout-
  /// Prüfungen) – in jedem Laden genau einmal.
  static const Key muenzReihe = Key('zweiLaeden_preis_muenzen');

  @override
  String get id => idWert;

  @override
  String get name => 'Zwei Läden';

  @override
  String get unterzeile => 'Wo ist es billiger?';

  /// Der rote und der blaue Laden mit einer Münze dazwischen – ohne Lesen
  /// erkennbar, um was es geht („Vergleiche die Preise!“).
  @override
  Widget get pictogram => const Row(
    key: Key('zweiLaeden_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(ZweiLaedenOrt.ladenRotBild, key: Key('zweiLaeden_laden_rot'), groesse: 88),
      SizedBox(width: AppSpacing.s4),
      _Bild('assets/images/muenze_e1.png', key: Key('zweiLaeden_muenze'), groesse: 40),
      SizedBox(width: AppSpacing.s4),
      _Bild(ZweiLaedenOrt.ladenBlauBild, key: Key('zweiLaeden_laden_blau'), groesse: 88),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const ZweiLaedenScreen();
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

/// Minispiel „Zwei Läden“ (AP7, Akzeptanzkriterium 3): Kosmo erklärt den
/// Vergleich („Beide Läden verkaufen dasselbe. Wo ist es billiger?“). Zwei
/// Ladenfronten stehen nebeneinander – ein roter und ein blauer Laden –,
/// beide mit derselben Ware als Bild und ihrem Preis als Münz-Reihe (ab
/// Altersstufe 3 zusätzlich als Ziffer). Das Kind tippt den Laden an, in dem
/// es billiger ist: Richtig → die Kasse klingelt, ein Stern erscheint auf dem
/// Laden, Kosmo lobt, „Weiter!“ bringt den nächsten Vergleich (letzte:
/// „Fertig!“). Falsch → der Laden wackelt, beide Preise werden hervorgehoben
/// (goldener Rand), Kosmo ruft zum Zählen der Münzen auf – ein Fehlversuch,
/// ohne Vorwurf, und das Kind versucht es noch einmal. Nach dem letzten
/// Vergleich feiert die Belohnung den Ort (Sterne über die Fehlversuche,
/// Fortschritt und Raketenteil über den bestehenden Mechanismus). „Nochmal“
/// legt neue Vergleiche auf.
///
/// Alles ohne Lesen: Läden als farbige Bilder, die Ware als Bild, Preise als
/// Münz-Reihen, Fortschritt als Stern-Reihe über den Waren der Vergleiche,
/// das „Weiter“ als Piktogramm-Knopf; Kosmo erklärt jeden Schritt per
/// Sprachausgabe ([KosmoTexte.zweiLaeden…]). Zahl der Vergleiche, Preise und
/// Preisunterschiede richten sich nach der Altersstufe ([ZweiLaedenWerte]:
/// 3 / 4 / 4 Vergleiche, 1–5 / 1–10 / 1–20 €, Unterschied ab 1 / 1 / 0,50 €).
///
/// Aufbau im [MinigameRahmen] (wie die Spiele des Wunschmonds und des
/// Brauchwas): Kopfzeile mit Zurück-Kreis (zur Spielwelt) und dem Fortschritt
/// als Stern-Reihe; Spielfeld in fester Größe (688 × 576 dp, auf kleineren
/// Flächen maßstäblich verkleinert) mit der Waren-Reihe (ein Fach je
/// Vergleich: gelöst mit Stern, der laufende hell), den beiden Läden und der
/// Knopf-Zeile („Los!“ / „Weiter!“, 64 dp hoch); Kosmo in der reservierten
/// Fläche mit der Bild-Demo (Ware → weniger Münzen → Stern).
class ZweiLaedenScreen extends StatefulWidget {
  const ZweiLaedenScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie die Spiele des
  /// Brauchwas): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Waren-Reihe (dp).
  static const double warenReiheHoehe = 96;

  /// Höhe der Läden-Zeile (dp) – die Tippfläche eines Ladens.
  static const double laedenZeileHoehe = 380;

  /// Größe der Ladenfront (dp).
  static const double ladenGroesse = 112;

  /// Größe des Waren-Bilds im Laden (dp).
  static const double wareGroesse = 96;

  /// Größe des Waren-Bilds in der Waren-Reihe (dp).
  static const double wareKlein = 56;

  /// Größe des Sterns auf dem gelösten Laden (dp).
  static const double sternGroesse = 72;

  /// Größe der Münzen des Preises (dp).
  static const double muenzGroesse = 40;

  /// Zufall für Waren, Preise und Laden-Seiten; `null` → der Zufall der App.
  /// Tests geben einen Seed.
  final Random? random;

  @override
  State<ZweiLaedenScreen> createState() => _ZweiLaedenScreenState();
}

class _ZweiLaedenScreenState extends State<ZweiLaedenScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final ZweiLaedenZustand _spiel;

  bool _gestartet = false;

  /// Zeigt die Preise zusätzlich als Ziffer (ab Altersstufe 3) und stückelt
  /// die Stufen 1–2 in 1-€-Stücke (Tabelle 1: gezählt, nicht gerechnet).
  late bool _mitZiffer;
  late bool _einEuroStuecke;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.zweiLaedenAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs und der Laden, dessen Karte wackelt
  /// ([Wackler]); ein richtiger Tipp bringt beides zurück.
  int _wackelNr = 0;
  Laden? _wackelLaden;

  /// Nummer des letzten Moments, in dem ein Stern erschien – der Stern auf
  /// dem Laden springt auf (endliche Pop-Animation, je Vergleich neu).
  int _sternNr = 0;

  /// Wurde der Erfolg schon in den Spielstand geschrieben? (einmal)
  bool _belohnt = false;

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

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
    _spiel = ZweiLaedenZustand(
      werte: ZweiLaedenRegeln.fuer(profil.stufe),
      random: widget.random,
    );
  }

  @override
  void dispose() {
    _spiel.dispose();
    super.dispose();
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Alle Vergleiche geschafft: Belohnung und Ort in den Spielstand –
  /// Sterne, Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: ZweiLaedenScreen.belohnungXp,
        centGewinn: ZweiLaedenScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.schnaepchenStern,
        ort: ZweiLaedenOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind tippt einen Laden an: Der günstigere → Kasse klingelt, ein
  /// Stern springt auf, Kosmo lobt; der teurere → die Karte wackelt, beide
  /// Preise werden hervorgehoben, Kosmo ruft zum Zählen auf.
  void _tippen(Laden laden) {
    switch (_spiel.waehlen(laden)) {
      case ZweiLaedenErgebnis.geschlossen:
        return;
      case ZweiLaedenErgebnis.richtig:
        _sound?.play(SoundEffekt.muenze);
        setState(() {
          _wackelNr = 0;
          _wackelLaden = null;
          _sternNr++;
        });
        _sag(KosmoTexte.zweiLaedenRichtig);
      case ZweiLaedenErgebnis.falsch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _wackelLaden = laden;
        });
        _sag(KosmoTexte.zweiLaedenFalsch);
    }
  }

  /// „Weiter“ nach einem richtigen Vergleich: der nächste Vergleich (Kosmo
  /// schweigt, die Bilder wechseln) oder nach dem letzten die Feier.
  void _weiter() {
    switch (_spiel.weiter()) {
      case ZweiLaedenWeiterErgebnis.geschlossen:
        return;
      case ZweiLaedenWeiterErgebnis.naechster:
        _sound?.play(SoundEffekt.klick);
      case ZweiLaedenWeiterErgebnis.geschafft:
        _sound?.play(SoundEffekt.erfolg);
        _belohnen();
        _sag(KosmoTexte.zweiLaedenFertig);
    }
  }

  /// „Nochmal“ – aus der Belohnung: neue Vergleiche, gleich im Spiel; die
  /// Sitzungs-Merker der Oberfläche stehen wieder am Anfang, Kosmo sagt die
  /// Regel.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != ZweiLaedenPhase.geschafft) return;
    setState(() {
      _belohnt = false;
      _wackelNr = 0;
      _wackelLaden = null;
      _sternNr = 0;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.zweiLaedenAnleitung);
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
        screenKey: const Key('ort_screen_zweiLaeden'),
        titel: 'Zwei Läden',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == ZweiLaedenPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: ZweiLaedenScreen.belohnungXp,
                centGewinn: ZweiLaedenScreen.belohnungCent,
                titel: 'Schnäppchen gefunden!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_weiter]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const _Bild(
                  ZweiLaedenOrt.ladenBlauBild,
                  key: Key('zweiLaeden_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: je Vergleich ein Stern – gelöste voll, offene leer
  /// (ohne Lesen zählbar).
  Widget _fortschritt() => Row(
    key: const Key('zweiLaeden_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.vergleiche.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          _spiel.istGeloest(i) ? Symbol.stern : Symbol.sternLeer,
          key: Key('zweiLaeden_fortschritt_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Ware → weniger Münzen → Stern.
  Widget _demo() => const Row(
    key: Key('zweiLaeden_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild('assets/images/apfel.png', groesse: 44),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      MuenzReihe(cent: 200, groesse: 22, einEuroStuecke: true),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.stern, groesse: 36),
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
        width: ZweiLaedenScreen.feldBreite,
        height: ZweiLaedenScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_warenReihe(), _laedenZeile(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Die Waren-Reihe: je Vergleich ein Fach mit dem Waren-Bild – gelöste mit
  /// einem Stern, der laufende mit hellem Rand, kommende gedämpft.
  Widget _warenReihe() => SizedBox(
    width: ZweiLaedenScreen.feldBreite,
    height: ZweiLaedenScreen.warenReiheHoehe,
    child: Row(
      key: const Key('zweiLaeden_warenreihe'),
      children: [
        for (var i = 0; i < _spiel.vergleiche.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s12),
          Expanded(child: _warenFach(i)),
        ],
      ],
    ),
  );

  Widget _warenFach(int i) {
    final vergleich = _spiel.vergleiche[i];
    final geloest = _spiel.istGeloest(i);
    final laufend = i == _spiel.index && _spiel.phase == ZweiLaedenPhase.spielen;
    final karte = _karte(
      key: Key('zweiLaeden_ware_$i'),
      hoehe: ZweiLaedenScreen.warenReiheHoehe,
      hell: laufend,
      kind: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Opacity(
            opacity: i < _spiel.index || laufend ? 1 : SymbolBild.platzhalterOpazitaet,
            child: _Bild(
              vergleich.ware.asset,
              key: Key('zweiLaeden_ware_bild_$i'),
              groesse: ZweiLaedenScreen.wareKlein,
            ),
          ),
          if (geloest) ...[
            const SizedBox(width: AppSpacing.s8),
            SymbolBild(
              Symbol.stern,
              key: Key('zweiLaeden_ware_stern_$i'),
              groesse: 40,
            ),
          ],
        ],
      ),
    );
    return karte;
  }

  /// Die beiden Läden nebeneinander – im Spiel die Tippflächen.
  Widget _laedenZeile() => SizedBox(
    width: ZweiLaedenScreen.feldBreite,
    height: ZweiLaedenScreen.laedenZeileHoehe,
    child: Row(
      key: const Key('zweiLaeden_laeden'),
      children: [
        for (final (i, laden) in Laden.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s16),
          Expanded(child: _ladenKarte(laden)),
        ],
      ],
    ),
  );

  /// Ein Laden mit seiner Ware und seinem Preis: im Intro schon da, aber
  /// noch nicht wählbar; im Spiel die Tippfläche; nach der richtigen Wahl
  /// mit Stern und hell (der andere gedämpft); nach einer falschen Wahl
  /// wackelnd, beide Preise hervorgehoben (goldener Rand an den Preiskarten).
  Widget _ladenKarte(Laden laden) {
    final vergleich = _spiel.vergleich;
    final geloest = _spiel.geloest;
    final gewaehlt = _spiel.letzteWahl;
    final kind = _karte(
      key: Key('zweiLaeden_laden_karte_${laden.name}'),
      hoehe: ZweiLaedenScreen.laedenZeileHoehe,
      hell: geloest && gewaehlt == laden,
      kind: Opacity(
        opacity: geloest && gewaehlt != laden ? 0.55 : 1,
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Bild(laden.asset, key: Key('zweiLaeden_laden_bild_${laden.name}'), groesse: ZweiLaedenScreen.ladenGroesse),
                const SizedBox(height: AppSpacing.s8),
                _Bild(
                  vergleich.ware.asset,
                  key: Key('zweiLaeden_ware_${laden.name}'),
                  groesse: ZweiLaedenScreen.wareGroesse,
                ),
                const SizedBox(height: AppSpacing.s8),
                _preis(laden),
              ],
            ),
            if (geloest && gewaehlt == laden)
              Positioned(
                top: AppSpacing.s8,
                right: AppSpacing.s12,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<int>(_sternNr),
                  tween: Tween(begin: 0.3, end: 1.0),
                  duration: AppMotion.entry,
                  curve: AppMotion.kurve,
                  builder: (context, t, kind) => Transform.scale(scale: t, child: kind),
                  child: SymbolBild(
                    Symbol.stern,
                    key: Key('zweiLaeden_stern_${laden.name}'),
                    groesse: ZweiLaedenScreen.sternGroesse,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (_spiel.phase != ZweiLaedenPhase.spielen || geloest) {
      // Intro oder gelöst: Der Laden steht da, lässt sich aber nicht wählen.
      return KeyedSubtree(
        key: Key('zweiLaeden_laden_${laden.name}'),
        child: kind,
      );
    }
    return Wackler(
      nr: _wackelLaden == laden ? _wackelNr : 0,
      child: Semantics(
        button: true,
        label: 'Laden ${laden.name}, ${vergleich.ware.name} für ${MuenzReihe.kurz(vergleich.preis(laden))}',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('zweiLaeden_laden_${laden.name}'),
            onTap: () => _tippen(laden),
            child: kind,
          ),
        ),
      ),
    );
  }

  /// Nach einem Fehlversuch tragen beide Preiskarten einen goldenen Rand –
  /// das Kind zählt die Münzen noch einmal (Entwurf: „beide Preise werden
  /// noch einmal hervorgehoben“) –, bis die Wahl richtig ist.
  bool get _preiseHervorgehoben =>
      !_spiel.geloest &&
      _spiel.fehlerImVergleich > 0 &&
      _spiel.phase == ZweiLaedenPhase.spielen;

  /// Der Preis eines Ladens als Münz-Reihe (Stufen 1–2 in 1-€-Stücken, je
  /// Zeile höchstens fünf; ab Stufe 3 die Standard-Stückelung mit Ziffer).
  Widget _preis(Laden laden) => _karte(
    key: Key('zweiLaeden_preis_${laden.name}'),
    dicht: true,
    rand: _preiseHervorgehoben ? AppColors.gold : null,
    kind: MuenzReihe(
      key: ZweiLaedenOrt.muenzReihe,
      cent: _spiel.vergleich.preis(laden),
      groesse: ZweiLaedenScreen.muenzGroesse,
      mitZiffer: _mitZiffer,
      einEuroStuecke: _einEuroStuecke,
      maxProZeile: _einEuroStuecke ? 5 : null,
      zifferStil: AppText.zahl,
    ),
  );

  /// Die Knopf-Zeile: „Los!“ im Intro; im Spiel „Weiter!“ („Fertig!“ beim
  /// letzten Vergleich), sobald der Vergleich gelöst ist – sonst leer, die
  /// Zeile hält ihre Höhe, damit nichts springt. In der Feier deckt die
  /// Belohnung das Feld.
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      ZweiLaedenPhase.intro => PrimaryCtaButton(
        key: const Key('zweiLaeden_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: AppTouch.ziehObjekt,
        onTap: _los,
      ),
      ZweiLaedenPhase.spielen => _spiel.geloest
          ? PrimaryCtaButton(
              key: const Key('zweiLaeden_weiter'),
              label: _spiel.letzter ? 'Fertig!' : 'Weiter!',
              symbol: _spiel.letzter ? Symbol.haken : Symbol.pfeilRechtsAktion,
              vollerBreite: true,
              hoehe: AppTouch.ziehObjekt,
              onTap: _weiter,
            )
          : null,
      ZweiLaedenPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('zweiLaeden_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }

  /// Die Fläche einer Karte: Glas-Karte in [hoehe] mit [kind] mittig; [hell]
  /// → heller Rand (der laufende Vergleich, der gewählte günstige Laden),
  /// [rand] → eigene Randfarbe (Hervorheben der Preise nach einem
  /// Fehlversuch); [dicht] → kleiner Innenabstand (Preis-Karte).
  Widget _karte({
    Key? key,
    required Widget kind,
    double? hoehe,
    bool hell = false,
    Color? rand,
    bool dicht = false,
  }) => SizedBox(
    key: key,
    height: hoehe,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(
          BorderSide(
            color: rand ?? (hell ? AppColors.primaerHell : AppColors.glassRand),
            width: hell || rand != null ? 3 : 1,
          ),
        ),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: EdgeInsets.all(dicht ? AppSpacing.s8 : AppSpacing.s12),
        child: Center(child: kind),
      ),
    ),
  );
}
