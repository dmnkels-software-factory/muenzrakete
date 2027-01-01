import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/angebots_detektiv_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt4_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/entscheid_knopf.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/muenz_reihe.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';

/// Ort „Angebots-Detektiv“ auf dem Schnäppchen-Stern (Issue „Sechs neue
/// Welten mit 18 Minispielen“, AP9): Die Kachel öffnet direkt das Spiel
/// ([AngebotsDetektivScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt.
/// Seit AP9 löst der Ort den Platzhalter `AngebotsDetektivNochZuOrt` ab
/// (gleiche ID); die Liste der drei Schnäppchen-Stern-Orte liegt in
/// `schnaepchenstern_orte.dart`.
class AngebotsDetektivOrt extends Place {
  const AngebotsDetektivOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`angebotsDetektiv`), im
  /// Spielstand (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_angebotsDetektiv`).
  static const String idWert = 'angebotsDetektiv';

  /// Bild-Dateien (tools/gen_welt4_bilder.dart): Lupe und Prozent-Symbol der
  /// Kachel und des Spiels, die Urteils-Knöpfe und der Stempel.
  static const String lupeBild = 'assets/images/lupe.png';
  static const String prozentBild = 'assets/images/prozent.png';
  static const String billigBild = 'assets/images/detektiv_billig.png';
  static const String schwindelBild = 'assets/images/detektiv_schwindel.png';
  static const String stempelBild = 'assets/images/detektiv_stempel.png';

  /// Schlüssel der Münz-Reihe des Normalpreises (für Tests und Layout-
  /// Prüfungen) – in jedem Fall genau einmal.
  static const Key normalpreisReihe = Key('detektiv_normalpreis_muenzen');

  /// Schlüssel der Münz-Reihe des Angebotspreises (hinter dem Prozent-Schild).
  static const Key angebotspreisReihe = Key('detektiv_angebotspreis_muenzen');

  @override
  String get id => idWert;

  @override
  String get name => 'Angebots-Detektiv';

  @override
  String get unterzeile => 'Ist das wirklich billiger?';

  /// Die Lupe über dem Prozent-Symbol – ohne Lesen erkennbar, um was es
  /// geht („Untersuche das Angebot!“).
  @override
  Widget get pictogram => const Row(
    key: Key('angebotsDetektiv_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(AngebotsDetektivOrt.lupeBild, key: Key('angebotsDetektiv_lupe'), groesse: 88),
      SizedBox(width: AppSpacing.s4),
      _Bild(AngebotsDetektivOrt.prozentBild, key: Key('angebotsDetektiv_prozent'), groesse: 64),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const AngebotsDetektivScreen();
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

/// Minispiel „Angebots-Detektiv“ (AP9, Akzeptanzkriterium 1): Kosmo erklärt
/// den Fall („Ist das Angebot wirklich billiger? Vergleich die Münzen! …“).
/// Ein Sonderangebot steht da: die Ware mit ihrem **normalen Preis** als
/// Münz-Reihe auf einer Glas-Karte (mit dem Laden-Symbol) und daneben das
/// rote **Prozent-Schild** mit dem Angebotspreis als Münz-Reihe. Das Kind
/// rechnet nicht und liest nicht – es vergleicht die beiden Münz-Reihen und
/// urteilt mit einem der beiden Knöpfe: „Billiger!“ (Lupe mit Haken; die
/// Antwort auf Kosmos Frage „Ist das Angebot wirklich billiger?“ – kurz
/// genug für eine Zeile auf dem Fire HD 10) oder „Schwindel!“ (rotes X).
/// Richtig → der Detektiv-Stempel
/// springt zwischen den Karten auf, Kosmo lobt (je nach Art des Angebots),
/// „Weiter!“ bringt den nächsten Fall (letzter: „Fertig!“). Falsch → der
/// Knopf wackelt, beide Preis-Karten bekommen eine goldene Kante (Aufklärung
/// per Münzvergleich), Kosmo ruft zum Zählen auf – ein Fehlversuch ohne
/// Vorwurf, und das Kind versucht es noch einmal. Nach dem letzten Fall
/// feiert die Belohnung den Ort (Sterne über die Fehlversuche, Fortschritt,
/// Freischaltung des Fleißsterns und Raketenteil über den bestehenden
/// Mechanismus). „Nochmal“ legt neue Fälle auf.
///
/// Alles ohne Lesen: Ware als Bild, Preise als Münz-Reihen (50 ct als halbe
/// Münze, damit der feinste Fall der Stufe 3 „mehr Münze“ bleibt; ab
/// Altersstufe 3 zusätzlich als Ziffer), das Angebot am roten Schild mit
/// Prozent-Symbol erkennbar, der Normalpreis am Laden-Symbol, Fortschritt als
/// Stern-Reihe über den Waren der Fälle, die Knöpfe mit Bild neben dem Wort;
/// Kosmo erklärt jeden Schritt per Sprachausgabe ([KosmoTexte.detektiv…]).
/// Zahl der Fälle, Preise und Unterschiede richten sich nach der Altersstufe
/// ([AngebotsDetektivWerte]: 3 / 4 / 5 Fälle, Preise 1–5 / 1–10 / 1–20 €,
/// Vorteil ab 1 / 1 / 0,50 €, Aufschlag bis 1 / 2 / 5 €); jedes Spiel hat
/// mindestens ein echtes Angebot und einen Schwindel.
///
/// Aufbau im [MinigameRahmen] (wie Zwei Läden und Packung): Kopfzeile mit
/// Zurück-Kreis (zur Spielwelt) und dem Fortschritt als Stern-Reihe;
/// Spielfeld in fester Größe (688 × 576 dp, auf kleineren Flächen
/// maßstäblich verkleinert) mit der Fälle-Reihe (ein Fach je Fall: gelöst mit
/// Stern, der laufende hell), dem Fall (Normalpreis-Karte, Urteils-Spalte mit
/// Lupe bzw. Stempel, Prozent-Schild), der Urteils-Zeile (zwei Knöpfe 64 dp
/// hoch) und der Knopf-Zeile („Los!“ / „Weiter!“, 64 dp hoch); Kosmo in der
/// reservierten Fläche mit der Bild-Demo (Prozent → Angebot 2 € → normal
/// 3 € → Lupe mit Haken).
///
/// Schlüssel (für Tests): `ort_screen_angebotsDetektiv`, `detektiv_los`,
/// `detektiv_weiter`, `detektiv_knoepfe`, `detektiv_fortschritt_$i`,
/// `detektiv_faelle` (Reihe), `detektiv_fall_$i` (Fach),
/// `detektiv_fall_bild_$i`, `detektiv_fall_stern_$i`, `detektiv_fall`
/// (Bereich des laufenden Falls), `detektiv_ware` (Bild der Ware),
/// `detektiv_normalpreis` (Karte mit [AngebotsDetektivOrt.normalpreisReihe]
/// in der inneren Karte `detektiv_normalpreis_karte`), `detektiv_urteil`
/// (Spalte zwischen den Karten: Lupe, nach dem Urteil
/// `detektiv_stempel`), `detektiv_schild` (Karte),
/// `detektiv_schild_prozent` (Prozent-Symbol),
/// `detektiv_angebotspreis_karte` (innere Karte mit
/// [AngebotsDetektivOrt.angebotspreisReihe]), `detektiv_wahlen` (Zeile),
/// `detektiv_wahl_billig` / `detektiv_wahl_schwindel` (Tippfläche; im Spiel
/// ein [EntscheidKnopf], sonst eine KeyedSubtree), `detektiv_demo`,
/// `detektiv_abzeichen`.
class AngebotsDetektivScreen extends StatefulWidget {
  const AngebotsDetektivScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie Zwei Läden und
  /// Packung): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Fälle-Reihe (dp).
  static const double faelleReiheHoehe = 88;

  /// Höhe des Fall-Bereichs (dp) – die beiden Karten und die Urteils-Spalte.
  static const double fallHoehe = 280;

  /// Breite der Urteils-Spalte zwischen den Karten (dp).
  static const double urteilBreite = 112;

  /// Höhe der Urteils-Zeile (dp) – die beiden Knöpfe.
  static const double wahlHoehe = AppTouch.ziehObjekt;

  /// Größe der Ware auf der Normalpreis-Karte (dp).
  static const double wareGroesse = 80;

  /// Größe des Prozent-Symbols auf dem Schild (dp).
  static const double prozentGroesse = 72;

  /// Größe des Laden-Symbols über der Ware (dp).
  static const double ladenGroesse = 32;

  /// Größe der Münzen der Preise (dp); Preise in den Stufen 1–2 mit
  /// höchstens fünf Stücken je Zeile.
  static const double muenzGroesse = 32;
  static const int muenzenProZeile = 5;

  /// Größe des Waren-Bilds in der Fälle-Reihe (dp).
  static const double wareKlein = 56;

  /// Größe der Lupe in der Urteils-Spalte vor dem Urteil (dp).
  static const double lupeGroesse = 64;

  /// Größe des Stempels nach dem richtigen Urteil (dp).
  static const double stempelGroesse = 96;

  /// Größe des Bilds in den Urteils-Knöpfen (dp).
  static const double wahlBildGroesse = 44;

  /// Zufall für Waren, Preise und die Art der Angebote; `null` → der Zufall
  /// der App. Tests geben einen Seed.
  final Random? random;

  @override
  State<AngebotsDetektivScreen> createState() => _AngebotsDetektivScreenState();
}

class _AngebotsDetektivScreenState extends State<AngebotsDetektivScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final AngebotsDetektivZustand _spiel;

  bool _gestartet = false;

  /// Zeigt die Preise zusätzlich als Ziffer (ab Altersstufe 3) und stückelt
  /// die Stufen 1–2 in 1-€-Stücke (Tabelle 1: gezählt, nicht gerechnet).
  late bool _mitZiffer;
  late bool _einEuroStuecke;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.detektivAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs und die Wahl, deren Knopf wackelt
  /// ([Wackler]); ein richtiges Urteil bringt beides zurück.
  int _wackelNr = 0;
  DetektivWahl? _wackelWahl;

  /// Nummer des letzten Moments, in dem der Stempel aufsprang (endliche
  /// Pop-Animation, je Fall neu).
  int _stempelNr = 0;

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
    _spiel = AngebotsDetektivZustand(
      werte: AngebotsDetektivRegeln.fuer(profil.stufe),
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

  /// Alle Fälle geschafft: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: AngebotsDetektivScreen.belohnungXp,
        centGewinn: AngebotsDetektivScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.schnaepchenStern,
        ort: AngebotsDetektivOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind urteilt: Stimmt die Wahl mit der Art des Angebots überein,
  /// springt der Stempel auf und Kosmo lobt (unterschieden nach echtem
  /// Angebot und Schwindel); sonst wackelt der Knopf, beide Preis-Karten
  /// werden hervorgehoben und Kosmo ruft zum Zählen auf.
  void _urteilen(DetektivWahl wahl) {
    switch (_spiel.urteilen(wahl)) {
      case AngebotsDetektivErgebnis.geschlossen:
        return;
      case AngebotsDetektivErgebnis.richtig:
        _sound?.play(SoundEffekt.muenze);
        setState(() {
          _wackelNr = 0;
          _wackelWahl = null;
          _stempelNr++;
        });
        _sag(
          _spiel.fall.wirklichBilliger
              ? KosmoTexte.detektivRichtigBillig
              : KosmoTexte.detektivRichtigSchwindel,
        );
      case AngebotsDetektivErgebnis.falsch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _wackelWahl = wahl;
        });
        _sag(KosmoTexte.detektivFalsch);
    }
  }

  /// „Weiter“ nach einem richtigen Urteil: der nächste Fall (Kosmo schweigt,
  /// die Bilder wechseln) oder nach dem letzten die Feier.
  void _weiter() {
    switch (_spiel.weiter()) {
      case AngebotsDetektivWeiterErgebnis.geschlossen:
        return;
      case AngebotsDetektivWeiterErgebnis.naechster:
        _sound?.play(SoundEffekt.klick);
      case AngebotsDetektivWeiterErgebnis.geschafft:
        _sound?.play(SoundEffekt.erfolg);
        _belohnen();
        _sag(KosmoTexte.detektivFertig);
    }
  }

  /// „Nochmal“ – aus der Belohnung: neue Fälle, gleich im Spiel; die
  /// Sitzungs-Merker der Oberfläche stehen wieder am Anfang, Kosmo sagt die
  /// Regel.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != AngebotsDetektivPhase.geschafft) return;
    setState(() {
      _belohnt = false;
      _wackelNr = 0;
      _wackelWahl = null;
      _stempelNr = 0;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.detektivAnleitung);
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
        screenKey: const Key('ort_screen_angebotsDetektiv'),
        titel: 'Angebots-Detektiv',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == AngebotsDetektivPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: AngebotsDetektivScreen.belohnungXp,
                centGewinn: AngebotsDetektivScreen.belohnungCent,
                titel: 'Detektiv-Ehre!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_weiter]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const _Bild(
                  AngebotsDetektivOrt.stempelBild,
                  key: Key('detektiv_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: je Fall ein Stern – gelöste voll, offene leer
  /// (ohne Lesen zählbar).
  Widget _fortschritt() => Row(
    key: const Key('detektiv_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.faelle.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          _spiel.istGeloest(i) ? Symbol.stern : Symbol.sternLeer,
          key: Key('detektiv_fortschritt_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: das Prozent-Schild → der Angebotspreis
  /// (zwei Münzen) → der normale Preis (drei Münzen) → die Lupe mit Haken
  /// („wirklich billiger“). Die Münzen in zählbaren 1-€-Stücken mit der
  /// halben Münze ([MuenzReihe.halbeMuenze]) wie im Spiel.
  Widget _demo() => const Row(
    key: Key('detektiv_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(AngebotsDetektivOrt.prozentBild, groesse: 40),
      SymbolBild(Symbol.pfeilRechts, groesse: 24),
      SizedBox(width: AppSpacing.s4),
      MuenzReihe(cent: 200, groesse: 22, einEuroStuecke: true, halbeMuenze: true),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 24),
      SizedBox(width: AppSpacing.s4),
      MuenzReihe(cent: 300, groesse: 22, einEuroStuecke: true, halbeMuenze: true),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 24),
      SizedBox(width: AppSpacing.s4),
      _Bild(AngebotsDetektivOrt.billigBild, groesse: 40),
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
        width: AngebotsDetektivScreen.feldBreite,
        height: AngebotsDetektivScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_faelleReihe(), _fallBereich(), _wahlZeile(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Die Fälle-Reihe: je Fall ein Fach mit dem Waren-Bild – gelöste mit einem
  /// Stern, der laufende mit hellem Rand, kommende gedämpft.
  Widget _faelleReihe() => SizedBox(
    width: AngebotsDetektivScreen.feldBreite,
    height: AngebotsDetektivScreen.faelleReiheHoehe,
    child: Row(
      key: const Key('detektiv_faelle'),
      children: [
        for (var i = 0; i < _spiel.faelle.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s12),
          Expanded(child: _fallFach(i)),
        ],
      ],
    ),
  );

  Widget _fallFach(int i) {
    final fall = _spiel.faelle[i];
    final geloest = _spiel.istGeloest(i);
    final laufend =
        i == _spiel.index && _spiel.phase == AngebotsDetektivPhase.spielen;
    return _karte(
      key: Key('detektiv_fall_$i'),
      hoehe: AngebotsDetektivScreen.faelleReiheHoehe,
      hell: laufend,
      kind: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Opacity(
            opacity: i < _spiel.index || laufend
                ? 1
                : SymbolBild.platzhalterOpazitaet,
            child: _Bild(
              fall.ware.asset,
              key: Key('detektiv_fall_bild_$i'),
              groesse: AngebotsDetektivScreen.wareKlein,
            ),
          ),
          if (geloest) ...[
            const SizedBox(width: AppSpacing.s8),
            SymbolBild(
              Symbol.stern,
              key: Key('detektiv_fall_stern_$i'),
              groesse: 40,
            ),
          ],
        ],
      ),
    );
  }

  /// Der laufende Fall: links die Normalpreis-Karte (Laden-Symbol, Ware,
  /// Münz-Reihe), in der Mitte die Urteils-Spalte (Lupe, nach dem Urteil der
  /// Stempel), rechts das rote Prozent-Schild mit dem Angebotspreis.
  Widget _fallBereich() => SizedBox(
    width: AngebotsDetektivScreen.feldBreite,
    height: AngebotsDetektivScreen.fallHoehe,
    child: Row(
      key: const Key('detektiv_fall'),
      children: [
        Expanded(child: _normalpreisKarte()),
        SizedBox(
          width: AngebotsDetektivScreen.urteilBreite,
          child: Center(child: _urteilSpalte()),
        ),
        Expanded(child: _schildKarte()),
      ],
    ),
  );

  /// Nach einem Fehlversuch tragen beide Preis-Karten einen goldenen Rand –
  /// das Kind vergleicht die Münz-Reihen noch einmal (Entwurf: „Aufklärung
  /// per Münzvergleich“) –, bis das Urteil richtig ist.
  bool get _preiseHervorgehoben =>
      !_spiel.geloest &&
      _spiel.fehlerImFall > 0 &&
      _spiel.phase == AngebotsDetektivPhase.spielen;

  /// Die Normalpreis-Karte: das Laden-Symbol („so viel kostet es sonst“),
  /// die Ware und darunter der normale Preis als Münz-Reihe (Stufen 1–2 in
  /// 1-€-Stücken, je Zeile höchstens fünf; ab Stufe 3 die Standard-Stückelung
  /// mit Ziffer).
  Widget _normalpreisKarte() => _karte(
    key: const Key('detektiv_normalpreis'),
    hoehe: AngebotsDetektivScreen.fallHoehe,
    hell: _spiel.geloest,
    kind: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SymbolBild(Symbol.laden, groesse: AngebotsDetektivScreen.ladenGroesse),
        const SizedBox(height: AppSpacing.s8),
        _Bild(
          _spiel.fall.ware.asset,
          key: const Key('detektiv_ware'),
          groesse: AngebotsDetektivScreen.wareGroesse,
        ),
        const SizedBox(height: AppSpacing.s8),
        _karte(
          key: const Key('detektiv_normalpreis_karte'),
          dicht: true,
          rand: _preiseHervorgehoben ? AppColors.gold : null,
          kind: MuenzReihe(
            key: AngebotsDetektivOrt.normalpreisReihe,
            cent: _spiel.fall.normalpreis,
            groesse: AngebotsDetektivScreen.muenzGroesse,
            mitZiffer: _mitZiffer,
            einEuroStuecke: _einEuroStuecke,
            maxProZeile: _einEuroStuecke ? AngebotsDetektivScreen.muenzenProZeile : null,
            halbeMuenze: true,
            zifferStil: AppText.zahl,
          ),
        ),
      ],
    ),
  );

  /// Die Urteils-Spalte zwischen den Karten: vor dem Urteil die Lupe (der
  /// Detektiv schaut hin), nach dem richtigen Urteil der Stempel, der
  /// aufspringt.
  Widget _urteilSpalte() {
    if (!_spiel.geloest) {
      return Opacity(
        opacity: 0.6,
        child: _Bild(
          AngebotsDetektivOrt.lupeBild,
          key: const Key('detektiv_lupe'),
          groesse: AngebotsDetektivScreen.lupeGroesse,
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(_stempelNr),
      tween: Tween(begin: 0.3, end: 1.0),
      duration: AppMotion.entry,
      curve: AppMotion.kurve,
      builder: (context, t, kind) => Transform.scale(scale: t, child: kind),
      child: _Bild(
        AngebotsDetektivOrt.stempelBild,
        key: const Key('detektiv_stempel'),
        groesse: AngebotsDetektivScreen.stempelGroesse,
      ),
    );
  }

  /// Das Sonderangebots-Schild: rote Karte mit dem Prozent-Symbol und dem
  /// Angebotspreis als Münz-Reihe in einer inneren Karte – nach einem
  /// Fehlversuch mit goldener Kante wie der Normalpreis.
  Widget _schildKarte() => _karte(
    key: const Key('detektiv_schild'),
    hoehe: AngebotsDetektivScreen.fallHoehe,
    farbe: AppColors.aktionText.withValues(alpha: 0.22),
    randFarbe: _spiel.geloest ? null : AppColors.aktionText,
    hell: _spiel.geloest,
    kind: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Bild(
          AngebotsDetektivOrt.prozentBild,
          key: const Key('detektiv_schild_prozent'),
          groesse: AngebotsDetektivScreen.prozentGroesse,
        ),
        const SizedBox(height: AppSpacing.s8),
        _karte(
          key: const Key('detektiv_angebotspreis_karte'),
          dicht: true,
          rand: _preiseHervorgehoben ? AppColors.gold : null,
          kind: MuenzReihe(
            key: AngebotsDetektivOrt.angebotspreisReihe,
            cent: _spiel.fall.angebotspreis,
            groesse: AngebotsDetektivScreen.muenzGroesse,
            mitZiffer: _mitZiffer,
            einEuroStuecke: _einEuroStuecke,
            maxProZeile: _einEuroStuecke ? AngebotsDetektivScreen.muenzenProZeile : null,
            halbeMuenze: true,
            zifferStil: AppText.zahl,
          ),
        ),
      ],
    ),
  );

  /// Die Urteils-Zeile: „Billiger!“ (Lupe mit Haken) und „Schwindel!“
  /// (rotes X) – im Spiel die Tippflächen; im Intro und nach dem Urteil
  /// nicht wählbar (gedämpft, die gewählte bleibt hell).
  ///
  /// Die Beschriftung ist absichtlich kurz: Im [EntscheidKnopf] steht das
  /// Wort in einer Zeile neben dem Bild, und auf dem Fire HD 10 (1280 × 800
  /// dp, halbe Spielfeldbreite je Knopf) wurde „Wirklich billiger!“ mit
  /// Ellipse abgeschnitten (Sichtprüfung zu PR #47). Den ganzen Satz sagt
  /// Kosmo ([KosmoTexte.detektivAnleitung]).
  Widget _wahlZeile() => SizedBox(
    width: AngebotsDetektivScreen.feldBreite,
    height: AngebotsDetektivScreen.wahlHoehe,
    child: Row(
      key: const Key('detektiv_wahlen'),
      children: [
        for (final (i, wahl) in DetektivWahl.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s16),
          Expanded(child: _wahlKnopf(wahl)),
        ],
      ],
    ),
  );

  Widget _wahlKnopf(DetektivWahl wahl) {
    final aktiv =
        _spiel.phase == AngebotsDetektivPhase.spielen && !_spiel.geloest;
    final gewaehlt = _spiel.geloest && _spiel.letzteWahl == wahl;
    final knopf = EntscheidKnopf(
      label: wahl == DetektivWahl.billiger ? 'Billiger!' : 'Schwindel!',
      bild: _Bild(
        wahl == DetektivWahl.billiger
            ? AngebotsDetektivOrt.billigBild
            : AngebotsDetektivOrt.schwindelBild,
        key: Key('detektiv_wahl_bild_${wahl.name}'),
        groesse: AngebotsDetektivScreen.wahlBildGroesse,
      ),
      onTap: () => _urteilen(wahl),
    );
    if (aktiv) {
      return Wackler(
        key: Key('detektiv_wahl_${wahl.name}'),
        nr: _wackelWahl == wahl ? _wackelNr : 0,
        child: knopf,
      );
    }
    return KeyedSubtree(
      key: Key('detektiv_wahl_${wahl.name}'),
      child: IgnorePointer(
        child: Opacity(
          opacity: _spiel.geloest && !gewaehlt ? 0.55 : 1,
          child: knopf,
        ),
      ),
    );
  }

  /// Die Knopf-Zeile: „Los!“ im Intro; im Spiel „Weiter!“ („Fertig!“ beim
  /// letzten Fall), sobald der Fall gelöst ist – sonst leer, die Zeile hält
  /// ihre Höhe, damit nichts springt. In der Feier deckt die Belohnung das
  /// Feld.
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      AngebotsDetektivPhase.intro => PrimaryCtaButton(
        key: const Key('detektiv_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: AppTouch.ziehObjekt,
        onTap: _los,
      ),
      AngebotsDetektivPhase.spielen => _spiel.geloest
          ? PrimaryCtaButton(
              key: const Key('detektiv_weiter'),
              label: _spiel.letzter ? 'Fertig!' : 'Weiter!',
              symbol: _spiel.letzter ? Symbol.haken : Symbol.pfeilRechtsAktion,
              vollerBreite: true,
              hoehe: AppTouch.ziehObjekt,
              onTap: _weiter,
            )
          : null,
      AngebotsDetektivPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('detektiv_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }

  /// Die Fläche einer Karte: Glas-Karte in [hoehe] mit [kind] mittig; [hell]
  /// → heller Rand (der laufende Fall, die Karten nach dem Urteil), [rand] →
  /// eigene Randfarbe (Hervorheben der Preise nach einem Fehlversuch),
  /// [farbe] → eigene Flächenfarbe (das rote Schild), [randFarbe] → Rand der
  /// Fläche, wenn sie nicht hell ist; [dicht] → kleiner Innenabstand
  /// (Preis-Karte).
  Widget _karte({
    Key? key,
    required Widget kind,
    double? hoehe,
    bool hell = false,
    Color? rand,
    Color? farbe,
    Color? randFarbe,
    bool dicht = false,
  }) => SizedBox(
    key: key,
    height: hoehe,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: farbe ?? AppColors.karte,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(
          BorderSide(
            color: rand ?? (hell ? AppColors.primaerHell : (randFarbe ?? AppColors.glassRand)),
            width: hell || rand != null || randFarbe != null ? 3 : 1,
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
