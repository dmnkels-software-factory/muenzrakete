import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/einkaufswagen_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt3_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/muenz_reihe.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';

/// Der Ort „Einkaufswagen“ auf Brauchwas (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP5): Die Kachel öffnet direkt das Spiel
/// ([EinkaufswagenScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt.
class EinkaufswagenOrt extends Place {
  const EinkaufswagenOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_einkaufswagen`).
  static const String idWert = 'einkaufswagen';

  /// Bild-Datei des Einkaufswagens (tools/gen_welt3_bilder.dart, AP5).
  static const String wagenBild = 'assets/images/einkaufswagen.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Einkaufswagen';

  @override
  String get unterzeile => 'Erst das Nötige';

  /// Der Einkaufswagen mit Münzen – ohne Lesen erkennbar, um was es geht
  /// („Einkaufen mit begrenztem Geld“).
  @override
  Widget get pictogram => Image(
    key: const Key('einkaufswagen_piktogramm'),
    image: AssetImage(wagenBild),
    width: 120,
    height: 120,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  @override
  Widget buildScreen(BuildContext context) => const EinkaufswagenScreen();
}

/// Ein Bild aus `assets/images/` in der Kantenlänge [groesse].
class _Bild extends StatelessWidget {
  const _Bild(this.pfad, {super.key, required this.groesse, this.gedaempft = false});

  final String pfad;
  final double groesse;
  final bool gedaempft;

  @override
  Widget build(BuildContext context) {
    final bild = Image.asset(
      pfad,
      width: groesse,
      height: groesse,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    return SizedBox.square(
      dimension: groesse,
      child: gedaempft
          ? Opacity(opacity: SymbolBild.platzhalterOpazitaet, child: bild)
          : bild,
    );
  }
}

/// Minispiel „Einkaufswagen“ (AP5): Kosmo erklärt den Einkauf („Kauf erst das
/// auf dem Zettel und pass auf dein Geld auf!“). Der Einkaufszettel zeigt als
/// Bilder, was wirklich gebraucht wird; im Regal liegen Lebensmittel und
/// Wünsche mit ihren Preisen als Münz-Reihen. Das Kind tippt eine Ware an –
/// sie wandert in den Wagen (die Wagen-Summe steigt); ein Wunsch darin zählt
/// als Fehlversuch, Kosmo erklärt ohne Vorwurf. Übersteigt die Wagen-Summe
/// das Budget, färbt sich die Summe rot, hüpft ([Wackler], mit Hinweis-Ton)
/// und Kosmo sagt „Das Geld reicht nicht!“ – das Kind legt eine Ware zurück
/// (Tipp im Wagen), das Umplanen; reicht das Geld wieder, hört die Summe auf
/// zu hüpfen. Der Kassen-Knopf beendet den Einkauf: Alles vom Zettel im Wagen
/// und das Geld reicht → Belohnung (Sterne über die Fehlversuche,
/// Fortschritt und Raketenteil über den bestehenden Mechanismus); sonst
/// zeigt Kosmo auf die Lücke (die fehlenden Zettel-Bilder hüpfen) oder auf
/// das fehlende Geld (die Summen-Karte hüpft). „Nochmal“ legt einen neuen
/// Einkauf auf.
///
/// Alles ohne Lesen: Zettel und Waren als Bilder, Preise als Münz-Reihen,
/// das Geld als Münz-Reihe (die ausgegebenen Stücke gedämpft – der Rest
/// bleibt gold; liegt der Wagen über dem Budget, stehen die zu vielen
/// Stücke in rot daneben), die Kasse als Symbol; Kosmo erklärt jeden Schritt
/// per Sprachausgabe ([KosmoTexte.einkaufswagen…]). Budget und Zahl der
/// Waren richten sich nach der Altersstufe ([EinkaufswagenWerte]: 5 / 8 /
/// 12 €, 4 / 6 / 8 Artikel, davon 3 / 4 / 5 auf dem Zettel).
///
/// Aufbau im [MinigameRahmen] (wie die Spiele des Wunschmonds und das
/// Rucksack-Packen): Kopfzeile mit Zurück-Kreis (zur Spielwelt) und dem
/// Fortschritt als Stern-Reihe; Spielfeld in fester Größe (688 × 576 dp, auf
/// kleineren Flächen maßstäblich verkleinert) mit Zettel und Wagen, der
/// Geld-Zeile (Budget und Wagen-Summe), dem Regal und der Knopf-Zeile
/// („Los!“ / „Zur Kasse!“, 64 dp hoch); Kosmo in der reservierten Fläche mit
/// der Bild-Demo (Ware → Wagen → Kasse).
class EinkaufswagenScreen extends StatefulWidget {
  const EinkaufswagenScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie die Spiele des
  /// Wunschmonds und des Rucksacks): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Zeile mit Zettel und Wagen (dp).
  static const double kopfZeileHoehe = 120;

  /// Höhe der Geld-Zeile (Budget, Wagen-Summe) in dp.
  static const double geldZeileHoehe = 72;

  /// Höhe einer Regal-Kachel (dp) – zwei Reihen à 128 dp und 12 dp Abstand.
  static const double kachelHoehe = 128;

  /// Abstand zwischen Kacheln (dp).
  static const double kachelAbstand = AppSpacing.s12;

  /// Größe der Bilder auf den Regal-Kacheln ohne Ziffer (dp).
  static const double kachelBild = 72;

  /// Größe der Bilder auf den Regal-Kacheln mit Ziffer (ab Stufe 3, dp).
  static const double kachelBildMitZiffer = 52;

  /// Größe der Münzen in den Geld-Karten (dp).
  static const double geldMuenze = 32;

  /// Größe der Münzen auf den Regal-Kacheln (dp).
  static const double kachelMuenze = 32;

  /// Größe der Plätze im Wagen (dp) – als Tippfläche (zurücklegen) mindestens
  /// ein Touch-Ziel ≥ 48 dp.
  static const double korbPlatz = AppTouch.min;

  /// Größe des Wagen-Bilds in der Wagen-Karte (dp).
  static const double wagenBildGroesse = 72;

  /// Größtes Bild auf dem Zettel (dp); bei fünf Zettel-Artikeln (Stufe 3)
  /// werden die Bilder kleiner, damit sie nebeneinander passen.
  static const double zettelBildMax = 56;

  /// Kleinstes Bild auf dem Zettel (dp).
  static const double zettelBildMin = 36;

  /// Zufall für Zettel, Regal, Reihenfolge und Preise; `null` → der Zufall
  /// der App. Tests geben einen Seed.
  final Random? random;

  @override
  State<EinkaufswagenScreen> createState() => _EinkaufswagenScreenState();
}

class _EinkaufswagenScreenState extends State<EinkaufswagenScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final EinkaufswagenZustand _spiel;

  /// Zeigt die Preise zusätzlich als Ziffer (ab Altersstufe 3) bzw. jeden
  /// ganzen Euro als eigenes 1-€-Stück (Stufen 1–2) – wie die Eisdiele.
  late final bool _mitZiffer;
  late final bool _einEuroStuecke;
  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.einkaufswagenAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten fehlgeschlagenen Kassen-Besuchs – der Kassen-Knopf
  /// wackelt ([Wackler]); ein erfolgreicher Einkauf bringt sie zurück.
  int _wackelNr = 0;

  /// Nummer des letzten Moments, in dem der Wagen zu teuer wurde – die
  /// Summen-Karte hüpft ([Wackler]) und bleibt im Hüpfen, bis das Geld
  /// wieder reicht (Konzept: „Zu Teures hüpft mit rotem Puls und Ton“).
  int _zuTeuerNr = 0;

  /// Nummer des letzten Kassen-Besuchs, bei dem noch etwas vom Zettel fehlte
  /// – die Bilder der fehlenden Zettel-Waren hüpfen ([Wackler]): Kosmo zeigt
  /// auf die Lücke (Entwurf: „fehlt etwas Nötiges → Kosmo zeigt auf die
  /// Lücke“).
  int _lueckenNr = 0;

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
    _spiel = EinkaufswagenZustand(
      werte: EinkaufswagenRegeln.fuer(profil.stufe),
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

  /// Der Einkauf ist geschafft: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: EinkaufswagenScreen.belohnungXp,
        centGewinn: EinkaufswagenScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.brauchwas,
        ort: EinkaufswagenOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind legt eine Ware in den Wagen: Ein Wunsch zählt als Fehlversuch
  /// (Kosmo erklärt ohne Vorwurf); reicht danach das Geld nicht, sagt Kosmo
  /// das zuerst und die Summen-Karte hüpft – das Umplanen ist die nächste
  /// Sache zu tun.
  void _legen(Ware ware) {
    if (_spiel.legen(ware) == EinkaufswagenErgebnis.geschlossen) return;
    final fehler = !_spiel.istNoetig(ware);
    if (_spiel.ueberBudget) {
      // Zu teuer: Hinweis-Ton und Hüpfer der Summen-Karte (roter Rand),
      // Kosmo sagt es zuerst.
      _sound?.play(SoundEffekt.hinweis);
      setState(() => _zuTeuerNr++);
      _sag(KosmoTexte.einkaufswagenZuTeuer);
    } else if (fehler) {
      _sound?.play(SoundEffekt.hinweis);
      _sag(KosmoTexte.einkaufswagenWunsch);
    } else {
      _sound?.play(SoundEffekt.muenze);
      _sag(KosmoTexte.einkaufswagenRein);
    }
  }

  /// Das Kind legt eine Ware zurück: Das Umplanen. Reicht das Geld wieder,
  /// sagt Kosmo es und die Summen-Karte hört auf zu hüpfen; sonst bleibt der
  /// Hinweis „zu teuer“.
  void _zuruecklegen(Ware ware) {
    if (_spiel.zuruecklegen(ware) == EinkaufswagenErgebnis.geschlossen) {
      return;
    }
    _sound?.play(SoundEffekt.klick);
    final ueber = _spiel.ueberBudget;
    if (!ueber) setState(() => _zuTeuerNr = 0);
    _sag(
      ueber ? KosmoTexte.einkaufswagenZuTeuer : KosmoTexte.einkaufswagenZurueck,
    );
  }

  /// Der Kassen-Knopf: Alles vom Zettel drin und das Geld reicht → Feier;
  /// sonst wackelt der Knopf, Kosmo zeigt auf das fehlende Geld (die
  /// Summen-Karte hüpft) oder auf die Lücke (die fehlenden Zettel-Bilder
  /// hüpfen), und der Versuch zählt für die Sterne.
  void _kasse() {
    switch (_spiel.kasse()) {
      case EinkaufswagenKassenErgebnis.geschafft:
        _sound?.play(SoundEffekt.erfolg);
        setState(() => _wackelNr = 0);
        _belohnen();
        _sag(KosmoTexte.einkaufswagenFertig);
      case EinkaufswagenKassenErgebnis.zuTeuer:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _zuTeuerNr++;
        });
        _sag(KosmoTexte.einkaufswagenZuTeuer);
      case EinkaufswagenKassenErgebnis.fehltNoch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _lueckenNr++;
        });
        _sag(KosmoTexte.einkaufswagenFehltNoch);
      case EinkaufswagenKassenErgebnis.geschlossen:
        break;
    }
  }

  /// „Nochmal“ – aus der Belohnung: ein neuer Einkauf mit frischem Regal,
  /// gleich im Spiel; die Sitzungs-Merker der Oberfläche stehen wieder am
  /// Anfang, Kosmo sagt die Regel.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != EinkaufswagenPhase.geschafft) return;
    setState(() {
      _belohnt = false;
      _wackelNr = 0;
      _zuTeuerNr = 0;
      _lueckenNr = 0;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.einkaufswagenAnleitung);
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
        screenKey: const Key('ort_screen_einkaufswagen'),
        titel: 'Einkaufswagen',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == EinkaufswagenPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: EinkaufswagenScreen.belohnungXp,
                centGewinn: EinkaufswagenScreen.belohnungCent,
                titel: 'Einkauf geschafft!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_kasse]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const _Bild(
                  EinkaufswagenOrt.wagenBild,
                  key: Key('einkaufswagen_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: je Zettel-Artikel ein Stern – im Wagen voll, offene
  /// leer (ohne Lesen zählbar).
  Widget _fortschritt() => Row(
    key: const Key('einkaufswagen_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.zettel.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          _spiel.istImKorb(_spiel.zettel[i]) ? Symbol.stern : Symbol.sternLeer,
          key: Key('einkaufswagen_fortschritt_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Ware → Wagen, dann die Kasse.
  Widget _demo() => const Row(
    key: Key('einkaufswagen_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild('assets/images/apfel.png', groesse: 40),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      _Bild(EinkaufswagenOrt.wagenBild, groesse: 56),
      SizedBox(width: AppSpacing.s12),
      SymbolBild(Symbol.kasse, groesse: 36),
    ],
  );

  /// Das Spielfeld in Entwurfsgröße; ist die Fläche kleiner, verkleinert es
  /// sich maßstäblich (die Tablet-Größen zeigen es 1:1). Das
  /// [RepaintBoundary] hält die Neuzeichnungen auf dem Feld (Entwurf
  /// Abschnitt 6: Kosmos Dauerschweben in der Fußzeile zeichnet das Feld
  /// nicht mit neu; die Hüpfer der Summen-Karte und der Zettel-Bilder
  /// zeichnen nur das Feld neu) – wie bei den Minispielen der ersten Welt.
  Widget _spielfeld() => RepaintBoundary(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: EinkaufswagenScreen.feldBreite,
        height: EinkaufswagenScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_kopfZeile(), _geldZeile(), _regal(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Zettel (links) und Wagen (rechts).
  Widget _kopfZeile() => SizedBox(
    width: EinkaufswagenScreen.feldBreite,
    height: EinkaufswagenScreen.kopfZeileHoehe,
    child: Row(
      key: const Key('einkaufswagen_kopfzeile'),
      children: [
        Expanded(flex: 2, child: _zettel()),
        const SizedBox(width: AppSpacing.s12),
        Expanded(flex: 3, child: _korb()),
      ],
    ),
  );

  /// Der Einkaufszettel als weißes Papier: die Bilder der Waren, die das Kind
  /// wirklich braucht; was schon im Wagen liegt, ist gedämpft und hat einen
  /// Haken. Die Breite der Bilder folgt der Zahl der Zettel-Artikel.
  Widget _zettel() {
    final n = _spiel.zettel.length;
    // Breite der Zettel-Karte (zwei Fünftel der Kopfzeile) minus Innenabstand
    // und Lücken, gleichmäßig auf die Zettel-Artikel verteilt.
    final kartenBreite = (EinkaufswagenScreen.feldBreite - AppSpacing.s12) * 2 / 5;
    final innen = kartenBreite - AppSpacing.s16 - (n - 1) * AppSpacing.s4;
    final breite = (innen / n).clamp(
      EinkaufswagenScreen.zettelBildMin,
      EinkaufswagenScreen.zettelBildMax,
    );
    return _karte(
      key: const Key('einkaufswagen_zettel'),
      hoehe: EinkaufswagenScreen.kopfZeileHoehe,
      papier: true,
      kind: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (i, ware) in _spiel.zettel.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s4),
            _zettelPlatz(ware, breite),
          ],
        ],
      ),
    );
  }

  /// Der Platz einer Zettel-Ware: ihr Bild (gedämpft mit Haken, sobald sie
  /// im Wagen liegt). Fehlt sie noch, als die Kasse zu früh kam, hüpft ihr
  /// Bild ([Wackler]) – Kosmo zeigt auf die Lücke; im Wagen hört es auf.
  Widget _zettelPlatz(Ware ware, double breite) {
    final drin = _spiel.istImKorb(ware);
    return Wackler(
      nr: drin ? 0 : _lueckenNr,
      child: SizedBox.square(
        key: Key('einkaufswagen_zettel_${ware.id}'),
        dimension: breite,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _Bild(ware.asset, groesse: breite, gedaempft: drin),
            if (drin)
              Positioned(
                top: -AppSpacing.s4,
                right: -AppSpacing.s4,
                child: SymbolBild(
                  Symbol.haken,
                  key: Key('einkaufswagen_zettel_haken_${ware.id}'),
                  groesse: breite * 0.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Der Wagen: das Wagen-Bild und [EinkaufswagenWerte.artikel] Plätze –
  /// die Waren im Wagen als Bilder (tippen legt sie zurück), leere Plätze
  /// als gedämpftes Fragezeichen.
  Widget _korb() {
    final plaetze = [
      for (final ware in _spiel.korb) ware,
      for (var i = _spiel.korb.length; i < _spiel.werte.artikel; i++) null,
    ];
    return _karte(
      key: const Key('einkaufswagen_korb'),
      hoehe: EinkaufswagenScreen.kopfZeileHoehe,
      kind: Row(
        children: [
          const _Bild(
            EinkaufswagenOrt.wagenBild,
            key: Key('einkaufswagen_wagen'),
            groesse: EinkaufswagenScreen.wagenBildGroesse,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Wrap(
              spacing: AppSpacing.s4,
              runSpacing: AppSpacing.s4,
              children: [for (final ware in plaetze) _korbPlatz(ware)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _korbPlatz(Ware? ware) {
    if (ware == null) {
      return SizedBox.square(
        dimension: EinkaufswagenScreen.korbPlatz,
        child: const Center(
          child: SymbolBild(Symbol.frage, groesse: 28, gedaempft: true),
        ),
      );
    }
    return Semantics(
      button: true,
      label: '${ware.name} zurücklegen',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('einkaufswagen_korb_${ware.id}'),
          onTap: () => _zuruecklegen(ware),
          child: SizedBox.square(
            dimension: EinkaufswagenScreen.korbPlatz,
            child: Center(
              child: _Bild(ware.asset, key: Key('einkaufswagen_korb_bild_${ware.id}'), groesse: 44),
            ),
          ),
        ),
      ),
    );
  }

  /// Die Geld-Zeile: links das Budget (Geldsack), rechts die Summe im Wagen
  /// (Wagen) – rot und hüpfend ([Wackler]), wenn der Wagen mehr kostet als
  /// das Budget. Die Karte trägt weiter den Schlüssel `einkaufswagen_summe`;
  /// der Hüpfer verschiebt Karte und Münzen gemeinsam, die Stücke bleiben in
  /// der Karte.
  Widget _geldZeile() => SizedBox(
    width: EinkaufswagenScreen.feldBreite,
    height: EinkaufswagenScreen.geldZeileHoehe,
    child: Row(
      key: const Key('einkaufswagen_geldzeile'),
      children: [
        Expanded(
          child: _geldKarte(
            key: const Key('einkaufswagen_budget'),
            icon: 'assets/images/geldsack.png',
            semantics: 'Dein Geld',
            kind: _budgetReihe(),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Wackler(
            nr: _zuTeuerNr,
            child: _geldKarte(
              key: const Key('einkaufswagen_summe'),
              icon: EinkaufswagenOrt.wagenBild,
              semantics: 'Im Wagen',
              rot: _spiel.ueberBudget,
              kind: MuenzReihe(
                key: const Key('einkaufswagen_summe_muenzen'),
                cent: _spiel.summeCent,
                groesse: EinkaufswagenScreen.geldMuenze,
                mitZiffer: _mitZiffer,
                einEuroStuecke: _einEuroStuecke,
                zifferStil: _mitZiffer && _spiel.ueberBudget
                    ? AppText.zahl.copyWith(color: AppColors.fehler)
                    : AppText.zahl,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  /// Das Budget als Münz-Reihe: In den Stufen 1–2 sind die schon ausgegebenen
  /// Stücke gedämpft – die goldenen sind der Rest; liegt der Wagen über dem
  /// Budget, stehen die zu vielen Stücke in rot daneben. Ab Stufe 3 die
  /// Reihe mit Ziffer (die Stückelung lässt sich nicht teilen).
  ///
  /// Acht 1-€-Stücke (9 Jahre, 8 €) plus rote Stücke daneben sind breiter
  /// als die Karte (262 dp hinter dem Geldsack): Die Reihe verkleinert sich
  /// dann proportional ([FittedBox], `scaleDown`) statt überzulaufen – wie
  /// [MuenzReihe] in der Summen-Karte; die Stücke bleiben zählbar und liegen
  /// vollständig in der Karte (Test zu PR #39).
  Widget _budgetReihe() {
    final stuecke = _einEuroStuecke
        ? Geld.stueckelnZaehlbar(_spiel.werte.budgetCent)
        : Geld.stueckeln(_spiel.werte.budgetCent);
    if (!_einEuroStuecke) {
      return MuenzReihe(
        key: const Key('einkaufswagen_budget_muenzen'),
        cent: _spiel.werte.budgetCent,
        groesse: EinkaufswagenScreen.geldMuenze,
        mitZiffer: true,
        zifferStil: AppText.zahl,
      );
    }
    final ausgegeben = (_spiel.summeCent ~/ 100).clamp(0, stuecke.length);
    final zuViel = _spiel.ueberBudget ? -_spiel.restCent ~/ 100 : 0;
    return FittedBox(
      key: const Key('einkaufswagen_budget_muenzen'),
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, stueck) in stuecke.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s4),
            Opacity(
              opacity: i < ausgegeben ? SymbolBild.platzhalterOpazitaet : 1,
              child: GeldStueckWidget(cent: stueck, groesse: EinkaufswagenScreen.geldMuenze),
            ),
          ],
          for (var i = 0; i < zuViel; i++) ...[
            const SizedBox(width: AppSpacing.s4),
            ColorFiltered(
              key: Key('einkaufswagen_zu_teuer_$i'),
              colorFilter: ColorFilter.mode(AppColors.fehler, BlendMode.modulate),
              child: const GeldStueckWidget(cent: 100, groesse: EinkaufswagenScreen.geldMuenze),
            ),
          ],
        ],
      ),
    );
  }

  Widget _geldKarte({
    Key? key,
    required String icon,
    required String semantics,
    required Widget kind,
    bool rot = false,
  }) => Semantics(
    label: semantics,
    child: DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(
          BorderSide(
            color: rot ? AppColors.fehler : AppColors.glassRand,
            width: rot ? 3 : 1,
          ),
        ),
        boxShadow: AppShadows.karte,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
        child: Row(
          children: [
            _Bild(icon, groesse: 44),
            const SizedBox(width: AppSpacing.s8),
            Expanded(child: Center(child: kind)),
          ],
        ),
      ),
    ),
  );

  /// Das Regal: die Waren in zwei Reihen (2 / 3 / 4 Spalten) in
  /// Regal-Reihenfolge; im Wagen liegende lassen ihren Platz als gedämpftes
  /// Fragezeichen frei, damit die übrigen nicht wandern.
  Widget _regal() {
    final spalten = (_spiel.regal.length / 2).ceil();
    final reihen = (_spiel.regal.length / spalten).ceil();
    return SizedBox(
      width: EinkaufswagenScreen.feldBreite,
      child: Column(
        key: const Key('einkaufswagen_regal'),
        children: [
          for (var r = 0; r < reihen; r++) ...[
            if (r > 0) const SizedBox(height: EinkaufswagenScreen.kachelAbstand),
            Row(
              children: [
                for (var c = 0; c < spalten; c++) ...[
                  if (c > 0) const SizedBox(width: EinkaufswagenScreen.kachelAbstand),
                  Expanded(child: _regalPlatz(r * spalten + c)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Der Platz der Ware an [index] (leer, wenn es dort keine gibt): die
  /// Kachel mit Bild und Preis – im Spiel die Tippfläche –, im Wagen der
  /// leere Platz.
  Widget _regalPlatz(int index) {
    if (index >= _spiel.regal.length) return const SizedBox.shrink();
    final ware = _spiel.regal[index];
    if (_spiel.istImKorb(ware)) {
      return _karte(
        key: Key('einkaufswagen_platz_${ware.id}'),
        kind: const SymbolBild(Symbol.frage, groesse: 40, gedaempft: true),
      );
    }
    final kind = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Bild(
          ware.asset,
          key: Key('einkaufswagen_bild_${ware.id}'),
          groesse: _mitZiffer
              ? EinkaufswagenScreen.kachelBildMitZiffer
              : EinkaufswagenScreen.kachelBild,
        ),
        const SizedBox(height: AppSpacing.s4),
        MuenzReihe(
          key: Key('einkaufswagen_preis_${ware.id}'),
          cent: _spiel.preis(ware),
          groesse: EinkaufswagenScreen.kachelMuenze,
          mitZiffer: _mitZiffer,
          einEuroStuecke: _einEuroStuecke,
          zifferStil: AppText.zahl,
        ),
      ],
    );
    if (_spiel.phase != EinkaufswagenPhase.spielen) {
      // Intro: Die Waren liegen schon da, lassen sich aber noch nicht in den
      // Wagen legen.
      return KeyedSubtree(
        key: Key('einkaufswagen_ware_${ware.id}'),
        child: _karte(kind: kind),
      );
    }
    return Semantics(
      button: true,
      label: ware.name,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('einkaufswagen_ware_${ware.id}'),
          onTap: () => _legen(ware),
          child: _karte(kind: kind),
        ),
      ),
    );
  }

  /// Die Fläche einer Kachel: Glas-Karte in [hoehe] (Standard Kachelhöhe)
  /// mit [kind] mittig; `papier` → der weiße Zettel.
  Widget _karte({
    Key? key,
    required Widget kind,
    double hoehe = EinkaufswagenScreen.kachelHoehe,
    bool papier = false,
  }) => SizedBox(
        key: key,
        height: hoehe,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: papier ? AppColors.aktion : AppColors.karte,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadius.karte),
            ),
            border: Border.fromBorderSide(
              BorderSide(color: papier ? AppColors.textGedaempft : AppColors.glassRand),
            ),
            boxShadow: AppShadows.karte,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s8),
            child: Center(child: kind),
          ),
        ),
      );

  /// Die Knöpfe der Phase: „Los!“ im Intro, „Zur Kasse!“ im Spiel (nach
  /// einem zu frühen Besuch wackelt er); in der Feier deckt die Belohnung
  /// das Feld. Beide füllen die Knopf-Zeile vollständig ([Expanded] gibt dem
  /// voll breiten [PrimaryCtaButton] seine Breitengrenze).
  List<Widget> _knopfe() => switch (_spiel.phase) {
    EinkaufswagenPhase.intro => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('einkaufswagen_los'),
          label: 'Los!',
          symbol: Symbol.pfeilRechtsAktion,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _los,
        ),
      ),
    ],
    EinkaufswagenPhase.spielen => [
      Expanded(
        child: Wackler(
          nr: _wackelNr,
          child: PrimaryCtaButton(
            key: const Key('einkaufswagen_kasse'),
            label: 'Zur Kasse!',
            symbol: Symbol.kasse,
            vollerBreite: true,
            hoehe: AppTouch.ziehObjekt,
            onTap: _kasse,
          ),
        ),
      ),
    ],
    EinkaufswagenPhase.geschafft => const [],
  };

  Widget _knoepfe() {
    final knopfe = _knopfe();
    if (knopfe.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const Key('einkaufswagen_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: knopfe),
    );
  }
}
