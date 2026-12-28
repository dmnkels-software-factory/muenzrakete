import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/fortschritt/fortschritt_regeln.dart';
import '../../../core/fortschritt/freischaltung_regeln.dart';
import '../../../core/rakete/raketen_regeln.dart';
import '../../../core/registry/modules.dart';
import '../../../core/registry/place_registry.dart';
import '../../../core/services/sound.dart';
import '../../../core/services/speech.dart';
import '../../../core/state/character.dart';
import '../../../core/state/game_state.dart';
import '../../../core/state/outfit.dart';
import '../../../core/welten/welt1_orte.dart';
import '../../../core/welten/welt_katalog.dart';
import '../../../core/welten/welt_id.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/area_tile.dart';
import '../../widgets/back_circle_button.dart';
import '../../widgets/charakter_anzeige.dart';
import '../../widgets/charakterbogen.dart';
import '../../widgets/companion.dart';
import '../../widgets/hud.dart';
import '../../widgets/levelup_feier.dart';
import '../../widgets/planeten_karte.dart';
import '../../widgets/raketen_ansicht.dart';
import '../../widgets/spiel_geruest.dart';
import '../../widgets/symbol_bild.dart';
import '../../widgets/welt_feier.dart';

/// Spielwelt-Übersicht (UI-Überholung AP1; ursprünglich AP3, AK8–AK10).
///
/// Layout nach den harten Regeln des Entwurfs: keine interaktiven Elemente in
/// `Stack`/`Positioned` (die einzige Ausnahme ist das modale Overlay der
/// Level-Feier, das Eingaben darunter blockiert), alles Interaktive ≥ 48×48 dp
/// (Zurück-Button als 56er-Kreis), scrollbar ohne Overflow bei 800×1280 und
/// 1920×1200 in Hoch- und Querformat, SafeArea über [ScreenScaffold].
///
/// Die Ortskacheln entstehen weiterhin vollständig aus der Registry
/// (`placeRegistry`): Die Übersicht kennt keine konkreten Orte, zusätzliche
/// Orte erscheinen ohne Änderung dieses Screens (AK10). Die Kopfzeile zeigt
/// links den Weg zurück zum Start, das HUD mit Sternen, Level, XP und Geld
/// (AK27) und rechts die eigene Figur als reine Anzeige neben dem
/// Garderoben-Knopf (AK29/AK30) – nur der Knopf öffnet die Garderobe (Issue
/// „Garderobe oben rechts“, Variante A). Ganz rechts steht der runde
/// Alter-Knopf ([_AlterKnopf], Key `kosmo_knopf`): Er zeigt das gespeicherte
/// Alter als Zahl statt einer Rakete (Issue „Alters-Dialog: ohne Auswahl
/// nicht schließbar“, AP2) und öffnet den Charakterbogen, in dem das Kind
/// sein Alter später ändert (Issue „Sechs neue Welten …“, AP3).
/// Kosmo (AP4) begrüßt das Kind unten mit Text und Sprachausgabe.
///
/// Planeten-Leiste (Issue „Sechs neue Welten …“, AP5, R2): Alle sieben
/// Planeten stehen in fester Reihenfolge da. Gesperrte sind sichtbar,
/// abgedunkelt und mit Schloss; tippt das Kind einen an, sagt Kosmo per
/// Sprachausgabe, was noch fehlt. Ein freier Planet wird ausgewählt und
/// zeigt seine Orte; einen neuen stellt Kosmo mit seinem Intro vor. Der
/// Gesperrt-Hinweis zählt mit dem Fortschritt mit: Nach einem geschafften
/// Ort sagt Kosmo die neue Zahl, ist der Planet inzwischen frei, die
/// Begrüßung der ausgewählten Welt – jeweils, sobald das Kind zurück in der
/// Spielwelt ist (siehe [_hinweisAktualisieren]).
///
/// Im kompakten Phone-Querformat (UI-Überholung 2, Teil 3) steht die Leiste
/// ebenfalls unter der Kopfzeile, als feste Reihe ohne Scrollen
/// ([_WeltKompaktInhalt]); Kosmos wechselnder Satz steht dort in der
/// Fußzeile ([SpielGeruestFusszeile]).
class WorldScreen extends StatefulWidget {
  const WorldScreen({super.key, this.sound, this.sprache});

  final SoundService? sound;

  /// Sprachausgabe für Kosmos Begrüßung; `null` → ServiceScope.
  final SpeechService? sprache;

  @override
  State<WorldScreen> createState() => _WorldScreenState();
}

class _WorldScreenState extends State<WorldScreen> {
  /// Die Welt, deren Orte im Raster stehen (Start: die bisherige Welt).
  WeltId _ausgewaehlt = WeltId.welt1;

  /// Was Kosmo gerade sagt: die Begrüßung, ein Welt-Intro oder der
  /// Gesperrt-Hinweis eines Planeten.
  String _kosmoText = KosmoTexte.welt;

  /// Der gesperrte Planet, auf den sich [_kosmoText] bezieht – `null`, wenn
  /// Kosmo eine Begrüßung oder ein Welt-Intro sagt. Nach jeder Änderung am
  /// Fortschritt wird der Hinweis für diesen Planeten aus dem Spielstand neu
  /// abgeleitet ([_hinweisAktualisieren]), damit in der Blase nie eine
  /// veraltete Zahl oder ein Sperr-Satz neben einem freien Planeten steht.
  WeltId? _hinweisWelt;

  /// Zählt die Tipps auf Planeten und die daraus abgeleiteten neuen Sätze:
  /// Jeder Tipp lässt Kosmo neu sprechen – auch wenn derselbe gesperrte
  /// Planet zweimal hintereinander tippt (der Text wäre derselbe, die Blase
  /// allein spräche nicht noch einmal).
  int _kosmoAnzeige = 0;

  Future<void> _zumStart(BuildContext context) async {
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      await nav.pushReplacementNamed(MrRoutes.start);
    }
  }

  void _ankleideOeffnen(BuildContext context) {
    widget.sound?.play(SoundEffekt.klick);
    Navigator.of(context).pushNamed(MrRoutes.ankleide);
  }

  /// Öffnet den Charakterbogen über den Alter-Knopf oben rechts (Issue „Sechs
  /// neue Welten …“, AP3, R6): Kosmo ruft zum Ändern des Alters auf; die Zahl,
  /// die das Kind tippt, speichert der Spielstand sofort. Steht noch kein
  /// Alter im Stand (regulär fragt es der Start ab), fragt der Bogen wie beim
  /// ersten Mal.
  void _charakterbogenOeffnen(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    if (stand == null) return;
    widget.sound?.play(SoundEffekt.klick);
    zeigeCharakterbogen(context, stand);
  }

  void _ortOeffnen(BuildContext context, Place ort) {
    widget.sound?.play(SoundEffekt.klick);
    Navigator.of(context).pushNamed(MrRoutes.ort(ort.id));
  }

  /// Ein Planet wurde angetippt (AP5, R2): Ist er gesperrt, sagt Kosmo
  /// kindgerecht, was noch fehlt (Annahme A5), und die Welt bleibt, die
  /// ausgewählt war. Ist er frei, wird er ausgewählt und Kosmo begrüßt zur
  /// Welt (bisherige Welt: [KosmoTexte.welt], neue: ihr Intro).
  void _planetAngetippt(WeltId welt) {
    final stand = ZustandScope.maybeOf(context);
    widget.sound?.play(SoundEffekt.klick);
    final grund = FreischaltungsRegeln.gesperrtGrund(stand, welt);
    setState(() {
      _kosmoAnzeige++;
      _hinweisWelt = grund == null ? null : welt;
      if (grund != null) {
        _kosmoText = KosmoTexte.weltGesperrt(grund);
        return;
      }
      _ausgewaehlt = welt;
      _kosmoText = KosmoTexte.weltIntro(welt);
    });
  }

  /// Leitet Kosmos Gesperrt-Hinweis aus dem aktuellen Spielstand [stand] neu
  /// ab (Review zu AP5, R2): Sagt Kosmo, dass [_hinweisWelt] gesperrt ist,
  /// steht nach einem geschafften Ort die neue Zahl der offenen Orte in der
  /// Blase; ist der Planet inzwischen frei, weicht der Sperr-Satz der
  /// Begrüßung der ausgewählten Welt. Ein geänderter Satz ist ein neues
  /// Ereignis ([_kosmoAnzeige]) und wird neu vorgelesen; ohne vorherigen
  /// Sperr-Hinweis oder bei unverändertem Satz passiert nichts.
  void _hinweisAktualisieren(GameState? stand) {
    final welt = _hinweisWelt;
    if (welt == null) return;
    final grund = FreischaltungsRegeln.gesperrtGrund(stand, welt);
    final text = grund == null
        ? KosmoTexte.weltIntro(_ausgewaehlt)
        : KosmoTexte.weltGesperrt(grund);
    if (text == _kosmoText) return;
    _kosmoText = text;
    _kosmoAnzeige++;
    // Der Planet ist frei: Der Hinweis ist erledigt, die Begrüßung bleibt.
    if (grund == null) _hinweisWelt = null;
  }

  /// Feier-Overlay der Spielwelt: zuerst die Level-Feier (AK28 – die Feier
  /// wartet im Spielstand, bis das Kind zurück in die Spielwelt kommt),
  /// danach die Feier zum Abschluss einer Welt (AP6, R3): Kosmo lobt, das
  /// neue Raketenteil fliegt ein; sie endet von selbst, ihr Ende meldet der
  /// Spielstand als gefeiert. Beide nacheinander – nie zwei Lobesworte
  /// durcheinander.
  Widget? _overlay(GameState? stand, double kopfzeileUnten) {
    if (stand == null) return null;
    if (stand.levelAufstiegAusstehend) {
      return LevelUpFeier(
        level: stand.level,
        beimWeiter: stand.levelAufstiegGefeiert,
        kopfzeileUnten: kopfzeileUnten,
      );
    }
    final welt = stand.weltFeierAusstehend;
    if (welt == null) return null;
    return WeltFeier(welt: welt, beimFertig: () => stand.weltGefeiert(welt));
  }

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    // Kosmos Gesperrt-Hinweis nur aktualisieren, wenn die Spielwelt vorne
    // liegt und bedienbar ist: Unter einem Ort, Minispiel oder Dialog
    // (Route nicht aktuell) oder hinter der Level-Feier oder der Feier zum
    // Abschluss einer Welt (AP6) wartet der neue Satz, damit Kosmo nicht dem
    // Lob im Minispiel oder der Feier dazwischenredet – mit der Rückkehr
    // bzw. nach der Feier baut dieser Screen neu auf und liest ihn dann vor.
    if ((ModalRoute.isCurrentOf(context) ?? true) &&
        !(stand?.levelAufstiegAusstehend ?? false) &&
        stand?.weltFeierAusstehend == null) {
      _hinweisAktualisieren(stand);
    }
    final character = stand?.character;
    // Unterkante der Kopfzeile in dp vom oberen Bildrand: Statusleiste plus
    // Kopfhöhe je Layout (Tablet-Padding um die Reihe, kompakt das
    // Außenpadding des Gerüsts). Ab hier darf die Level-Feier beginnen.
    final media = MediaQuery.of(context);
    final kompakt = istSpielGeruestKompaktAuf(context);
    final kopfzeileUnten =
        media.padding.top +
        (kompakt
            ? AppSpacing.s4 + _Kopfzeile.hoeheKompakt
            : _Kopfzeile.hoeheTablet);

    return SpielGeruest(
      // Tablet-Layout bleibt pixelidentisch (eigenes Padding je Abschnitt,
      // 8 dp nach Kopfzeile); im kompakten Phone-Querformat (< 480 dp) greift
      // das reguläre SpielGeruest-Layout ohne Scrollen.
      tabletPadding: EdgeInsets.zero,
      tabletLuecke: 0,
      overlay: _overlay(stand, kopfzeileUnten),
      kopf: _Kopfzeile(
        sound: widget.sound,
        character: character,
        alter: stand?.alter,
        outfits: stand?.angezogeneOutfits ?? const {},
        zumStart: () => _zumStart(context),
        ankleideOeffnen: () => _ankleideOeffnen(context),
        charakterbogenOeffnen: () => _charakterbogenOeffnen(context),
      ),
      inhalt: _WeltKompaktInhalt(
        welt: _ausgewaehlt,
        stand: stand,
        antippen: _planetAngetippt,
        oeffnen: (ort) => _ortOeffnen(context, ort),
      ),
      fusszeile: SpielGeruestFusszeile(
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoAnzeige,
        sprache: widget.sprache,
      ),
      tabletMittelteil: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlanetenLeiste(
            stand: stand,
            ausgewaehlt: _ausgewaehlt,
            antippen: _planetAngetippt,
          ),
          Expanded(
            child: _KachelBereich(
              welt: _ausgewaehlt,
              stand: stand,
              oeffnen: (ort) => _ortOeffnen(context, ort),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              AppSpacing.s8,
              AppSpacing.s16,
              AppSpacing.s12,
            ),
            // Kosmo-Leiste über die volle Breite (UI-Überholung 2, Teil 2 –
            // AP3, Entwurf `02_welt_*`): Kosmo links, die Sprechblase rechts
            // daneben bis zum Rand – ein Satz, der passt, steht in einer Zeile.
            // Die Ereignis-Nummer zählt die Planeten-Tipps: Jeder Tipp lässt
            // Kosmo den Hinweis neu sagen, auch denselben (siehe
            // [_kosmoAnzeige]).
            child: Companion(
              text: _kosmoText,
              ereignisNr: _kosmoAnzeige,
              sprache: widget.sprache,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kopfzeile: Zurück-Button (56 dp bzw. 48 dp kompakt), HUD, Charakter-Mini
/// (reine Anzeige) mit Garderoben-Knopf (48 dp) und rechts der runde
/// Alter-Knopf (48 dp, zeigt das Alter als Zahl und öffnet den
/// Charakterbogen – AP3, Issue „Alters-Dialog: ohne Auswahl nicht
/// schließbar“) – alles nebeneinander, nichts überlappt.
class _Kopfzeile extends StatelessWidget {
  const _Kopfzeile({
    required this.character,
    required this.alter,
    required this.outfits,
    required this.zumStart,
    required this.ankleideOeffnen,
    required this.charakterbogenOeffnen,
    this.sound,
  });

  final SoundService? sound;
  final Character? character;

  /// Das gespeicherte Alter des Kindes – die Zahl im Alter-Knopf.
  final int? alter;

  final Set<OutfitTeil> outfits;
  final VoidCallback zumStart;
  final VoidCallback ankleideOeffnen;
  final VoidCallback charakterbogenOeffnen;

  /// Höhe der Reihe der Kopfzeile im Tablet-Layout (dp): Das HUD ist das
  /// höchste Element – 64 dp aus den Theme-Tokens (Stern 30 dp, Chip-Padding
  /// 2 × 8 dp, HUD-Padding 2 × 8 dp, Rand 2 × 1 dp); Zurück-Knopf (56 dp)
  /// und Alter-Knopf (48 dp) sind niedriger.
  static const double reiheHoeheTablet = 64;

  /// Höhe der Kopfzeile im Tablet-Layout (dp): 12 dp über und 8 dp unter der
  /// Reihe – ohne Außenpadding des Gerüsts (die Spielwelt setzt es auf
  /// null). Die Level-Feier rechnet damit, wo die Kopfzeile endet.
  static const double hoeheTablet =
      AppSpacing.s12 + reiheHoeheTablet + AppSpacing.s8;

  /// Mindesthöhe der Kopfzeile im kompakten Layout (dp): die Reihe allein
  /// (56 dp), im Außenpadding des Gerüsts (oben 4 dp).
  static const double hoeheKompakt = spielGeruestKopfHoehe;

  @override
  Widget build(BuildContext context) {
    final kompakt = SpielGeruest.istKompakt(context);
    final abstand = kompakt ? AppSpacing.s8 : AppSpacing.s12;
    final reihe = Row(
      children: [
        BackCircleButton(
          key: const Key('welt_zurueck_button'),
          symbol: Symbol.haus,
          semantischesLabel: 'Zurück zum Start',
          groesse: kompakt ? AppTouch.min : AppTouch.comfort,
          onTap: zumStart,
        ),
        SizedBox(width: abstand),
        Expanded(
          // Das HUD begrenzt sich selbst auf den Platz hier (max. 640 dp)
          // und bricht bei Knappheit um – eine `FittedBox` würde es samt
          // Zwischenraum und Schrift verkleinern (AP8, Kriterien 5 und 14).
          child: Align(
            alignment: Alignment.centerLeft,
            child: HudBar(kompakt: kompakt),
          ),
        ),
        if (character != null) ...[
          SizedBox(width: abstand),
          _CharakterMini(
            character: character!,
            outfits: outfits,
            ankleideOeffnen: ankleideOeffnen,
            kompakt: kompakt,
          ),
        ],
        // Alter-Knopf ganz rechts (Entwurf: „rechts oben“), 12 dp vom
        // Garderoben-Knopf getrennt (8 dp im kompakten Phone-Querformat).
        SizedBox(width: abstand),
        _AlterKnopf(
          key: const Key('kosmo_knopf'),
          alter: alter,
          onTap: charakterbogenOeffnen,
        ),
      ],
    );

    if (kompakt) {
      return ConstrainedBox(
        key: const Key('spiel-kopf'),
        constraints: const BoxConstraints(minHeight: spielGeruestKopfHoehe),
        child: reihe,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      child: reihe,
    );
  }
}

/// Runder Alter-Knopf oben rechts in der Kopfzeile (Issue „Alters-Dialog:
/// ohne Auswahl nicht schließbar“, AP2): Er zeigt das gespeicherte Alter
/// als Zahl – vor der Änderung zeigte hier eine Rakete (der frühere
/// Kosmo-Knopf), die nichts über das Alter sagte – und öffnet unverändert
/// den Charakterbogen (`_Kopfzeile.charakterbogenOeffnen`). Keine Grafik: Die
/// Zahl ist ein Text, im Code wird nichts gezeichnet.
///
/// Der Knopf gehört zur Familie der runden Knöpfe der Spielwelt
/// ([BackCircleButton], Entwurf Abschnitt 5): Kreisfläche in derselben Farbe
/// mit demselben Rand, die Zahl in [AppText.karte] in der Farbe des
/// Pfeilsymbols, Durchmesser genau [AppTouch.min] (wie der Garderoben-Knopf
/// daneben). Die Zahl steht zentriert in einer `FittedBox` (`scaleDown`): Bis
/// „9“ bleibt die Schrift unverändert, nur „10“ schrumpft notfalls minimal,
/// statt beschnitten zu werden. Ein Tipp gibt dieselbe kurze
/// Skalier-Rückmeldung wie bei den anderen runden Knöpfen (Scale 0,96 für
/// 100 ms).
class _AlterKnopf extends StatefulWidget {
  const _AlterKnopf({super.key, required this.alter, required this.onTap});

  /// Das gespeicherte Alter; `null` (regulär fragt es der Start ab) → der
  /// Strich [ohneAlter], wie ihn der Kopf des Charakterbogens zeigt.
  final int? alter;

  /// Aktion beim Antippen (Charakterbogen öffnen).
  final VoidCallback? onTap;

  /// Label für Screenreader – Bedienung ohne Blickkontakt.
  static const String semantischesLabel = 'Dein Alter ändern';

  /// Durchmesser des Kreises in dp (das Touch-Minimum, wie der
  /// Garderoben-Knopf daneben).
  static const double groesse = AppTouch.min;

  /// Zeichen ohne gespeichertes Alter (wie [CharakterKopf]).
  static const String ohneAlter = '–';

  @override
  State<_AlterKnopf> createState() => _AlterKnopfState();
}

class _AlterKnopfState extends State<_AlterKnopf> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final alter = widget.alter;
    return Semantics(
      button: true,
      label: _AlterKnopf.semantischesLabel,
      child: Listener(
        // Rückmeldung beim Tipp: kurz kleiner ziehen (nur transform).
        onPointerDown: (_) => setState(() => _gedrueckt = true),
        onPointerUp: (_) => setState(() => _gedrueckt = false),
        onPointerCancel: (_) => setState(() => _gedrueckt = false),
        child: AnimatedScale(
          scale: _gedrueckt ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: AppMotion.kurve,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.karte,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.glassRand),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: widget.onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: _AlterKnopf.groesse,
                  height: _AlterKnopf.groesse,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        alter == null ? _AlterKnopf.ohneAlter : '$alter',
                        style: AppText.karte,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Das eigene Charakter-Mini (48 dp groß, reine Anzeige) mit daneben
/// liegendem Garderoben-Knopf (48 dp) – bewusst nebeneinander statt
/// übereinander, damit sich beide Blöcke nie verdecken (AK29/AK30). Nur der
/// Knopf öffnet die Garderobe (Issue „Garderobe oben rechts“, Variante A).
class _CharakterMini extends StatelessWidget {
  const _CharakterMini({
    required this.character,
    required this.outfits,
    required this.ankleideOeffnen,
    this.kompakt = false,
  });

  final Character character;
  final Set<OutfitTeil> outfits;
  final VoidCallback ankleideOeffnen;
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Die eigene Figur zeigt nur den Charakter (48×48 dp, kein Tipp,
        // kein Ripple) – daneben, nicht darüber, liegt der Knopf mit dem
        // Kleidungs-Piktogramm als einziger Weg in die Garderobe. Beide sind
        // getrennte Blöcke und liegen 12 dp auseinander (8 dp im kompakten
        // Phone-Quer).
        CharakterAnzeige(
          key: const Key('charakter_anzeige'),
          character: character,
          outfits: outfits,
        ),
        SizedBox(width: kompakt ? AppSpacing.s8 : AppSpacing.s12),
        BackCircleButton(
          key: const Key('charakter_ankleiden_button'),
          symbol: Symbol.kleidung,
          semantischesLabel: 'Charakter ankleiden',
          groesse: AppTouch.min,
          onTap: ankleideOeffnen,
        ),
      ],
    );
  }
}

/// Kompakter Inhalt der Spielwelt im Phone-Querformat (< 480 dp Höhe, AP3):
/// Die Planeten-Leiste steht in einer Reihe oben (alle sieben Planeten wie
/// im Tablet-Layout, Issue „Sechs neue Welten …“, AP5 – ohne Scrollable;
/// sieben Karten à 72 dp passen nebeneinander, erst auf noch schmaleren
/// Bildschirmen verkleinert die Reihe als Ganzes), darunter die Ortskacheln
/// der ausgewählten Welt in einer Reihe (bis drei Orte) bzw. in zwei Zeilen
/// ohne Scrollen – alles ist sofort sichtbar und ohne Scroll-Geste treffbar.
class _WeltKompaktInhalt extends StatelessWidget {
  const _WeltKompaktInhalt({
    required this.welt,
    required this.stand,
    required this.antippen,
    required this.oeffnen,
  });

  /// Die ausgewählte Welt, deren Orte im Raster stehen.
  final WeltId welt;

  final GameState? stand;

  /// Ein Planet wurde angetippt.
  final void Function(WeltId welt) antippen;

  final void Function(Place ort) oeffnen;

  Widget _kachel(int i, Place ort) => AreaTile(
    key: Key('ort_karte_${ort.id}'),
    name: ort.name,
    unterzeile: ort.unterzeile,
    piktogramm: ort.pictogram,
    akzentfarbe: AppColors.bereich(i),
    fortschritt: FortschrittRegeln.fuerOrt(stand, welt, ort.id),
    onTap: () => oeffnen(ort),
  );

  @override
  Widget build(BuildContext context) {
    final orte = orteDerWelt(welt);
    final planeten = SizedBox(
      key: const Key('planeten_leiste'),
      height: _PlanetenLeiste.kartenGroesse,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, planet) in WeltKatalog.welten.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s8),
              _PlanetenLeiste.karte(
                planet,
                stand: stand,
                ausgewaehlt: welt,
                antippen: antippen,
              ),
            ],
          ],
        ),
      ),
    );

    Widget kacheln;
    if (orte.isEmpty) {
      kacheln = const SizedBox.shrink();
    } else if (orte.length <= 3) {
      kacheln = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, ort) in orte.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s12),
            Expanded(child: _kachel(i, ort)),
          ],
        ],
      );
    } else {
      final spalten = (orte.length / 2).ceil();
      kacheln = Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < spalten; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s12),
                  Expanded(child: _kachel(i, orte[i])),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = spalten; i < orte.length; i++) ...[
                  if (i > spalten) const SizedBox(width: AppSpacing.s12),
                  Expanded(child: _kachel(i, orte[i])),
                ],
                if (orte.length - spalten < spalten) ...[
                  const SizedBox(width: AppSpacing.s12),
                  const Spacer(),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        planeten,
        // Nur 4 dp: Auf dem kleinsten Phone-Quer (844×390 mit Systemleisten)
        // bleiben den Kacheln sonst zu wenige Pixel für Name, Unterzeile und
        // das Fortschritts-Abzeichen (RenderFlex-Overflow).
        const SizedBox(height: AppSpacing.s4),
        Expanded(child: kacheln),
      ],
    );
  }
}

/// Die Ortskarten der [welt] (AP5): In der bisherigen Welt weiterhin alles
/// aus der `placeRegistry` (auch ein im Test zusätzlich registrierter Ort,
/// AK10); in einer neuen Welt die Orte des [WeltKatalog], die als `Place`
/// registriert sind – ihre Screens und Minispiele kommen mit ihren Paketen.
List<Place> orteDerWelt(WeltId welt) {
  if (welt == Welt1Orte.welt) return placeRegistry.places;
  final katalog = WeltKatalog.orte(welt);
  return [
    for (final id in katalog)
      if (placeRegistry.finde(id) case final Place ort) ort,
  ];
}

/// Planeten-Leiste unter der Kopfzeile (Issue „Sechs neue Welten …“, AP4,
/// R1; Entwurf Abschnitt 4 und 6): zeigt jeden Planeten mit seinem
/// [FortschrittsRing] (0/3 bis 3/3) in einer horizontalen `ListView.builder`.
///
/// Seit AP5 (R2) stehen hier alle sieben Planeten in fester Reihenfolge aus
/// dem [WeltKatalog] – die bisherige Welt zuerst. Gesperrte Planeten bleiben
/// sichtbar (abgedunkelt, Schloss); tippt das Kind einen an, sagt Kosmo, was
/// noch fehlt. Freie werden ausgewählt ([antippen]).
class _PlanetenLeiste extends StatelessWidget {
  const _PlanetenLeiste({
    required this.stand,
    required this.ausgewaehlt,
    required this.antippen,
  });

  final GameState? stand;

  /// Die Welt, deren Orte gerade im Raster stehen.
  final WeltId ausgewaehlt;

  /// Ein Planet wurde angetippt.
  final void Function(WeltId welt) antippen;

  /// Kantenlänge einer Planeten-Karte (dp): 64-dp-Ring plus 4 dp Rand rundum
  /// – im Tablet- wie im kompakten Layout.
  static const double kartenGroesse = 72;

  /// Die Kartenhülle einer Planeten-Karte in der Leiste: 12 dp Luft nach
  /// rechts zur nächsten.
  static const EdgeInsets kartenAbstand = EdgeInsets.only(right: AppSpacing.s12);

  /// Die [PlanetenKarte] des Planeten [planet] (AP5, R2) mit allem, was sich
  /// aus dem Spielstand [stand] ergibt: Fortschritt, Sperr-Zustand mit
  /// Kosmos Hinweis (A5), Auswahl ([ausgewaehlt]) und dem Antippen
  /// ([antippen]) – dieselbe Karte in der Tablet- und der kompakten Leiste.
  static Widget karte(
    Welt planet, {
    required GameState? stand,
    required WeltId ausgewaehlt,
    required void Function(WeltId welt) antippen,
  }) {
    final grund = FreischaltungsRegeln.gesperrtGrund(stand, planet.id);
    return PlanetenKarte(
      key: Key('planet_${planet.id.name}'),
      welt: planet.id,
      geschafft: FreischaltungsRegeln.geschaffteOrte(stand, planet.id),
      gesamt: planet.orte.length,
      ausgewaehlt: planet.id == ausgewaehlt,
      gesperrt: grund != null,
      gesperrtHinweis: grund == null ? null : KosmoTexte.weltGesperrt(grund),
      onTap: () => antippen(planet.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('planeten_leiste'),
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s4,
        ),
        itemCount: WeltKatalog.welten.length,
        itemBuilder: (context, index) => Padding(
          padding: kartenAbstand,
          child: karte(
            WeltKatalog.welten[index],
            stand: stand,
            ausgewaehlt: ausgewaehlt,
            antippen: antippen,
          ),
        ),
      ),
    );
  }
}

/// Bereichs-Kacheln der Orte: Das Raster füllt die Fläche zwischen Planeten-Leiste
/// und Kosmo-Leiste (Entwurf `02_welt_*`, UI-Überholung 2, Teil 2 – AP2).
/// Die Reihenhöhe teilt die verfügbare Höhe; hochkant zwei Spalten, quer zwei
/// Spalten (bis vier Orte, wie im Entwurf 2×2) bzw. drei. Bleibt für eine
/// Kachel weniger als [AppKachel.minHoehe], gilt die Mindesthöhe und das
/// Raster scrollt – Kachelaufbau und Abstände bleiben gleich, es kann nie zu
/// Overflow kommen.
///
/// Welche Orte das Raster zeigt, hängt von der ausgewählten Welt ab (AP5):
/// [orteDerWelt] liefert sie – in der bisherigen Welt die Registry, in einer
/// neuen Welt die registrierten Orte des Katalogs.
class _KachelBereich extends StatelessWidget {
  const _KachelBereich({
    required this.welt,
    required this.stand,
    required this.oeffnen,
  });

  /// Die ausgewählte Welt.
  final WeltId welt;
  final GameState? stand;
  final void Function(Place ort) oeffnen;

  /// Die Ortskarten der [welt] in Katalog- bzw. Registry-Reihenfolge.
  List<Place> get orte => orteDerWelt(welt);

  /// Spaltenzahl nach Anzahl und Format (kein Loch in der ersten Reihe:
  /// bis vier Orte stehen in höchstens zwei Reihen).
  static int _spalten(int anzahl, {required bool quer}) {
    if (anzahl <= 1) return 1;
    if (!quer) return 2;
    return anzahl <= 4 ? 2 : 3;
  }

  @override
  Widget build(BuildContext context) {
    if (orte.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, mass) {
        final quer = mass.maxWidth > mass.maxHeight;
        final spalten = _spalten(orte.length, quer: quer);
        final zeilen = (orte.length / spalten).ceil();
        // Innenabstand des Rasters oben und unten (je 8 dp) und die
        // Zwischenräume zwischen den Reihen bleiben fest; den Rest der Höhe
        // teilen sich die Reihen – so füllt das Raster die Fläche bis zur
        // Kosmo-Leiste.
        final fest = AppSpacing.s8 * 2 + AppSpacing.s12 * (zeilen - 1);
        final reihenHoehe = mass.hasBoundedHeight
            ? (mass.maxHeight - fest) / zeilen
            : AppKachel.minHoehe;
        return GridView.count(
          crossAxisCount: spalten,
          mainAxisExtent: math.max(AppKachel.minHoehe, reihenHoehe),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s8,
            AppSpacing.s16,
            AppSpacing.s8,
          ),
          mainAxisSpacing: AppSpacing.s12,
          crossAxisSpacing: AppSpacing.s12,
          children: [
            for (final (i, Place ort) in orte.indexed)
              AreaTile(
                key: Key('ort_karte_${ort.id}'),
                name: ort.name,
                unterzeile: ort.unterzeile,
                piktogramm: ort.pictogram,
                akzentfarbe: AppColors.bereich(i),
                fortschritt: FortschrittRegeln.fuerOrt(stand, welt, ort.id),
                onTap: () => oeffnen(ort),
              ),
            // Die Rakete hinter den Ortskarten (AP6): Bei den drei Orten
            // jeder Welt steht sie im freien Feld rechts unten; meldet die
            // Registry weitere Orte, rückt sie hinter das Raster nach.
            _RaketenKarte(stand: stand),
          ],
        );
      },
    );
  }
}

/// Die Rakete der Übersicht (Issue „Sechs neue Welten …“, AP6, R5): Der
/// Rumpf mit allen Teilen, die das Kind durch vollständige Welten bekommen
/// hat (`RaketenRegeln` – abgeleitet aus dem Fortschritt, nichts
/// gespeichert), fehlende als gestrichelte Silhouette. So zeigt sie den
/// Gesamtfortschritt ohne Lesen. Sie steht im freien Feld des Kachelrasters
/// als Glas-Karte (Fläche, Ecken und Rand wie die Ortskarten) und ist reine
/// Anzeige – nicht interaktiv; die Höhe folgt dem Platz, höchstens
/// [AppRakete.hoehe].
class _RaketenKarte extends StatelessWidget {
  const _RaketenKarte({required this.stand});

  final GameState? stand;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.karte,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.karte),
          ),
          border: Border.all(color: AppColors.glassRand),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: LayoutBuilder(
            builder: (context, mass) {
              final hoehe = mass.hasBoundedHeight
                  ? math.min(AppRakete.hoehe, mass.maxHeight)
                  : AppRakete.hoehe;
              return Center(
                child: RaketenAnsicht(
                  key: const Key('rakete'),
                  teile: RaketenRegeln.teile(stand).toSet(),
                  hoehe: hoehe,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
