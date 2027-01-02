import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/limonadenstand_logik.dart';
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
import 'fleissstern_orte.dart';

/// Minispiel „Limonadenstand“ auf dem Fleißstern (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP12 „Limonadenstand“): Kosmo erklärt den Ort („Dein
/// eigener Stand! Kauf Krüge, such dir einen Preis aus und verkaufe
/// Limonade!“) und das Kind führt nach „Los!“ den Stand in drei Schritten –
/// als Fortschritts-Chip über dem Feld ablesbar (Krug, Becher, Kunde):
///
/// 1. **Einkaufen:** Krüge zum Krugpreis mit Plus/Minus (mindestens einer;
///    das Startkapital im Geldbeutel grenzt die Zahl ein), jeder Krug füllt
///    vier Becher – der Vorrat steht als Becher-Reihe daneben; die Schlange
///    der Kunden wartet schon sichtbar mit ihrem Geld.
/// 2. **Preis festlegen:** Der Becherpreis in der Spanne der Altersstufe mit
///    Plus/Minus; die Kunden, die den Preis bezahlen können, leuchten auf –
///    so zählt das Kind ohne Lesen und ohne Rechnen, wie viele kaufen würden.
/// 3. **Verkaufen:** Das Kind tippt die Kunden einer nach dem anderen an:
///    Wer genug Geld hat, kauft (Münzklang, Becher weniger, Münzen in der
///    Kasse, Haken über dem Kunden); wem der Becher zu teuer ist, geht ohne
///    (rotes X); sind die Krüge leer, geht ebenfalls ohne (leerer Becher).
///
/// Am Ende steht der Gewinn als Bild und Münz-Reihe da: Einnahmen der Kasse
/// minus Ausgaben für die Krüge – **Gewinn** (grüner Pfeil hoch, Belohnung
/// mit 3 Sternen), **Gleichstand** (Waage, Belohnung mit 2 Sternen) oder
/// **Verlust** (roter Pfeil runter, Kosmo erklärt, „Nochmal“ mit derselben
/// Schlange). Alles ohne Lesen: Krug, Becher, Kunden und Ausgänge als Bilder,
/// alle Beträge als Münz-Reihen (ab Altersstufe 3 zusätzlich als Ziffer),
/// Kosmo erklärt jeden Schritt per Sprachausgabe ([KosmoTexte.limonade…]).
///
/// Die Ziffern ab Altersstufe 3 stehen in 40 sp ([AppText.zahl], Entwurf
/// Abschnitt 5: „Zahlen ab Stufe 3 40–56 sp“; Review zu PR #51: 20 sp waren
/// zu klein). Damit sie in voller Größe stehen, ohne dass die Reihe mit
/// ihnen verkleinert wird, haben Restgeld, Krugpreis, Becherpreis und die
/// Ergebnis-Reihen genug Platz (Becherpreis und Gewinn-Betrag mit der Ziffer
/// unter den Münzen, wie in der Wunschliste); nur bei sehr langen Reihen
/// (z. B. 15 € Einnahmen) verkleinert sich die Reihe wie bisher
/// ([FittedBox]). Die sechs Kundenkarten (108 dp breit) fassen keine 40-sp-
/// Ziffer neben den Münzen: Dort steht sie unter den Münzen und verkleinert
/// sich allein auf die Kartenbreite – die Münzen bleiben in voller Größe
/// zählbar.
/// Startkapital, Krugpreis, Preisspanne und Kundenzahl richten sich nach der
/// Altersstufe ([LimonadenRegeln]: 5 / 8 / 10 €, Krug 1 / 2 / 2 €, Becher
/// 1–2 € / 1–3 € / 0,50–3 €, 4 / 5 / 6 Kunden).
///
/// Aufbau im [MinigameRahmen] (wie „Fleiß-Uhr“): Kopfzeile mit Zurück-Kreis
/// (zur Spielwelt) und dem Drei-Schritt-Fortschritt; Spielfeld in fester
/// Größe (688 × 576 dp, auf kleineren Flächen maßstäblich verkleinert) mit
/// der Geld-Karte (Geldbeutel mit Restgeld, Kasse mit Einnahmen), der Szene
/// (Krug-Karte mit Plus/Minus, Becher-Karte), der Kunden-Reihe und der
/// Knopf-Zeile („Los!“ / „Weiter“ / „Verkaufen!“ / „Nochmal“, 64 dp hoch);
/// Kosmo in der reservierten Fläche mit der Bild-Demo (Krug → Becher →
/// Münze). Im Ergebnis (Gewinn, Gleichstand, Verlust) bleibt die Kunden-Reihe
/// stehen – jeder Kunde mit seinem Ausgangs-Symbol (Haken, rotes X, leerer
/// Becher), nichts mehr antippbar – und die Ergebnis-Karte tritt an die
/// Stelle der Krug-Karte (dort stehen die Ausgaben der Krüge, die Einnahmen
/// der Kasse und der Gewinn bzw. Verlust): So sieht das Kind die ganze
/// Schlange neben der Rechnung, und nach „Nochmal“ ist dieselbe Schlange
/// wieder da.
///
/// Die Kunden zieht der injizierte Zufall ([LimonadenZustand]); die Logik hat
/// keinen Timer – `pumpAndSettle` kommt in Widget-Tests zur Ruhe.
///
/// Schlüssel (für Tests): `ort_screen_limonadenstand`, `limo_schritt_$i`
/// (Drei-Schritt-Fortschritt), `limo_geld_karte`, `limo_restgeld`,
/// `limo_einnahmen` (Münz-Reihen), `limo_krug_karte`, `limo_krug_bild`,
/// `limo_krug_preis`, `limo_kruege` (Reihe der gekauften Krüge, `limo_krug_$i`),
/// `limo_krug_minus` / `limo_krug_plus`, `limo_becher_karte`,
/// `limo_becher_vorrat` (Becher-Reihe, `limo_becher_$i`), `limo_becher_preis`,
/// `limo_preis_minus` / `limo_preis_plus`, `limo_kunden`, `limo_kunde_$i`,
/// `limo_kunde_fläche_$i` (Tippfläche; nur der Kunde an der Reihe ist
/// treffbar), `limo_kunde_bild_$i`, `limo_kunde_geld_$i`,
/// `limo_kunde_ausgang_$i`, `limo_ergebnis` (Karte im Ergebnis),
/// `limo_ergebnis_bild`, `limo_ergebnis_betrag`, `limo_ergebnis_ausgaben`,
/// `limo_ergebnis_einnahmen`, `limo_knoepfe`, `limo_los`,
/// `limo_weiter_preis`, `limo_weiter_verkaufen`, `limo_nochmal`,
/// `limo_abzeichen` (Gewinn in der Belohnung).
class LimonadenstandScreen extends StatefulWidget {
  const LimonadenstandScreen({super.key});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie „Fleiß-Uhr“): +30 XP
  /// und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Geld-Karte (dp): Geldbeutel und Kasse – die Münz-Reihen (36)
  /// und die Ziffer (40 sp, 52 dp Zeile) passen nebeneinander hinein.
  static const double geldKarteHoehe = 84;

  /// Höhe der Szene (dp): Krug- und Becher-Karte; die Ergebnis-Karte braucht
  /// mit den 40-sp-Ziffern 204 dp (Bild mit Betrag darunter, Ausgaben,
  /// Einnahmen).
  static const double szeneHoehe = 232;

  /// Höhe der Kunden-Reihe (dp) – in jeder Phase, auch im Ergebnis: Bild
  /// (64), darunter die Münzen (28) und ab Stufe 3 die Ziffer (52 dp Zeile).
  static const double kundenHoehe = 176;

  /// Höhe der Knopf-Zeile (dp).
  static const double knopfHoehe = AppTouch.ziehObjekt;

  /// Bild-Dateien (tools/gen_welt5_bilder.dart).
  static const String krugBild = LimonadenstandOrt.krugBild;
  static const String becherBild = LimonadenstandOrt.becherBild;
  static const String becherLeerBild = 'assets/images/becher_leer.png';
  static const String plusBild = 'assets/images/plus.png';
  static const String minusBild = 'assets/images/minus.png';
  static const String gewinnBild = 'assets/images/gewinn.png';
  static const String verlustBild = 'assets/images/verlust.png';
  static const String gleichstandBild = 'assets/images/gleichstand.png';
  static const String xRotBild = 'assets/images/x_rot.png';
  static const String geldsackBild = 'assets/images/geldsack.png';

  /// Die Kunden-Bilder (kunde_1 … kunde_4) in der Nummerierung von
  /// [Kunde.bild].
  static List<String> get kundenBilder => [
    for (var i = 1; i <= LimonadenZustand.kundenBilder; i++)
      'assets/images/kunde_$i.png',
  ];

  /// Größe der Bilder auf den Karten (dp).
  static const double krugGroesse = 72;
  static const double becherGroesse = 72;
  static const double kundenBildGroesse = 64;

  /// Größe der Becher im Vorrat (dp) und die Zahl je Zeile.
  static const double vorratBecherGroesse = 36;
  static const int vorratJeZeile = 8;

  /// Der kleine Vorrat über der Preiswahl (dp): elf Becher je Zeile, damit
  /// auch 32 Becher (acht Krüge, Stufe 2) in drei Zeilen Platz lassen für
  /// die Knopf-Reihe und die Ziffer darunter.
  static const double preisVorratBecherGroesse = 24;
  static const int preisVorratJeZeile = 11;

  /// Größe der Krug-Symbole in der Krug-Reihe (dp).
  static const double krugReiheGroesse = 32;

  /// Größe der Münzen (dp): auf den Karten, beim Preis, bei den Kunden.
  static const double muenzGroesse = 36;
  static const double preisMuenzGroesse = 40;
  static const double kundenMuenzGroesse = 28;

  /// Größe der Plus-/Minus-Knöpfe (dp).
  static const double knopfGroesse = AppTouch.comfort;

  /// Durchmesser des Ausgangs-Symbols über einem bedienten Kunden (dp).
  static const double ausgangGroesse = 56;

  /// Größe des Ergebnis-Bilds (dp) und der Münzen darunter bzw. daneben.
  static const double ergebnisBildGroesse = 88;
  static const double ergebnisMuenzGroesse = 36;

  /// Abstand zwischen der Ziffer (40 sp) und den Münzen über ihr (dp).
  static const double zifferAbstand = 4;

  /// Abstand zwischen den Münzen eines Kunden und seiner Ziffer (dp) – eng,
  /// weil die Karte Bild, Münzen und Ziffer unterbringen muss.
  static const double kundenZifferAbstand = 2;

  /// Deckkraft gedämpfter Flächen (Kunden, die nicht bezahlen können oder
  /// schon bedient sind; gesperrte Knöpfe).
  static const double gedaempftOpazitaet = 0.55;
  static const double gesperrtOpazitaet = 0.35;

  @override
  State<LimonadenstandScreen> createState() => _LimonadenstandScreenState();
}

class _LimonadenstandScreenState extends State<LimonadenstandScreen> {
  /// Der Zustand der Runde – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; eine laufende Runde behält sie bis zum Ende.
  late final LimonadenZustand _spiel;

  /// Zeigt Beträge zusätzlich als Ziffer (ab Altersstufe 3) und stückelt die
  /// Stufen 1–2 in 1-€-Stücke (Tabelle 1: gezählt, nicht gerechnet).
  late bool _mitZiffer;
  late bool _einEuroStuecke;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.limonadeAnleitung;
  int _kosmoEreignis = 0;

  /// Wurde der Erfolg schon in den Spielstand geschrieben? (einmal)
  bool _belohnt = false;

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  LimonadenWerte get _werte => _spiel.werte;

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
    _spiel = LimonadenZustand(werte: LimonadenRegeln.fuer(profil.stufe));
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

  /// Gewinn oder Gleichstand: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung der Zinsinsel und Raketenteil folgen aus
  /// dem bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: LimonadenstandScreen.belohnungXp,
        centGewinn: LimonadenstandScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.fleissStern,
        ort: LimonadenstandOrt.idWert,
      ),
    );
  }

  /// „Los!“: Das Einkaufen beginnt.
  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
    _sag(KosmoTexte.limonadeEinkaufen);
  }

  void _krugPlus() {
    if (!_spiel.kannKrugPlus) return;
    _sound?.play(SoundEffekt.klick);
    _spiel.krugPlus();
    _sag(KosmoTexte.limonadeKruege(_spiel.kruege, _spiel.ausgabenCent));
  }

  void _krugMinus() {
    if (!_spiel.kannKrugMinus) return;
    _sound?.play(SoundEffekt.klick);
    _spiel.krugMinus();
    _sag(KosmoTexte.limonadeKruege(_spiel.kruege, _spiel.ausgabenCent));
  }

  /// „Weiter“: vom Einkauf zur Preiswahl (Kosmo nennt die zahlenden Kunden),
  /// von der Preiswahl zum Verkauf.
  void _weiter() {
    if (_spiel.phase != LimonadenPhase.einkaufen &&
        _spiel.phase != LimonadenPhase.preis) {
      return;
    }
    _sound?.play(SoundEffekt.klick);
    final zurPreiswahl = _spiel.phase == LimonadenPhase.einkaufen;
    _spiel.weiter();
    _sag(
      zurPreiswahl
          ? KosmoTexte.limonadePreis
          : KosmoTexte.limonadeVerkaufen,
    );
  }

  void _preisPlus() {
    if (!_spiel.kannPreisPlus) return;
    _sound?.play(SoundEffekt.klick);
    _spiel.preisPlus();
    _sag(KosmoTexte.limonadePreisGewaehlt(_spiel.preisCent, _spiel.zahlendeKunden));
  }

  void _preisMinus() {
    if (!_spiel.kannPreisMinus) return;
    _sound?.play(SoundEffekt.klick);
    _spiel.preisMinus();
    _sag(KosmoTexte.limonadePreisGewaehlt(_spiel.preisCent, _spiel.zahlendeKunden));
  }

  /// Das Kind bedient den Kunden [index]: nur der an der Reihe ist. Kauft er,
  /// klimpert die Münze; geht er ohne, gibt es einen Hinweis. War er der
  /// letzte, steht das Ergebnis – Gewinn/Gleichstand mit Belohnung, Verlust
  /// mit „Nochmal“ (Kosmo sagt dann nur den Ergebnis-Satz).
  void _kundeTippen(int index) {
    if (_spiel.phase != LimonadenPhase.verkaufen || index != _spiel.bedient) {
      return;
    }
    final ausgang = _spiel.kundeBedienen();
    if (ausgang == null) return;
    if (_spiel.phase == LimonadenPhase.geschafft) {
      _sound?.play(SoundEffekt.muenze);
      _belohnen();
      _sag(
        _spiel.gewinnCent == 0
            ? KosmoTexte.limonadeGleichstand
            : KosmoTexte.limonadeGewinn(_spiel.gewinnCent),
      );
      return;
    }
    if (_spiel.phase == LimonadenPhase.nochmal) {
      _sound?.play(SoundEffekt.hinweis);
      _sag(KosmoTexte.limonadeVerlust(-_spiel.gewinnCent));
      return;
    }
    switch (ausgang) {
      case KundenAusgang.kauft:
        _sound?.play(SoundEffekt.muenze);
        _sag(KosmoTexte.limonadeKauft(_spiel.einnahmenCent));
      case KundenAusgang.zuTeuer:
        _sound?.play(SoundEffekt.hinweis);
        _sag(KosmoTexte.limonadeZuTeuer);
      case KundenAusgang.ausverkauft:
        _sound?.play(SoundEffekt.hinweis);
        _sag(KosmoTexte.limonadeAusverkauft);
    }
  }

  /// „Nochmal“ nach dem Verlust: eine neue Runde im Intro mit derselben
  /// Schlange, die Sitzungs-Merker stehen wieder am Anfang.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != LimonadenPhase.nochmal) return;
    setState(() => _belohnt = false);
    _spiel.nochmal();
    _sag(KosmoTexte.limonadeNochmal);
  }

  /// „Nochmal“ in der Feier: eine neue Runde im Intro mit neuer Schlange.
  void _neu() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != LimonadenPhase.geschafft) return;
    setState(() => _belohnt = false);
    _spiel.neu();
    _sag(KosmoTexte.limonadeNochmal);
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
        screenKey: const Key('ort_screen_limonadenstand'),
        titel: 'Limonadenstand',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == LimonadenPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: LimonadenstandScreen.belohnungXp,
                centGewinn: LimonadenstandScreen.belohnungCent,
                titel: _spiel.gewinnCent == 0 ? 'Gleichstand!' : 'Gewinn gemacht!',
                // Den Ergebnis-Satz spricht Kosmos Leiste ([_kundeTippen]) –
                // Blase und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _neu,
                abzeichen: _ergebnisAbzeichen(),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: die drei Schritte als Bilder – erledigt und der
  /// laufende in voller Farbe, kommende gedämpft.
  Widget _fortschritt() {
    final schritt = switch (_spiel.phase) {
      LimonadenPhase.intro => 0,
      LimonadenPhase.einkaufen => 0,
      LimonadenPhase.preis => 1,
      LimonadenPhase.verkaufen => 2,
      LimonadenPhase.geschafft || LimonadenPhase.nochmal => 3,
    };
    final bilder = [
      LimonadenstandScreen.krugBild,
      LimonadenstandScreen.becherBild,
      LimonadenstandScreen.kundenBilder.first,
    ];
    return Row(
      key: const Key('limo_schritte'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < bilder.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s4),
          _Bild(
            bilder[i],
            key: Key('limo_schritt_$i'),
            groesse: 32,
            gedaempft: i > schritt,
          ),
        ],
      ],
    );
  }

  /// Bild-Demo ohne Worte neben Kosmo: Krug → Becher → Münze („kauf Krüge,
  /// verkaufe Becher, Geld klingelt“).
  Widget _demo() => Row(
    key: const Key('limo_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      const _Bild(LimonadenstandScreen.krugBild, groesse: 48),
      const SymbolBild(Symbol.pfeilRechts, groesse: 24),
      const SizedBox(width: AppSpacing.s4),
      const _Bild(LimonadenstandScreen.becherBild, groesse: 40),
      const SymbolBild(Symbol.pfeilRechts, groesse: 24),
      const SizedBox(width: AppSpacing.s4),
      const MuenzReihe(cent: 100, groesse: 36, einEuroStuecke: true),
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
        width: LimonadenstandScreen.feldBreite,
        height: LimonadenstandScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _geldKarte(),
            _szene(),
            _kundenBereich(),
            _knoepfe(),
          ],
        ),
      ),
    ),
  );

  /// Die Geld-Karte: der Geldbeutel mit dem Restgeld (Startkapital minus
  /// Krüge – beim Kaufen wandern die Münzen heraus) und die Kasse mit den
  /// Einnahmen (füllt sich beim Verkaufen). Die Kasse bekommt den größeren
  /// Anteil: Sie nimmt bis zu neun Stücke auf (18 €), der Beutel höchstens
  /// vier (8 €) – mit der 40-sp-Ziffer daneben bleibt beides in voller Größe.
  Widget _geldKarte() => _karte(
    key: const Key('limo_geld_karte'),
    hoehe: LimonadenstandScreen.geldKarteHoehe,
    kind: Row(
      children: [
        const _Bild(
          LimonadenstandScreen.geldsackBild,
          key: Key('limo_geldsack'),
          groesse: 52,
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          flex: 6,
          child: Align(
            alignment: Alignment.centerLeft,
            child: MuenzReihe(
              key: const Key('limo_restgeld'),
              cent: _werte.startCent - _spiel.ausgabenCent,
              groesse: LimonadenstandScreen.muenzGroesse,
              mitZiffer: _mitZiffer,
              einEuroStuecke: _einEuroStuecke,
              zifferStil: AppText.zahl,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        const SymbolBild(Symbol.kasse, key: Key('limo_kasse'), groesse: 40),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          flex: 7,
          child: Align(
            alignment: Alignment.centerLeft,
            child: MuenzReihe(
              key: const Key('limo_einnahmen'),
              cent: _spiel.einnahmenCent,
              groesse: LimonadenstandScreen.muenzGroesse,
              mitZiffer: _mitZiffer,
              einEuroStuecke: _einEuroStuecke,
              zifferStil: AppText.zahl,
            ),
          ),
        ),
      ],
    ),
  );

  /// Steht das Ergebnis der Runde (Gewinn, Gleichstand, Verlust)?
  bool get _amErgebnis =>
      _spiel.phase == LimonadenPhase.geschafft ||
      _spiel.phase == LimonadenPhase.nochmal;

  /// Die Szene: Krug-Karte (Einkaufen) und Becher-Karte (Vorrat bzw. Preis);
  /// im Ergebnis nimmt die Ergebnis-Karte den Platz der Krug-Karte ein (die
  /// Krüge stehen darauf mit den Ausgaben) – die Becher-Karte bleibt, damit
  /// das Kind den verkauften Vorrat weiter sieht.
  Widget _szene() => SizedBox(
    width: LimonadenstandScreen.feldBreite,
    height: LimonadenstandScreen.szeneHoehe,
    child: Row(
      children: [
        Expanded(child: _amErgebnis ? _ergebnisKarte() : _krugKarte()),
        const SizedBox(width: AppSpacing.s16),
        Expanded(child: _becherKarte()),
      ],
    ),
  );

  /// Die Krug-Karte: Krug mit Preis, darunter Minus / die gekauften Krüge /
  /// Plus – die Knöpfe sind nur beim Einkaufen frei.
  Widget _krugKarte() {
    final frei = _spiel.amEinkaufen;
    return _karte(
      key: const Key('limo_krug_karte'),
      kind: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Bild(
                LimonadenstandScreen.krugBild,
                key: Key('limo_krug_bild'),
                groesse: LimonadenstandScreen.krugGroesse,
              ),
              const SizedBox(width: AppSpacing.s12),
              MuenzReihe(
                key: const Key('limo_krug_preis'),
                cent: _werte.krugCent,
                groesse: LimonadenstandScreen.muenzGroesse,
                mitZiffer: _mitZiffer,
                einEuroStuecke: _einEuroStuecke,
                zifferStil: AppText.zahl,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RunderKnopf(
                key: const Key('limo_krug_minus'),
                bild: LimonadenstandScreen.minusBild,
                aktiv: _spiel.kannKrugMinus,
                onTap: _krugMinus,
              ),
              const SizedBox(width: AppSpacing.s8),
              _krugReihe(frei),
              const SizedBox(width: AppSpacing.s8),
              _RunderKnopf(
                key: const Key('limo_krug_plus'),
                bild: LimonadenstandScreen.plusBild,
                aktiv: _spiel.kannKrugPlus,
                onTap: _krugPlus,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Die Reihe der gekauften Krüge als kleine Bilder (ohne Lesen zählbar);
  /// der aktuell gewählte (letzte) tritt beim Einkaufen mit hellem Rand
  /// heraus.
  Widget _krugReihe(bool frei) => Row(
    key: const Key('limo_kruege'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.kruege; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        _Bild(
          LimonadenstandScreen.krugBild,
          key: Key('limo_krug_$i'),
          groesse: LimonadenstandScreen.krugReiheGroesse,
          hell: frei && i == _spiel.kruege - 1,
        ),
      ],
    ],
  );

  /// Die Becher-Karte: beim Einkaufen und im Verkauf der Vorrat als
  /// Becher-Reihe (im Verkauf die verkauften gedämpft dahinter), beim Preis
  /// festlegen der Becher mit seinen Münzen und Plus/Minus daneben über dem
  /// kleinen Vorrat; ab Stufe 3 steht die Ziffer (40 sp) unter Becher und
  /// Münzen – zwischen den Knöpfen, die sie verändern.
  Widget _becherKarte() {
    final Widget inhalt;
    if (_spiel.amPreisFestlegen) {
      inhalt = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _becherReihe(
            voll: _spiel.becherUebrig,
            verkauft: 0,
            groesse: LimonadenstandScreen.preisVorratBecherGroesse,
            jeZeile: LimonadenstandScreen.preisVorratJeZeile,
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RunderKnopf(
                key: const Key('limo_preis_minus'),
                bild: LimonadenstandScreen.minusBild,
                aktiv: _spiel.kannPreisMinus,
                onTap: _preisMinus,
              ),
              const SizedBox(width: AppSpacing.s8),
              // Die Preis-Gruppe (Becher, Münzen, Ziffer) bekommt den Platz
              // zwischen den Knöpfen als Obergrenze ([Flexible]): Ab Stufe 3
              // (höchstens zwei Stücke, 84 dp) steht die Reihe in voller Größe,
              // die drei 1-€-Stücke der Stufe 2 (3 €) verkleinern sich auf ihn.
              Flexible(
                child: Column(
                  key: const Key('limo_becher_preis'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _Bild(
                          LimonadenstandScreen.becherBild,
                          key: Key('limo_becher_preis_bild'),
                          groesse: LimonadenstandScreen.becherGroesse,
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Flexible(
                          child: MuenzReihe(
                            cent: _spiel.preisCent,
                            groesse: LimonadenstandScreen.preisMuenzGroesse,
                            einEuroStuecke: _einEuroStuecke,
                            halbeMuenze: true,
                          ),
                        ),
                      ],
                    ),
                    if (_mitZiffer) ...[
                      const SizedBox(height: LimonadenstandScreen.zifferAbstand),
                      _ziffer(_spiel.preisCent),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              _RunderKnopf(
                key: const Key('limo_preis_plus'),
                bild: LimonadenstandScreen.plusBild,
                aktiv: _spiel.kannPreisPlus,
                onTap: _preisPlus,
              ),
            ],
          ),
        ],
      );
    } else {
      inhalt = _becherReihe(
        voll: _spiel.becherUebrig,
        verkauft: _spiel.verkauft,
        groesse: LimonadenstandScreen.vorratBecherGroesse,
        jeZeile: LimonadenstandScreen.vorratJeZeile,
      );
    }
    return _karte(key: const Key('limo_becher_karte'), kind: inhalt);
  }

  /// Der Becher-Vorrat als umbrechende Reihe: [voll] volle Becher, dahinter
  /// [verkauft] gedämpfte (schon verkaufte) – ohne Becher ein leerer Stern.
  Widget _becherReihe({
    required int voll,
    required int verkauft,
    required double groesse,
    required int jeZeile,
  }) {
    final gesamt = voll + verkauft;
    if (gesamt == 0) {
      return const SymbolBild(
        Symbol.sternLeer,
        key: Key('limo_becher_vorrat'),
        groesse: 36,
      );
    }
    return ConstrainedBox(
      key: const Key('limo_becher_vorrat'),
      constraints: BoxConstraints(
        maxWidth: jeZeile * groesse + (jeZeile - 1) * AppSpacing.s4,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpacing.s4,
        runSpacing: AppSpacing.s4,
        children: [
          for (var i = 0; i < gesamt; i++)
            _Bild(
              LimonadenstandScreen.becherBild,
              key: Key('limo_becher_$i'),
              groesse: groesse,
              gedaempft: i >= voll,
            ),
        ],
      ),
    );
  }

  /// Die Kunden-Reihe in jeder Phase – auch im Ergebnis: Jeder Kunde zeigt
  /// dann, wie er gegangen ist (Haken, rotes X, leerer Becher), keiner lässt
  /// sich mehr antippen. So bleibt die Schlange bis „Nochmal“ (dieselbe
  /// Schlange, neuer Plan) oder „Weiter“ sichtbar.
  Widget _kundenBereich() => SizedBox(
    width: LimonadenstandScreen.feldBreite,
    height: LimonadenstandScreen.kundenHoehe,
    child: _kundenReihe(),
  );

  Widget _kundenReihe() => Row(
    key: const Key('limo_kunden'),
    children: [
      for (var i = 0; i < _spiel.kunden.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s8),
        Expanded(child: _kundenKarte(i)),
      ],
    ],
  );

  /// Ein Kunde: Bild, darüber im Verkauf das Ausgangs-Symbol des bedienten
  /// Kunden (Haken, rotes X, leerer Becher) und beim Kunden an der Reihe die
  /// Tipphand; darunter sein Geld als Münz-Reihe, ab Stufe 3 mit der Ziffer
  /// darunter – allein auf die Kartenbreite verkleinert ([FittedBox]), die
  /// Münzen bleiben zählbar. Beim Preis festlegen leuchtet der Kunde, der den
  /// Becher bezahlen kann; nur der Kunde an der Reihe ist treffbar.
  Widget _kundenKarte(int i) {
    final kunde = _spiel.kunden[i];
    final ausgang = _spiel.ausgang(i);
    final dran =
        _spiel.phase == LimonadenPhase.verkaufen && i == _spiel.bedient;
    final leuchtet = _spiel.amPreisFestlegen && _spiel.kannBezahlen(kunde);
    final gedampft =
        ausgang != null || (_spiel.amPreisFestlegen && !leuchtet);
    final kachel = _karte(
      key: Key('limo_kunde_$i'),
      hell: dran || leuchtet,
      kind: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: LimonadenstandScreen.kundenBildGroesse,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _Bild(
                      LimonadenstandScreen.kundenBilder[kunde.bild],
                      key: Key('limo_kunde_bild_$i'),
                      groesse: LimonadenstandScreen.kundenBildGroesse,
                    ),
                  ),
                ),
                if (ausgang != null)
                  Center(child: _ausgangSymbol(ausgang, i)),
                if (dran)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: SymbolBild(Symbol.tippen, groesse: 28),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Column(
            key: Key('limo_kunde_geld_$i'),
            mainAxisSize: MainAxisSize.min,
            children: [
              MuenzReihe(
                cent: kunde.geldCent,
                groesse: LimonadenstandScreen.kundenMuenzGroesse,
                einEuroStuecke: _einEuroStuecke,
                halbeMuenze: true,
              ),
              if (_mitZiffer) ...[
                const SizedBox(
                  height: LimonadenstandScreen.kundenZifferAbstand,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _ziffer(kunde.geldCent),
                ),
              ],
            ],
          ),
        ],
      ),
    );
    final optisch = Opacity(
      opacity: gedampft ? LimonadenstandScreen.gedaempftOpazitaet : 1,
      child: kachel,
    );
    if (!dran) {
      return KeyedSubtree(
        key: Key('limo_kunde_fläche_$i'),
        child: IgnorePointer(child: optisch),
      );
    }
    return GestureDetector(
      key: Key('limo_kunde_fläche_$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _kundeTippen(i),
      child: optisch,
    );
  }

  /// Das Symbol, wie ein Kunde gegangen ist: Haken (kauft), rotes X (zu
  /// teuer), leerer Becher (ausverkauft).
  Widget _ausgangSymbol(KundenAusgang ausgang, int i) {
    final Widget inhalt = switch (ausgang) {
      KundenAusgang.kauft => const SymbolBild(Symbol.haken, groesse: 40),
      KundenAusgang.zuTeuer => const _Bild(LimonadenstandScreen.xRotBild, groesse: 48),
      KundenAusgang.ausverkauft => const _Bild(
        LimonadenstandScreen.becherLeerBild,
        groesse: 48,
      ),
    };
    return Container(
      key: Key('limo_kunde_ausgang_$i'),
      width: LimonadenstandScreen.ausgangGroesse,
      height: LimonadenstandScreen.ausgangGroesse,
      decoration: const BoxDecoration(
        color: AppColors.karte,
        shape: BoxShape.circle,
      ),
      child: Center(child: inhalt),
    );
  }

  /// Die Ergebnis-Karte (Platz der Krug-Karte): oben das Ergebnis-Bild
  /// (Gewinn, Gleichstand oder Verlust) mit dem Gewinn bzw. Verlust als große
  /// Münz-Reihe – ab Stufe 3 die Ziffer darunter (40 sp) –, darunter die
  /// Rechnung als Bilder: die Krüge (Ausgaben) und die Kasse (Einnahmen) mit
  /// ihren Münz-Reihen und der Ziffer daneben. Ohne Lesen: mehr Münzen in der
  /// Kasse als an den Krügen heißt Gewinn. Lange Reihen verkleinern sich,
  /// statt überzulaufen.
  Widget _ergebnisKarte() => _karte(
    key: const Key('limo_ergebnis'),
    kind: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Bild(
              _ergebnisBild,
              key: const Key('limo_ergebnis_bild'),
              groesse: LimonadenstandScreen.ergebnisBildGroesse,
            ),
            const SizedBox(width: AppSpacing.s12),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  key: const Key('limo_ergebnis_betrag'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MuenzReihe(
                      cent: _spiel.gewinnCent.abs(),
                      groesse: LimonadenstandScreen.ergebnisMuenzGroesse,
                      einEuroStuecke: _einEuroStuecke,
                    ),
                    if (_mitZiffer) ...[
                      const SizedBox(
                        height: LimonadenstandScreen.zifferAbstand,
                      ),
                      _ziffer(_spiel.gewinnCent.abs()),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _Bild(LimonadenstandScreen.krugBild, groesse: 36),
            const SizedBox(width: AppSpacing.s4),
            Flexible(
              child: MuenzReihe(
                key: const Key('limo_ergebnis_ausgaben'),
                cent: _spiel.ausgabenCent,
                groesse: LimonadenstandScreen.kundenMuenzGroesse,
                mitZiffer: _mitZiffer,
                einEuroStuecke: _einEuroStuecke,
                zifferStil: AppText.zahl,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SymbolBild(Symbol.kasse, groesse: 28),
            const SizedBox(width: AppSpacing.s4),
            Flexible(
              child: MuenzReihe(
                key: const Key('limo_ergebnis_einnahmen'),
                cent: _spiel.einnahmenCent,
                groesse: LimonadenstandScreen.kundenMuenzGroesse,
                mitZiffer: _mitZiffer,
                einEuroStuecke: _einEuroStuecke,
                zifferStil: AppText.zahl,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  String get _ergebnisBild {
    if (_spiel.verlust) return LimonadenstandScreen.verlustBild;
    if (_spiel.gewinnCent == 0) return LimonadenstandScreen.gleichstandBild;
    return LimonadenstandScreen.gewinnBild;
  }

  /// Die Ziffer eines Betrags ab Stufe 3 (40 sp, [AppText.zahl]) – wie in der
  /// Wunschliste unter den Münzen: [MuenzReihe.kurz] mit dem Schlüssel der
  /// Ziffer, nur wo die Reihe sie nicht selbst daneben setzt.
  Widget _ziffer(int cent) => Text(
    key: const Key('muenz_reihe_ziffer'),
    MuenzReihe.kurz(cent),
    style: AppText.zahl,
  );

  /// Das Abzeichen der Belohnung: Ergebnis-Bild und Gewinn als Münz-Reihe –
  /// der Gewinn ist auch in der Feier ohne Lesen erkennbar. Ein langer
  /// Gewinn mit 40-sp-Ziffer verkleinert sich als Ganzes, statt die Karte
  /// der Belohnung zu sprengen.
  Widget _ergebnisAbzeichen() => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      key: const Key('limo_abzeichen'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _Bild(
          _ergebnisBild,
          key: const Key('limo_abzeichen_bild'),
          groesse: 64,
        ),
        const SizedBox(width: AppSpacing.s8),
        MuenzReihe(
          key: const Key('limo_abzeichen_betrag'),
          cent: _spiel.gewinnCent.abs(),
          groesse: 40,
          mitZiffer: _mitZiffer,
          einEuroStuecke: _einEuroStuecke,
          zifferStil: AppText.zahl,
        ),
      ],
    ),
  );

  /// Die Knopf-Zeile: „Los!“ im Intro, „Weiter“ beim Einkauf, „Verkaufen!“
  /// bei der Preiswahl, „Nochmal“ nach dem Verlust; sonst leer, die Zeile
  /// hält ihre Höhe, damit nichts springt. In der Feier deckt die Belohnung
  /// das Feld.
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      LimonadenPhase.intro => PrimaryCtaButton(
        key: const Key('limo_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: LimonadenstandScreen.knopfHoehe,
        onTap: _los,
      ),
      LimonadenPhase.einkaufen => PrimaryCtaButton(
        key: const Key('limo_weiter_preis'),
        label: 'Preis festlegen',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: LimonadenstandScreen.knopfHoehe,
        onTap: _weiter,
      ),
      LimonadenPhase.preis => PrimaryCtaButton(
        key: const Key('limo_weiter_verkaufen'),
        label: 'Verkaufen!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: LimonadenstandScreen.knopfHoehe,
        onTap: _weiter,
      ),
      LimonadenPhase.nochmal => PrimaryCtaButton(
        key: const Key('limo_nochmal'),
        label: 'Nochmal',
        symbol: Symbol.nochmal,
        symbolFarbe: AppColors.aktionText,
        vollerBreite: true,
        hoehe: LimonadenstandScreen.knopfHoehe,
        onTap: _nochmal,
      ),
      LimonadenPhase.verkaufen || LimonadenPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('limo_knoepfe'),
      height: LimonadenstandScreen.knopfHoehe,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }

  /// Die Fläche einer Karte: Glas-Karte mit [kind] mittig; [hell] → heller
  /// Rand (der Kunde an der Reihe bzw. die zahlenden Kunden).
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

/// Ein runder Knopf mit einem Bild (Plus/Minus), [knopfGroesse] groß. Ist er
/// nicht [aktiv], ist er gedämpft und nicht treffbar.
class _RunderKnopf extends StatelessWidget {
  const _RunderKnopf({
    super.key,
    required this.bild,
    required this.aktiv,
    required this.onTap,
  });

  final String bild;
  final bool aktiv;
  final VoidCallback onTap;

  static const double _groesse = LimonadenstandScreen.knopfGroesse;

  @override
  Widget build(BuildContext context) {
    final knopf = SizedBox.square(
      dimension: _groesse,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.karte,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.glassRand, width: 1),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Center(
            child: Opacity(
              opacity: aktiv ? 1 : LimonadenstandScreen.gesperrtOpazitaet,
              child: _Bild(bild, groesse: _groesse - AppSpacing.s8),
            ),
          ),
        ),
      ),
    );
    if (!aktiv) return IgnorePointer(child: knopf);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: knopf,
    );
  }
}

/// Ein Bild aus `assets/images/` in der Kantenlänge [groesse]; [gedaempft] →
/// 35 % Deckkraft, [hell] → heller Rand (das zuletzt gewählte Stück).
class _Bild extends StatelessWidget {
  const _Bild(
    this.pfad, {
    super.key,
    required this.groesse,
    this.gedaempft = false,
    this.hell = false,
  });

  final String pfad;
  final double groesse;
  final bool gedaempft;
  final bool hell;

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
      child: hell
          ? Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.primaerHell, width: 3),
                ),
              ),
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: bild,
            )
          : gedaempft
          ? Opacity(
              opacity: SymbolBild.platzhalterOpazitaet,
              child: bild,
            )
          : bild,
    );
  }
}
