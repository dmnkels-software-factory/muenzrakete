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
/// Eltern-Knopf (Key `eltern_knopf`, [Symbol.schloss], „Für Eltern“): Er
/// öffnet die Erwachsenen-Sperre vor dem Eltern-Bereich, in dem – nach der
/// Rechenaufgabe – das Alter eingestellt wird (Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP1). Der frühere
/// Alters-Knopf (`kosmo_knopf`) ist seitdem weg: Das Kind kann sein Alter
/// von der Spielwelt aus nicht mehr ändern.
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
/// Der gewählte Planet ist größer mit hellem Rahmen ([PlanetenKarte]) und
/// sein Name steht einmal unter der Reihe ([_PlanetenName]; Issue „Planeten
/// ohne sichtbare Namen, Auswahl kaum erkennbar“, AP1).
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

  /// Öffnet die Erwachsenen-Sperre vor dem Eltern-Bereich über den
  /// „Für Eltern“-Knopf oben rechts (Issue „Eltern-Bereich mit
  /// Erwachsenen-Sperre …“, AP1): Rechenaufgabe mit Ziffernfeld; nur die
  /// richtige Lösung führt zur Eltern-Seite mit dem Alters-Picker.
  void _elternOeffnen(BuildContext context) {
    widget.sound?.play(SoundEffekt.klick);
    Navigator.of(context).pushNamed(MrRoutes.elternSperre);
  }

  /// Öffnet den [ort] – oder, falls er noch zu ist (sein Minispiel kommt mit
  /// einem späteren Paket, Issue „Sechs neue Welten mit 18 Minispielen“, AP1),
  /// sagt Kosmo kindgerecht, dass hier noch zu ist, und die Welt bleibt.
  void _ortOeffnen(BuildContext context, Place ort) {
    widget.sound?.play(SoundEffekt.klick);
    if (ort.nochZu) {
      setState(() {
        _kosmoAnzeige++;
        _hinweisWelt = null;
        _kosmoText = KosmoTexte.ortNochZu;
      });
      return;
    }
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
  ///
  /// Beide Feiern baut dieser Screen erst, wenn die Spielwelt vorn liegt
  /// ([vorn] – Review zu PR #37 für die Welt-Feier; Test-Befund zu PR #48
  /// für die Level-Feier): Sie enden von selbst bzw. loben per Sprachausgabe
  /// beim Erscheinen; unter einem Ort oder Minispiel liefe sie dort unbemerkt
  /// ab, Fanfare und Lob schnitten dem Minispiel das Wort ab (Kosmo sprach
  /// zwei Sätze auf einmal), und nach „Weiter“ wäre sie schon vorbei. Die
  /// Flags warten im Spielstand; mit der Rückkehr baut dieser Screen neu auf
  /// und feiert dann.
  Widget? _overlay(GameState? stand, double kopfzeileUnten, {required bool vorn}) {
    if (stand == null || !vorn) return null;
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
    // Liegt die Spielwelt vorn (kein Ort, Minispiel oder Dialog darüber)?
    // Die Abfrage hängt diesen Screen an die Route: Mit der Rückkehr baut
    // er neu auf.
    final vorn = ModalRoute.isCurrentOf(context) ?? true;
    // Kosmos Gesperrt-Hinweis nur aktualisieren, wenn die Spielwelt vorne
    // liegt und bedienbar ist: Unter einem Ort, Minispiel oder Dialog
    // (Route nicht aktuell) oder hinter der Level-Feier oder der Feier zum
    // Abschluss einer Welt (AP6) wartet der neue Satz, damit Kosmo nicht dem
    // Lob im Minispiel oder der Feier dazwischenredet – mit der Rückkehr
    // bzw. nach der Feier baut dieser Screen neu auf und liest ihn dann vor.
    if (vorn &&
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
      overlay: _overlay(stand, kopfzeileUnten, vorn: vorn),
      kopf: _Kopfzeile(
        sound: widget.sound,
        character: character,
        outfits: stand?.angezogeneOutfits ?? const {},
        zumStart: () => _zumStart(context),
        ankleideOeffnen: () => _ankleideOeffnen(context),
        elternOeffnen: () => _elternOeffnen(context),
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
          // Name des gewählten Planeten einmal unter der Reihe (Issue
          // „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“, AP1).
          _PlanetenName(welt: _ausgewaehlt),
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
/// „Für Eltern“-Knopf (48 dp, [Symbol.schloss], öffnet die
/// Erwachsenen-Sperre – Issue „Eltern-Bereich mit Erwachsenen-Sperre …“,
/// AP1) – alles nebeneinander, nichts überlappt.
class _Kopfzeile extends StatelessWidget {
  const _Kopfzeile({
    required this.character,
    required this.outfits,
    required this.zumStart,
    required this.ankleideOeffnen,
    required this.elternOeffnen,
    this.sound,
  });

  final SoundService? sound;
  final Character? character;

  final Set<OutfitTeil> outfits;
  final VoidCallback zumStart;
  final VoidCallback ankleideOeffnen;
  final VoidCallback elternOeffnen;

  /// Höhe der Reihe der Kopfzeile im Tablet-Layout (dp): Das HUD ist das
  /// höchste Element – 64 dp aus den Theme-Tokens (Stern 30 dp, Chip-Padding
  /// 2 × 8 dp, HUD-Padding 2 × 8 dp, Rand 2 × 1 dp); Zurück-Knopf (56 dp)
  /// und Eltern-Knopf (48 dp) sind niedriger.
  static const double reiheHoeheTablet = 64;

  /// Höhe der Kopfzeile im Tablet-Layout (dp): 12 dp über und 8 dp unter der
  /// Reihe – ohne Außenpadding des Gerüsts (die Spielwelt setzt es auf
  /// null). Die Level-Feier rechnet damit, wo die Kopfzeile endet.
  static const double hoeheTablet =
      AppSpacing.s12 + reiheHoeheTablet + AppSpacing.s8;

  /// Mindesthöhe der Kopfzeile im kompakten Layout (dp): die Reihe allein
  /// (56 dp), im Außenpadding des Gerüsts (oben 4 dp).
  static const double hoeheKompakt = spielGeruestKopfHoehe;

  /// Label des „Für Eltern“-Knopfs (Semantik, Screenreader).
  static const String elternLabel = 'Für Eltern';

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
        // „Für Eltern“-Knopf ganz rechts („rechts oben“), 12 dp vom
        // Garderoben-Knopf getrennt (8 dp im kompakten Phone-Querformat).
        SizedBox(width: abstand),
        BackCircleButton(
          key: const Key('eltern_knopf'),
          symbol: Symbol.schloss,
          semantischesLabel: elternLabel,
          groesse: AppTouch.min,
          onTap: elternOeffnen,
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
/// sieben Karten à 72–80 dp passen nebeneinander, erst auf noch schmaleren
/// Bildschirmen verkleinert die Reihe als Ganzes), darunter einmal der Name
/// des gewählten Planeten (Issue „Planeten ohne sichtbare Namen …“, AP1),
/// darunter die Ortskacheln der ausgewählten Welt in einer Reihe (bis drei
/// Orte) bzw. in zwei Zeilen ohne Scrollen – alles ist sofort sichtbar und
/// ohne Scroll-Geste treffbar.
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
    gesperrt: ort.nochZu,
    gesperrtHinweis: ort.nochZu ? KosmoTexte.ortNochZu : null,
    onTap: () => oeffnen(ort),
  );

  @override
  Widget build(BuildContext context) {
    final orte = orteDerWelt(welt);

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

    // Maßstab der Reihe: voll (1), solange unter dem Namen den Kacheln ihr
    // Mindestmaß ([AppKachel.minHoeheKompakt]) bleibt; reicht der Platz
    // nicht (kleinstes Phone-Quer mit Systemleisten), werden die Karten als
    // Ganzes so weit verkleinert, bis nichts überläuft – mindestens aber so
    // groß, dass die kleinste Karte ein Touch-Ziel ≥ [AppTouch.min] bleibt
    // (Issue „Planeten ohne sichtbare Namen …“, AP1: „sonst den Abstand der
    // Reihe verkleinern“). Als echtes Layoutmaß statt einer Transformation
    // haben Größe und Trefferfläche der Karten überall dasselbe Maß.
    return LayoutBuilder(
      builder: (context, mass) {
        // Kleinster Maßstab, bei dem die kleinste Karte (72 dp) noch ein
        // Touch-Ziel ≥ AppTouch.min ist.
        const mindestMassstab = AppTouch.min / PlanetenKarte.kartenGroesse;
        final massstab = mass.hasBoundedHeight
            ? ((mass.maxHeight -
                        _PlanetenName.hoeheKompakt -
                        AppKachel.minHoeheKompakt) /
                    PlanetenKarte.kartenGroesseGewaehlt)
                  .clamp(mindestMassstab, 1.0)
                  .toDouble()
            : 1.0;
        final planeten = SizedBox(
          key: const Key('planeten_leiste'),
          height: PlanetenKarte.kartenGroesseGewaehlt * massstab,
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
                    massstab: massstab,
                  ),
                ],
              ],
            ),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            planeten,
            // Name des gewählten Planeten einmal unter der Reihe (Issue
            // „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“, AP1);
            // die Kacheln schließen direkt daran an – auf dem kleinsten
            // Phone-Quer (844×390 mit Systemleisten) bleibt sonst zu wenig
            // Platz für Name, Unterzeile und das Fortschritts-Abzeichen.
            _PlanetenName(welt: welt, kompakt: true),
            Expanded(child: kacheln),
          ],
        );
      },
    );
  }
}

/// Name des gewählten Planeten (Issue „Planeten ohne sichtbare Namen, Auswahl
/// kaum erkennbar“, AP1): steht einmal unter der Planeten-Reihe – zentriert,
/// eine Zeile, [AppText.hinweis] – und zieht mit der Wahl mit. Die
/// Planeten-Karten selbst bleiben ohne Text; das Kriterium „ohne Lesen“
/// erfüllt weiter die Markierung (größerer Ring mit hellem Rahmen).
class _PlanetenName extends StatelessWidget {
  const _PlanetenName({required this.welt, this.kompakt = false});

  /// Die gewählte Welt, deren Name gezeigt wird.
  final WeltId welt;

  /// Kompaktes Phone-Querformat: Der 4-dp-Abstand zur Reihe entfällt – die
  /// Höhe ist dort knapp, der Name steht direkt unter der Reihe.
  final bool kompakt;

  /// Höhe des Namens im kompakten Layout (dp): eine Zeile [AppText.hinweis]
  /// ohne Abstand darüber – mit der Höhe der Kacheln und dem Zwischenraum
  /// bleibt so viel Platz für die Planeten-Reihe.
  static double get hoeheKompakt =>
      AppText.hinweis.fontSize! * AppText.hoehe;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kompakt ? EdgeInsets.zero : const EdgeInsets.only(top: AppSpacing.s4),
      child: Text(
        WeltKatalog.welt(welt).name,
        key: const Key('planet_name'),
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.hinweis,
      ),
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
///
/// Der gewählte Planet ist in der Leiste größer und hat einen hellen Rahmen
/// ([PlanetenKarte]); sein Name steht einmal direkt unter der Leiste
/// ([_PlanetenName], ein Geschwister im Screen – nicht in der Leiste, damit
/// die Karten der Leiste ohne Text bleiben).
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

  /// Höhe der Leiste (dp): die Karte des gewählten Planeten
  /// ([PlanetenKarte.kartenGroesseGewaehlt], 72-dp-Ring plus 4 dp Rand) mit
  /// je 4 dp Luft oben und unten; die nicht gewählten Karten (72 dp) stehen
  /// darin mittig.
  static const double hoheLeiste =
      PlanetenKarte.kartenGroesseGewaehlt + 2 * AppSpacing.s4;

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
    double massstab = 1,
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
      massstab: massstab,
      onTap: () => antippen(planet.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('planeten_leiste'),
      height: hoheLeiste,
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
                // Noch zu (AP1): Kachel mit Schloss, Kosmo sagt beim Tipp,
                // dass hier noch zu ist (siehe [_ortOeffnen]).
                gesperrt: ort.nochZu,
                gesperrtHinweis: ort.nochZu ? KosmoTexte.ortNochZu : null,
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
