import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/eisdiele_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt2_schwierigkeit.dart';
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
import '../../../widgets/sparschwein.dart';
import '../../../widgets/symbol_bild.dart';

/// Die drei Orte des Wunschmonds (Welt 2; Issue „Sechs neue Welten mit 18
/// Minispielen“, AP1) in der Reihenfolge des Welt-Katalogs: die Eisdiele ist
/// spielbar, Sparschwein-Rennen und Wunschliste kommen mit AP2 und AP3 –
/// ihre Kacheln stehen schon da, erkennbar noch zu ([Place.nochZu]).
const List<Place> wunschmondOrte = [
  EisdieleOrt(),
  SparschweinRennenOrt(),
  WunschlisteOrt(),
];

/// Ort „Eisdiele“ auf dem Wunschmond (AP1): Die Kachel öffnet direkt das
/// Spiel ([EisdieleScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt.
class EisdieleOrt extends Place {
  const EisdieleOrt();

  /// Stabile Orts-ID – Schlüssel im Spielstand (`fortschritt`), in der
  /// Ort-Registry und in den Test-Keys (`ort_karte_eisdiele`).
  static const String idWert = 'eisdiele';

  @override
  String get id => idWert;

  @override
  String get name => 'Eisdiele';

  @override
  String get unterzeile => 'Sparen oder Eis?';

  @override
  Widget get pictogram => Image.asset(
    'assets/images/eis.png',
    width: 150,
    height: 150,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  @override
  Widget buildScreen(BuildContext context) => const EisdieleScreen();
}

/// Ort „Sparschwein-Rennen“ (AP2): schon sichtbar, noch zu.
class SparschweinRennenOrt extends Place {
  const SparschweinRennenOrt();

  @override
  String get id => 'sparschweinRennen';

  @override
  String get name => 'Sparschwein-Rennen';

  @override
  String get unterzeile => 'Rakete wächst mit';

  @override
  bool get nochZu => true;

  /// Schwein mit Rakete – ohne Lesen erkennbar um was es geht.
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
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

/// Ort „Wunschliste“ (AP3): schon sichtbar, noch zu.
class WunschlisteOrt extends Place {
  const WunschlisteOrt();

  @override
  String get id => 'wunschliste';

  @override
  String get name => 'Wunschliste';

  @override
  String get unterzeile => 'Wünsche sortieren';

  @override
  bool get nochZu => true;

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
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

/// Minispiel „Eisdiele“ (AP1, Akzeptanzkriterium 4): Jeden Tag bekommt das
/// Kind 1 € Taschengeld und entscheidet ohne Lesen – Eis kaufen (Eis-Bild
/// mit Münzpreis) oder sparen (Sparschwein). Ab der halben Rundenzahl wartet
/// der große Wunsch (Geschenk mit Münzpreis); nach dem letzten Tag bewertet
/// Kosmo: Reicht das Gesparte, feiert das Belohnungs-Overlay den Wunsch und
/// der Ort gilt als geschafft (Sterne, Fortschrittsring, Freischaltung über
/// den bestehenden Mechanismus); sonst bietet Kosmo „Nochmal“ an. In beiden
/// Fällen startet „Nochmal“ eine frische Sitzung bei Tag 1 – in der Belohnung
/// über den „Nochmal“-Knopf des Overlays. Alle Erklärungen spricht Kosmo
/// ([KosmoTexte.eisdiele…]); Beträge stehen nur als Münz-Reihen da, ab der
/// dritten Stufe zusätzlich als Ziffer.
///
/// Aufbau im [MinigameRahmen]: Kopfzeile mit Zurück-Kreis (zur Spielwelt)
/// und der Tages-Reihe als Fortschritts-Chip; Spielfeld mit Eis-Theke,
/// Wunsch und Sparschwein über den beiden Entscheidungs-Knöpfen; Kosmo in
/// der reservierten Fläche mit der Bild-Demo (Euro → Schwein / Euro → Eis).
/// Touch-Ziele: Knöpfe 64 dp hoch – „Eis kaufen“ / „Sparen“ über die halbe,
/// „Los!“ / „Nochmal“ über die volle Breite –, Zurück-Kreis 56 dp.
class EisdieleScreen extends StatefulWidget {
  const EisdieleScreen({super.key});

  /// Belohnung pro erfolgreicher Sitzung (Balancing wie die kurzen
  /// Minispiele der ersten Welt): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Bild-Datei des Eises (tools/gen_welt2_bilder.dart).
  static const String eisBild = 'assets/images/eis.png';

  @override
  State<EisdieleScreen> createState() => _EisdieleScreenState();
}

class _EisdieleScreenState extends State<EisdieleScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final EisdieleZustand _spiel;

  /// Zahlen ab der dritten Stufe neben den Münz-Reihen (Spezifikation).
  late final bool _mitZiffer;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jede
  /// Entscheidung lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.eisdieleAnleitung;
  int _kosmoEreignis = 0;

  /// Hat Kosmo das Erscheinen des Wunschs schon angesagt? (einmal je Sitzung)
  bool _wunschAngesagt = false;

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
    _mitZiffer = tabellenStufe(profil.stufe) >= 3;
    _spiel = EisdieleZustand(werte: EisdieleRegeln.fuer(profil.stufe))
      ..addListener(_beimSpiel);
  }

  @override
  void dispose() {
    _spiel.removeListener(_beimSpiel);
    _spiel.dispose();
    super.dispose();
  }

  /// Reagiert auf den Spielzustand: Kosmos Satz, der Erfolg im Spielstand.
  void _beimSpiel() {
    if (!mounted) return;
    switch (_spiel.phase) {
      case EisdielePhase.intro:
        _sag(KosmoTexte.eisdieleAnleitung);
      case EisdielePhase.geschafft:
        _belohnen();
      case EisdielePhase.nochmal:
        _sag(KosmoTexte.eisdieleNochNichtGenug);
      case EisdielePhase.spielen:
        if (_spiel.wunschSichtbar && !_wunschAngesagt) {
          _wunschAngesagt = true;
          _sag(KosmoTexte.eisdieleWunschDa);
        }
    }
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Der Wunsch ist gekauft: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: EisdieleScreen.belohnungXp,
        centGewinn: EisdieleScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.wunschmond,
        ort: EisdieleOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Eis kaufen: Ohne genug Geld erklärt Kosmo es, der Tag läuft weiter;
  /// mit Geld klingelt die Münze und Kosmo sagt, dass das Geld weg ist – es
  /// sei denn, der Wunsch ist gerade erschienen (dann bleibt dessen Ansage)
  /// oder der letzte Tag ist vorbei (dann bewertet Kosmo den Ausgang über
  /// [_beimSpiel]: „Nochmal“ oder die Belohnung).
  void _eisKaufen() {
    final wunschDavor = _wunschAngesagt;
    final ergebnis = _spiel.eisKaufen();
    if (ergebnis == EisdieleErgebnis.keinGeld) {
      _sound?.play(SoundEffekt.hinweis);
      _sag(KosmoTexte.eisdieleKeinGeld);
      return;
    }
    if (ergebnis != EisdieleErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    if (_spiel.phase != EisdielePhase.spielen) return;
    if (_wunschAngesagt && !wunschDavor) return;
    _sag(KosmoTexte.eisdieleEisGekauft);
  }

  void _sparen() {
    final wunschDavor = _wunschAngesagt;
    if (_spiel.sparen() != EisdieleErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    if (_spiel.phase != EisdielePhase.spielen) return;
    if (_wunschAngesagt && !wunschDavor) return;
    _sag(KosmoTexte.eisdieleGespart);
  }

  /// „Nochmal“ – aus der Nochmal-Phase (Knopf im Spielfeld) und aus der
  /// Belohnung („Nochmal“-Knopf des Overlays, Review zu PR #33: Der Knopf
  /// tat nach dem Erfolg nichts, weil die Logik nur aus `nochmal` neu
  /// startete). Beide starten eine frische Sitzung bei Tag 1: Die Logik
  /// setzt Tag, Geld, Eis und Sterne zurück, das Overlay verschwindet mit
  /// der Phase, und die Sitzungs-Merker der Oberfläche (Wunsch-Ansage,
  /// Belohnung geschrieben) stehen wieder am Anfang – der neue Durchlauf
  /// läuft wie der erste, Erfolg und Belohnung gibt es wieder einmal.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    _wunschAngesagt = false;
    _belohnt = false;
    _spiel.nochmal();
    _sag(KosmoTexte.eisdieleAnleitung);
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
        screenKey: const Key('ort_screen_eisdiele'),
        titel: 'Eisdiele',
        phase: _tageReihe(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == EisdielePhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: EisdieleScreen.belohnungXp,
                centGewinn: EisdieleScreen.belohnungCent,
                titel: 'Wunsch erfüllt!',
                spruch: KosmoTexte.eisdieleWunschErfuellt,
                beimNochmal: _nochmal,
                abzeichen: const SymbolBild(
                  Symbol.geschenk,
                  key: Key('eisdiele_wunsch_gekauft'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: die Tage als Symbole – geschaffte Tage mit Stern,
  /// der laufende mit der Tipphand, kommende leer.
  Widget _tageReihe() => Row(
    key: const Key('eisdiele_tage'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= _spiel.werte.tage; i++) ...[
        if (i > 1) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          i < _spiel.tag
              ? Symbol.stern
              : (i == _spiel.tag ? Symbol.tippen : Symbol.sternLeer),
          key: Key('eisdiele_tag_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Ein Euro → Sparschwein (sparen) oder
  /// Eis (kaufen).
  Widget _demo() => const Row(
    key: Key('eisdiele_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      GeldStueckWidget(cent: EisdieleWerte.taschengeldCent, groesse: 48),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 32),
      SizedBox(width: AppSpacing.s4),
      Sparschwein(size: 72, mitMuenze: false),
      SizedBox(width: AppSpacing.s8),
      Image(
        image: AssetImage(EisdieleScreen.eisBild),
        width: 56,
        height: 56,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    ],
  );

  Widget _spielfeld() {
    final phase = _spiel.phase;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [_theke(), _entscheidung(phase)],
    );
  }

  /// Theke mit Eis, großer Wunsch (oder sein Platzhalter) und Sparschwein
  /// mit dem Gesparten – alles über die Breite verteilt.
  Widget _theke() => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: _Karte(
          key: const Key('eisdiele_eis'),
          kind: Image.asset(
            EisdieleScreen.eisBild,
            height: 120,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          preis: _spiel.werte.eisCent,
          mitZiffer: _mitZiffer,
        ),
      ),
      const SizedBox(width: AppSpacing.s12),
      Expanded(
        child: _spiel.wunschSichtbar
            ? _Karte(
                key: const Key('eisdiele_wunsch'),
                kind: const SymbolBild(Symbol.geschenk, groesse: 112),
                preis: _spiel.werte.wunschCent,
                mitZiffer: _mitZiffer,
              )
            : const _Karte(
                key: Key('eisdiele_wunsch_platzhalter'),
                kind: SymbolBild(Symbol.frage, groesse: 96, gedaempft: true),
              ),
      ),
      const SizedBox(width: AppSpacing.s12),
      Expanded(
        child: _Karte(
          key: const Key('eisdiele_gespart'),
          kind: Sparschwein(
            size: 170,
            fuellstand:
                (_spiel.gespartCent /
                        (_spiel.werte.tage * EisdieleWerte.taschengeldCent))
                    .clamp(0.0, 1.0),
          ),
          preis: _spiel.gespartCent,
          mitZiffer: _mitZiffer,
        ),
      ),
    ],
  );

  /// Die Knöpfe der Phase: „Los!“ im Intro, „Eis kaufen“ / „Sparen“ im
  /// Spiel, „Nochmal“ nach einem Misserfolg.
  ///
  /// Alle sind Kinder der `Row` `eisdiele_knoepfe`: Ein voll breiter
  /// [PrimaryCtaButton] ist ein `SizedBox(width: double.infinity)` und braucht
  /// deshalb eine Breitengrenze – in der Reihe heißt das [Expanded] (Nachbericht
  /// zu PR #33: Ohne sie wurde der „Los!“-Knopf nicht gelayoutet). Alle Knöpfe
  /// sind [AppTouch.ziehObjekt] hoch und füllen die Knopf-Zeile vollständig.
  List<Widget> _knopfe(EisdielePhase phase) => switch (phase) {
    EisdielePhase.intro => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('eisdiele_los'),
          label: 'Los!',
          symbol: Symbol.play,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _los,
        ),
      ),
    ],
    EisdielePhase.spielen => [
      Expanded(
        child: _EntscheidKnopf(
          key: const Key('eisdiele_eis_kaufen'),
          label: 'Eis kaufen',
          bild: Image.asset(
            EisdieleScreen.eisBild,
            height: 48,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          onTap: _eisKaufen,
        ),
      ),
      const SizedBox(width: AppSpacing.s16),
      Expanded(
        child: _EntscheidKnopf(
          key: const Key('eisdiele_sparen'),
          label: 'Sparen',
          bild: const Sparschwein(size: 72, mitMuenze: false),
          onTap: _sparen,
        ),
      ),
    ],
    EisdielePhase.geschafft => const [],
    EisdielePhase.nochmal => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('eisdiele_nochmal'),
          label: 'Nochmal',
          symbol: Symbol.nochmal,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _nochmal,
        ),
      ),
    ],
  };

  Widget _entscheidung(EisdielePhase phase) {
    final knopfe = _knopfe(phase);
    if (knopfe.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const Key('eisdiele_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: knopfe),
    );
  }
}

/// Glas-Karte der Theke: Bild und darunter der Preis als Münz-Reihe.
class _Karte extends StatelessWidget {
  const _Karte({
    super.key,
    required this.kind,
    this.preis,
    this.mitZiffer = false,
  });

  final Widget kind;

  /// Preis in Cent; `null` → kein Preis (Platzhalter).
  final int? preis;
  final bool mitZiffer;

  static const BoxDecoration _deckel = BoxDecoration(
    color: AppColors.karte,
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
    border: Border.fromBorderSide(BorderSide(color: AppColors.glassRand)),
    boxShadow: AppShadows.karte,
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _deckel,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: kind),
            const SizedBox(height: AppSpacing.s8),
            MuenzReihe(cent: preis ?? 0, mitZiffer: mitZiffer),
          ],
        ),
      ),
    );
  }
}

/// Großer Entscheidungs-Knopf mit Bild und Wort (ohne Lesen verständlich),
/// mindestens [AppTouch.ziehObjekt] hoch – die Hälfte der Spielfeldbreite.
class _EntscheidKnopf extends StatelessWidget {
  const _EntscheidKnopf({
    super.key,
    required this.label,
    required this.bild,
    required this.onTap,
  });

  final String label;
  final Widget bild;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.aktion,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.button)),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.button),
          ),
          child: SizedBox(
            height: AppTouch.ziehObjekt,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: bild),
                  const SizedBox(width: AppSpacing.s12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.fliessFett.copyWith(
                        color: AppColors.aktionText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
