import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/rucksack_logik.dart';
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
import '../../../widgets/wackler.dart';

/// Die drei Orte des Brauchwas (Welt 3; Issue „Sechs neue Welten mit 18
/// Minispielen“, AP4 bis AP6) in der Reihenfolge des Welt-Katalogs: Rucksack
/// packen ist spielbar; Einkaufswagen und Kosmo hat Hunger kommen mit AP5
/// und AP6 und stehen bis dahin als geschlossene Kacheln im Raster.
const List<Place> brauchwasOrte = [
  RucksackOrt(),
  EinkaufswagenNochZuOrt(),
  KosmoHungerNochZuOrt(),
];

/// Ort „Rucksack packen“ auf Brauchwas (AP4): Die Kachel öffnet direkt das
/// Spiel ([RucksackScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt.
class RucksackOrt extends Place {
  const RucksackOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_rucksack`).
  static const String idWert = 'rucksack';

  /// Bild-Datei des Rucksacks (tools/gen_welt3_bilder.dart).
  static const String rucksackBild = 'assets/images/rucksack.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Rucksack packen';

  @override
  String get unterzeile => 'Was brauche ich wirklich?';

  /// Der Rucksack mit einem Fragezeichen – ohne Lesen erkennbar, um was es
  /// geht („Was kommt mit?“).
  @override
  Widget get pictogram => const Row(
    key: Key('rucksack_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      SymbolBild(Symbol.frage, groesse: 56),
      SizedBox(width: AppSpacing.s8),
      _Bild(RucksackOrt.rucksackBild, groesse: 96, key: Key('rucksack_bild')),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const RucksackScreen();
}

/// Der Ort „Einkaufswagen“ (AP5) als geschlossene Kachel: sichtbar, mit
/// Schloss; Kosmo sagt beim Antippen, dass hier noch zu ist.
class EinkaufswagenNochZuOrt extends Place {
  const EinkaufswagenNochZuOrt();

  @override
  String get id => 'einkaufswagen';

  @override
  String get name => 'Einkaufswagen';

  @override
  String get unterzeile => 'Erst das Nötige';

  /// Der Einkaufsladen (Waren-Regal) – ohne Lesen erkennbar.
  @override
  Widget get pictogram => const Image(
    key: Key('einkaufswagen_piktogramm'),
    image: AssetImage('assets/images/laden.png'),
    width: 120,
    height: 120,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  @override
  bool get nochZu => true;

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

/// Der Ort „Kosmo hat Hunger“ (AP6) als geschlossene Kachel: sichtbar, mit
/// Schloss; Kosmo sagt beim Antippen, dass hier noch zu ist.
class KosmoHungerNochZuOrt extends Place {
  const KosmoHungerNochZuOrt();

  @override
  String get id => 'kosmoHunger';

  @override
  String get name => 'Kosmo hat Hunger';

  @override
  String get unterzeile => 'Brot oder Bonbon?';

  /// Kosmo mit einem Apfel – ohne Lesen erkennbar.
  @override
  Widget get pictogram => const Row(
    key: Key('kosmoHunger_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      Image(
        image: AssetImage('assets/images/kosmo.png'),
        width: 88,
        height: 88,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
      SizedBox(width: AppSpacing.s4),
      Image(
        image: AssetImage('assets/images/apfel.png'),
        width: 64,
        height: 64,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    ],
  );

  @override
  bool get nochZu => true;

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

/// Ein Bild aus `assets/images/` in der Kantenlänge [groesse] – der gemeinsame
/// Aufruf für alle Grafiken des Rucksack-Packens.
class _Bild extends StatelessWidget {
  const _Bild(this.pfad, {super.key, required this.groesse});

  final String pfad;
  final double groesse;

  @override
  Widget build(BuildContext context) => Image.asset(
    pfad,
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );
}

/// Minispiel „Rucksack packen“ (AP4, Akzeptanzkriterium 3): Kosmo sagt den
/// Ausflug („Wir gehen an den See!“), eine Szene zeigt ihn als Bild. Auf dem
/// Tisch liegen Sachen als große Kacheln; das Kind tippt die an, die es für
/// den Ausflug wirklich braucht – sie wandern in den Rucksack (Fächer füllen
/// sich). Eine andere Sache wackelt und bleibt liegen, Kosmo erklärt ohne
/// Vorwurf. Der Haken-Knopf beendet das Packen: Ist alles Nötige drin, feiert
/// die Belohnung den Ort (Sterne über die Fehlversuche, Fortschritt und
/// Raketenteil über den bestehenden Mechanismus); sonst zeigt Kosmo auf die
/// Lücke. „Nochmal“ legt einen neuen Ausflug auf.
///
/// Alles ohne Lesen: Ausflug als Szene, Sachen als Bilder, Fortschritt als
/// Fächer im Rucksack, der Haken als Symbol; Kosmo erklärt jeden Schritt per
/// Sprachausgabe ([KosmoTexte.rucksack…]). Die Zahl der Sachen richtet sich
/// nach der Altersstufe ([RucksackWerte]: 4 / 6 / 8, davon 2 / 3 / 4 nötig).
///
/// Aufbau im [MinigameRahmen] (wie die Spiele des Wunschmonds): Kopfzeile mit
/// Zurück-Kreis (zur Spielwelt) und dem Fortschritt als Stern-Reihe;
/// Spielfeld in fester Größe (688 × 576 dp, auf kleineren Flächen
/// maßstäblich verkleinert) mit Szene und Rucksack, dem Tisch und der
/// Knopf-Zeile („Los!“ / „Fertig!“, 64 dp hoch); Kosmo in der reservierten
/// Fläche mit der Bild-Demo (Sache → Rucksack → Haken).
class RucksackScreen extends StatefulWidget {
  const RucksackScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie die Spiele des
  /// Wunschmonds): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Zeile mit Szene und Rucksack (dp).
  static const double kopfZeileHoehe = 150;

  /// Höhe einer Sach-Kachel (dp) – zwei Reihen à 120 dp und 12 dp Abstand.
  static const double kachelHoehe = 120;

  /// Abstand zwischen Kacheln (dp).
  static const double kachelAbstand = AppSpacing.s12;

  /// Größe der Bilder auf den Kacheln (dp).
  static const double kachelBild = 88;

  /// Größe der Fächer im Rucksack (dp) – auch als reine Anzeige mindestens
  /// ein Touch-Ziel ≥ 48 dp; vier Fächer passen neben den Rucksack in die
  /// Karte (96 + 16 + 4 × 56 + 3 × 8 = 360 dp von 390 dp).
  static const double fachGroesse = 56;

  /// Zufall für Ausflug, Auswahl und Reihenfolge; `null` → der Zufall der
  /// App. Tests geben einen Seed.
  final Random? random;

  @override
  State<RucksackScreen> createState() => _RucksackScreenState();
}

class _RucksackScreenState extends State<RucksackScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final RucksackZustand _spiel;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.rucksackAnleitung(Ausfluege.alle.first.ansage);
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs und die Sache, deren Kachel wackelt
  /// ([Wackler]); ein richtig eingepackter Gegenstand bringt beides zurück.
  int _wackelNr = 0;
  String? _wackelId;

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
    _spiel = RucksackZustand(
      werte: RucksackRegeln.fuer(profil.stufe),
      random: widget.random,
    );
    _kosmoText = KosmoTexte.rucksackAnleitung(_spiel.ausflug.ansage);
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

  /// Der Rucksack ist fertig: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: RucksackScreen.belohnungXp,
        centGewinn: RucksackScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.brauchwas,
        ort: RucksackOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind tippt eine Sache an: Eine nötige wandert in den Rucksack
  /// (Kosmo lobt), eine andere wackelt und bleibt liegen (Kosmo erklärt ohne
  /// Vorwurf).
  void _tippen(Gegenstand gegenstand) {
    switch (_spiel.tippen(gegenstand)) {
      case RucksackErgebnis.ok:
        _sound?.play(SoundEffekt.muenze);
        setState(() {
          _wackelNr = 0;
          _wackelId = null;
        });
        _sag(KosmoTexte.rucksackRichtig);
      case RucksackErgebnis.falsch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _wackelId = gegenstand.id;
        });
        _sag(KosmoTexte.rucksackFalsch);
      case RucksackErgebnis.geschlossen:
        break;
    }
  }

  /// Der Haken-Knopf: Alles Nötige drin → Feier; sonst zeigt Kosmo auf die
  /// Lücke, und der Versuch zählt für die Sterne.
  void _fertig() {
    switch (_spiel.fertig()) {
      case RucksackFertigErgebnis.geschafft:
        _sound?.play(SoundEffekt.erfolg);
        _belohnen();
        _sag(KosmoTexte.rucksackFertig);
      case RucksackFertigErgebnis.fehltNoch:
        _sound?.play(SoundEffekt.hinweis);
        _sag(KosmoTexte.rucksackFehltNoch);
      case RucksackFertigErgebnis.geschlossen:
        break;
    }
  }

  /// „Nochmal“ – aus der Belohnung: ein neuer Ausflug mit frischem Tisch,
  /// gleich im Spiel; die Sitzungs-Merker der Oberfläche stehen wieder am
  /// Anfang, Kosmo sagt das neue Ziel.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != RucksackPhase.geschafft) return;
    setState(() {
      _belohnt = false;
      _wackelNr = 0;
      _wackelId = null;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.rucksackAnleitung(_spiel.ausflug.ansage));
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
        screenKey: const Key('ort_screen_rucksack'),
        titel: 'Rucksack packen',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == RucksackPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: RucksackScreen.belohnungXp,
                centGewinn: RucksackScreen.belohnungCent,
                titel: 'Rucksack fertig!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_fertig]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const _Bild(
                  RucksackOrt.rucksackBild,
                  key: Key('rucksack_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: je nötiger Sache ein Stern – eingepackte voll, offene
  /// leer (ohne Lesen zählbar).
  Widget _fortschritt() => Row(
    key: const Key('rucksack_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.benoetigt.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          i < _spiel.eingepackt.length ? Symbol.stern : Symbol.sternLeer,
          key: Key('rucksack_fortschritt_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Sache → Rucksack, dann der Haken.
  Widget _demo() => const Row(
    key: Key('rucksack_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild('assets/images/trinkflasche.png', groesse: 40),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 28),
      SizedBox(width: AppSpacing.s4),
      _Bild(RucksackOrt.rucksackBild, groesse: 56),
      SizedBox(width: AppSpacing.s12),
      SymbolBild(Symbol.haken, groesse: 36),
    ],
  );

  /// Das Spielfeld in Entwurfsgröße; ist die Fläche kleiner, verkleinert es
  /// sich maßstäblich (die Tablet-Größen zeigen es 1:1).
  Widget _spielfeld() => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: RucksackScreen.feldBreite,
      height: RucksackScreen.feldHoehe,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [_kopfZeile(), _tisch(), _knoepfe()],
      ),
    ),
  );

  /// Szene des Ausflugs (links) und der Rucksack mit seinen Fächern (rechts).
  Widget _kopfZeile() => SizedBox(
    width: RucksackScreen.feldBreite,
    height: RucksackScreen.kopfZeileHoehe,
    child: Row(
      key: const Key('rucksack_kopfzeile'),
      children: [
        Expanded(flex: 2, child: _szene()),
        const SizedBox(width: AppSpacing.s12),
        Expanded(flex: 3, child: _rucksack()),
      ],
    ),
  );

  /// Die Ausflugs-Szene als Glas-Karte mit dem Bild – das Ziel des Ausflugs
  /// ohne Worte.
  Widget _szene() => _glasKarte(
    key: Key('rucksack_szene_${_spiel.ausflug.id}'),
    kind: _Bild(
      _spiel.ausflug.asset,
      key: Key('rucksack_szene'),
      groesse: 134,
    ),
  );

  /// Der Rucksack mit [benoetigt] Fächern: Eingepacktes zeigt sein Bild, ein
  /// leeres Fach ein gedämpftes Fragezeichen („was fehlt?“).
  Widget _rucksack() => _glasKarte(
    key: const Key('rucksack_rucksack'),
    kind: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _Bild(RucksackOrt.rucksackBild, groesse: 96),
        const SizedBox(width: AppSpacing.s16),
        for (var i = 0; i < _spiel.benoetigt.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s8),
          _fach(i),
        ],
      ],
    ),
  );

  Widget _fach(int i) {
    final eingepackt = _spiel.eingepackt;
    final gegenstand = i < eingepackt.length ? eingepackt[i] : null;
    return SizedBox.square(
      key: Key('rucksack_fach_$i'),
      dimension: RucksackScreen.fachGroesse,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.karte,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
          border: Border.fromBorderSide(BorderSide(color: AppColors.glassRand)),
        ),
        child: Center(
          child: gegenstand == null
              ? const SymbolBild(Symbol.frage, groesse: 40, gedaempft: true)
              : _Bild(
                  gegenstand.asset,
                  key: Key('rucksack_eingepackt_${gegenstand.id}'),
                  groesse: 56,
                ),
        ),
      ),
    );
  }

  /// Der Tisch: die Sachen in zwei Reihen (2 / 3 / 4 Spalten) in
  /// Liege-Reihenfolge; eingepackte lassen ihren Platz als gedämpftes
  /// Fragezeichen frei, damit die übrigen nicht wandern.
  Widget _tisch() {
    final spalten = (_spiel.tisch.length / 2).ceil();
    final reihen = (_spiel.tisch.length / spalten).ceil();
    return SizedBox(
      width: RucksackScreen.feldBreite,
      child: Column(
        key: const Key('rucksack_tisch'),
        children: [
          for (var r = 0; r < reihen; r++) ...[
            if (r > 0) const SizedBox(height: RucksackScreen.kachelAbstand),
            Row(
              children: [
                for (var c = 0; c < spalten; c++) ...[
                  if (c > 0) const SizedBox(width: RucksackScreen.kachelAbstand),
                  Expanded(child: _tischPlatz(r * spalten + c)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Der Platz der Sache an [index] (leer, wenn es dort keine gibt): die
  /// Kachel mit dem Bild – im Spiel die Tippfläche –, eingepackt der leere
  /// Platz.
  Widget _tischPlatz(int index) {
    if (index >= _spiel.tisch.length) return const SizedBox.shrink();
    final gegenstand = _spiel.tisch[index];
    if (_spiel.istEingepackt(gegenstand)) {
      return _glasKarte(
        key: Key('rucksack_platz_${gegenstand.id}'),
        kind: const SymbolBild(Symbol.frage, groesse: 40, gedaempft: true),
      );
    }
    final kind = _glasKarte(
      kind: _Bild(
        gegenstand.asset,
        key: Key('rucksack_bild_${gegenstand.id}'),
        groesse: RucksackScreen.kachelBild,
      ),
    );
    if (_spiel.phase != RucksackPhase.spielen) {
      // Intro: Die Sachen liegen schon da, lassen sich aber noch nicht
      // einpacken.
      return KeyedSubtree(
        key: Key('rucksack_gegenstand_${gegenstand.id}'),
        child: kind,
      );
    }
    return Wackler(
      nr: _wackelId == gegenstand.id ? _wackelNr : 0,
      child: Semantics(
        button: true,
        label: gegenstand.name,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('rucksack_gegenstand_${gegenstand.id}'),
            onTap: () => _tippen(gegenstand),
            child: kind,
          ),
        ),
      ),
    );
  }

  /// Die Fläche einer Kachel: Glas-Karte in Kachelhöhe mit [kind] mittig.
  Widget _glasKarte({Key? key, required Widget kind}) => SizedBox(
    key: key,
    height: RucksackScreen.kachelHoehe,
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

  /// Die Knöpfe der Phase: „Los!“ im Intro, „Fertig!“ (Haken) im Spiel; in
  /// der Feier deckt die Belohnung das Feld. Beide füllen die Knopf-Zeile
  /// vollständig ([Expanded] gibt dem voll breiten [PrimaryCtaButton] seine
  /// Breitengrenze, Nachbericht zu PR #33).
  List<Widget> _knopfe() => switch (_spiel.phase) {
    RucksackPhase.intro => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('rucksack_los'),
          label: 'Los!',
          symbol: Symbol.pfeilRechtsAktion,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _los,
        ),
      ),
    ],
    RucksackPhase.spielen => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('rucksack_fertig'),
          label: 'Fertig!',
          symbol: Symbol.haken,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _fertig,
        ),
      ),
    ],
    RucksackPhase.geschafft => const [],
  };

  Widget _knoepfe() {
    final knopfe = _knopfe();
    if (knopfe.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const Key('rucksack_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: knopfe),
    );
  }
}
