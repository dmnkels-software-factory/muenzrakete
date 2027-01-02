import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/jobs_logik.dart';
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
import '../../../widgets/spiel_uhr.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';
import 'fleissstern_orte.dart';

/// Minispiel „Jobs“ auf dem Fleißstern (AP10, Akzeptanzkriterium 3): Kosmo
/// erklärt den Ort („Such dir einen Job aus – jede Arbeit bringt Lohn!“) und
/// das Kind wählt zwischen drei Kacheln: **Blumen gießen**, **Roboter
/// putzen** und **Pakete sortieren** – drei Geschicklichkeitsspiele hinter
/// einem Ort. Jeder Job besteht aus [JobsWerte.einheiten] Arbeitsschritten,
/// die das Kind vor Ablauf der Uhr ([SpielUhr] in der Kopfzeile, die Logik
/// selbst hat keinen Timer) schafft; jeder erledigte Schritt bringt
/// [JobsWerte.lohnCentJeEinheit] Lohn in den Lohntopf (Münz-Reihe oben):
///
/// - **Blumen gießen**: eine Reihe Knospen mit der Gießkanne darunter; jede
///   angetippte Blume blüht auf.
/// - **Roboter putzen**: der schmutzige Roboter mit dem Schwamm darunter und
///   einer Reihe Flecken; jeder angetippte Fleck ist weg (Haken).
/// - **Pakete sortieren**: ein Paket mit Farbpunkt, darunter die Kisten mit
///   Farbpunkten; die Kiste mit demselben Farbpunkt nimmt das Paket, die
///   falsche wackelt (Fehlversuch, Kosmo erklärt).
///
/// Sind alle drei Jobs erledigt, feiert die Belohnung den Ort (Sterne über
/// die Fehlversuche und abgelaufenen Uhren, Fortschritt, Freischaltung der
/// Zinsinsel und Raketenteil über den bestehenden Mechanismus). Läuft die
/// Uhr ab, bietet Kosmo „Nochmal“ an – der Job steht wieder zur Wahl, der
/// schon verdiente Lohn bleibt. „Nochmal“ in der Feier startet ein neues
/// Spiel mit leerem Topf.
///
/// Alles ohne Lesen: Blume, Roboter, Fleck, Paket und Kiste als Bilder, der
/// Lohn als Münz-Reihe (ab Altersstufe 3 zusätzlich als Ziffer), Farbpunkte
/// als Kreise in den Bereichsfarben, Fortschritt als Stern-Reihe über den
/// drei Jobs und Füllbalken über den Einheiten; Kosmo erklärt jeden Schritt
/// per Sprachausgabe ([KosmoTexte.jobs…]). Zeitlimit, Einheiten und Lohn
/// richten sich nach der Altersstufe ([JobsRegeln]: 60 / 50 / 45 s,
/// 3 / 4 / 5 Einheiten, 1 / 1 / 2 € je Einheit).
///
/// Aufbau im [MinigameRahmen] (wie die Spiele der Welten davor): Kopfzeile
/// mit Zurück-Kreis (zur Spielwelt), dem Fortschritt als Stern-Reihe und –
/// während ein Job läuft – der Uhr; Spielfeld in fester Größe (688 × 576 dp,
/// auf kleineren Flächen maßstäblich verkleinert) mit dem Lohntopf, der
/// Szene (Job-Wahl oder der laufende Job) und der Knopf-Zeile („Los!“ /
/// „Nochmal“, 64 dp hoch); Kosmo in der reservierten Fläche mit der
/// Bild-Demo (Gießkanne → Blume, Lohn-Münze).
///
/// Schlüssel (für Tests): `ort_screen_jobs`, `jobs_los`, `jobs_nochmal`,
/// `jobs_knoepfe`, `jobs_fortschritt_$i` (Stern je Job), `jobs_lohntopf`,
/// `jobs_lohn` (Münz-Reihe), `jobs_einheiten` (Füllbalken),
/// `jobs_kachel_<name>` (Job-Wahl: `blumen`, `roboter`, `pakete`),
/// `jobs_szene_<name>` (laufender Job), `jobs_einheit_$i` (Blume bzw. Fleck
/// als Tippfläche), `jobs_giesskanne` (die Gießkanne unter der Blumenreihe),
/// `jobs_einheiten_fuellung` (die Füllung des Balkens), `jobs_paket`,
/// `jobs_paket_farbe`, `jobs_kiste_$i`, `jobs_kiste_farbe_$i`.
class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie die Orte der
  /// Welten davor): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Lohntopf-Karte (dp).
  static const double lohntopfHoehe = 88;

  /// Höhe der Szene (dp): Job-Wahl oder der laufende Job.
  static const double szeneHoehe = 400;

  /// Bild-Dateien (tools/gen_welt5_bilder.dart).
  static const String giesskanneBild = JobsOrt.giesskanneBild;
  static const String blumeBild = 'assets/images/blume.png';
  static const String roboterBild = JobsOrt.roboterBild;
  static const String fleckBild = 'assets/images/fleck.png';
  static const String schwammBild = 'assets/images/schwamm.png';
  static const String paketBild = JobsOrt.paketBild;
  static const String kisteBild = 'assets/images/kiste.png';
  static const String lohntopfBild = 'assets/images/geldsack.png';

  /// Größe der Blume bzw. des Flecks in einer Einheiten-Zelle (dp).
  static const double einheitGroesse = 120;

  /// Größe des Roboters im Putz-Job (dp).
  static const double roboterGroesse = 240;

  /// Größe des Pakets im Sortier-Job (dp).
  static const double paketGroesse = 180;

  /// Größe der Kisten (dp).
  static const double kisteGroesse = 140;

  /// Durchmesser eines Farbpunkts am Paket und an den Kisten (dp).
  static const double farbpunktGroesse = 40;

  /// Größe der Münzen im Lohntopf (dp).
  static const double muenzGroesse = 36;

  /// Größe der Einheiten-Sternchen (Haken / leerer Stern) im Lohntopf (dp).
  static const double sternchenGroesse = 20;

  /// Breite der Fortschritts-Spalte im Lohntopf (Füllbalken und Sternchen,
  /// dp): fest, damit sie auch mit fünf Einheiten (116 dp Sternchen-Reihe)
  /// Platz hat und der Münz-Reihe eine begrenzte Fläche bleibt – der Lohn
  /// wächst mit jedem abgebrochenen Job weiter (kein Deckel), die Reihe
  /// verkleinert sich dann ([FittedBox], `scaleDown`) statt überzulaufen
  /// (Test-Befund zu PR #48: 13 € als 1-€-Stücke ließen der Spalte 56 dp).
  static const double einheitenBreite = 120;

  /// Größe der Gießkanne unter der Blumenreihe bzw. des Schwamms unter dem
  /// Roboter (dp) – das Werkzeug gehört zum Job-Bild (Entwurf, Welt 5).
  static const double werkzeugGroesse = 64;

  /// Deckkraft einer noch offenen Einheit (Knospe, Fleck wartet).
  static const double offenOpazitaet = 0.45;

  /// Zufall für die Farbpunkte der Pakete; `null` → der Zufall der App.
  /// Tests geben einen Seed.
  final Random? random;

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final JobsZustand _spiel;

  /// Zeigt den Lohn zusätzlich als Ziffer (ab Altersstufe 3) und stückelt
  /// die Stufen 1–2 in 1-€-Stücke (Tabelle 1: gezählt, nicht gerechnet).
  late bool _mitZiffer;
  late bool _einEuroStuecke;

  bool _gestartet = false;

  /// Nummer des laufenden Jobs: jede Wahl zählt hoch und startet die Uhr
  /// neu, falls sie stehen bleibt.
  int _zug = 0;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.jobsAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs und die Kiste, deren Knopf wackelt
  /// ([Wackler]); ein richtiges Paket bringt beides zurück.
  int _wackelNr = 0;
  int? _wackelKiste;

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
    _spiel = JobsZustand(
      werte: JobsRegeln.fuer(profil.stufe),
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

  /// Alle Jobs geschafft: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: JobsScreen.belohnungXp,
        centGewinn: JobsScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.fleissStern,
        ort: JobsOrt.idWert,
      ),
    );
  }

  /// „Los!“: Die Job-Wahl steht, Kosmo ruft zur Wahl.
  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
    _sag(KosmoTexte.jobsWaehlen);
  }

  /// Das Kind wählt einen Job: Die Uhr beginnt, Kosmo erklärt den Job.
  void _jobWaehlen(JobArt job) {
    if (!_spiel.jobWaehlen(job)) return;
    _sound?.play(SoundEffekt.klick);
    setState(() => _zug++);
    _sag(switch (job) {
      JobArt.blumen => KosmoTexte.jobsBlumenAnleitung,
      JobArt.roboter => KosmoTexte.jobsRoboterAnleitung,
      JobArt.pakete => KosmoTexte.jobsPaketeAnleitung,
    });
  }

  /// Blume gegossen bzw. Fleck weggeputzt: Die Münze klingelt in den Topf;
  /// ist der Job damit fertig, bewertet Kosmo ([_jobEnde]).
  void _einheitTippen(int i) {
    if (_spiel.erledigt != i) return;
    if (_spiel.einheitErledigen() != JobsErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    _jobEnde();
  }

  /// Das Kind tippt die Kiste [kiste] an: Stimmt der Farbpunkt, nimmt sie
  /// das Paket (Münzklang, nächstes Paket oder Job-Ende); sonst wackelt der
  /// Knopf und Kosmo erklärt den Farbpunkt.
  void _kisteTippen(int kiste) {
    switch (_spiel.paketSortieren(kiste)) {
      case JobsErgebnis.geschlossen:
        return;
      case JobsErgebnis.ok:
        _sound?.play(SoundEffekt.muenze);
        setState(() {
          _wackelNr = 0;
          _wackelKiste = null;
        });
        _jobEnde();
      case JobsErgebnis.falsch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _wackelKiste = kiste;
        });
        _sag(KosmoTexte.jobsPaketFalsch);
    }
  }

  /// Nach einem zählenden Schritt: Ist der Job fertig, sagt Kosmo den Lohn
  /// (bei allen drei Jobs: den Erfolgssatz und die Belohnung); sonst
  /// schweigt er – das Kind arbeitet schnell.
  void _jobEnde() {
    if (_spiel.phase == JobsPhase.wahl) {
      _sag(KosmoTexte.jobsJobGeschafft(_spiel.lohnCent));
    } else if (_spiel.phase == JobsPhase.geschafft) {
      _sound?.play(SoundEffekt.erfolg);
      _belohnen();
      _sag(KosmoTexte.jobsFertig);
    }
  }

  /// Die Uhr ist abgelaufen: Der Job endet ohne Erfolg, Kosmo bietet
  /// „Nochmal“ an (die Logik entscheidet, ob noch einer läuft).
  void _zeitUm() {
    if (_spiel.phase != JobsPhase.spielen) return;
    _spiel.zeitAbgelaufen();
    _sag(KosmoTexte.jobsZeitUm);
  }

  /// „Nochmal“ – aus der Nochmal-Phase (Knopf im Spielfeld): zurück zur
  /// Job-Wahl, Kosmo ruft zur Wahl.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != JobsPhase.nochmal) return;
    setState(() {
      _wackelNr = 0;
      _wackelKiste = null;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.jobsWaehlen);
  }

  /// „Nochmal“ – aus der Feier: ein neues Spiel mit leerem Topf, gleich in
  /// der Job-Wahl; die Sitzungs-Merker stehen wieder am Anfang.
  void _neu() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != JobsPhase.geschafft) return;
    setState(() {
      _belohnt = false;
      _wackelNr = 0;
      _wackelKiste = null;
    });
    _spiel.neu();
    _sag(KosmoTexte.jobsWaehlen);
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
        screenKey: const Key('ort_screen_jobs'),
        titel: 'Jobs',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == JobsPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: JobsScreen.belohnungXp,
                centGewinn: JobsScreen.belohnungCent,
                titel: 'Alle Jobs geschafft!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_jobEnde]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _neu,
                abzeichen: const _Bild(
                  JobsScreen.giesskanneBild,
                  key: Key('jobs_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: je Job ein Stern – erledigte voll, der laufende mit
  /// der Tipphand, offene leer (ohne Lesen zählbar); während eines Jobs
  /// rechts daneben die Uhr mit dem Zeitlimit.
  Widget _fortschritt() {
    final sterne = Row(
      key: const Key('jobs_fortschritt'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, job) in JobArt.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s4),
          SymbolBild(_jobSymbol(job), key: Key('jobs_fortschritt_$i'), groesse: 28),
        ],
      ],
    );
    if (_spiel.phase != JobsPhase.spielen) return sterne;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        sterne,
        const SizedBox(width: AppSpacing.s8),
        SpielUhr(limit: _spiel.werte.zeitLimit, zug: _zug, beiAbgelaufen: _zeitUm),
      ],
    );
  }

  Symbol _jobSymbol(JobArt job) => _spiel.istErledigt(job)
      ? Symbol.stern
      : _spiel.job == job
      ? Symbol.tippen
      : Symbol.sternLeer;

  /// Bild-Demo ohne Worte neben Kosmo: Gießkanne → Blume → Münze („Arbeit
  /// bringt Lohn“).
  Widget _demo() => Row(
    key: const Key('jobs_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      const _Bild(JobsScreen.giesskanneBild, groesse: 48),
      const SymbolBild(Symbol.pfeilRechts, groesse: 24),
      const SizedBox(width: AppSpacing.s4),
      const _Bild(JobsScreen.blumeBild, groesse: 56),
      const SymbolBild(Symbol.pfeilRechts, groesse: 24),
      const SizedBox(width: AppSpacing.s4),
      MuenzReihe(
        cent: _spiel.werte.lohnCentJeEinheit,
        groesse: 36,
        einEuroStuecke: true,
      ),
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
        width: JobsScreen.feldBreite,
        height: JobsScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_lohntopf(), _szene(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Der Lohntopf: Geldsack mit dem Lohn als Münz-Reihe (Stufen 1–2 in
  /// zählbaren 1-€-Stücken, ab Stufe 3 mit Ziffer) und rechts die
  /// Fortschritts-Spalte (Füllbalken der Einheiten des laufenden Jobs, darunter
  /// die Sternchen) in fester Breite ([JobsScreen.einheitenBreite]).
  ///
  /// Die Münz-Reihe füllt die Fläche dazwischen ([Expanded]) und beginnt links
  /// am Geldsack: Ist der Lohn breiter als die Fläche (jeder abgebrochene Job
  /// lässt seinen Lohn stehen, die Stufen 1–2 zählen jeden Euro als Stück),
  /// verkleinert sie sich proportional ([MuenzReihe] → `FittedBox`,
  /// `scaleDown`) statt die Fortschritts-Spalte zu verdrängen – die Stücke
  /// bleiben zählbar und liegen vollständig im Topf; die Spalte steht immer
  /// am rechten Rand, egal wie viel Lohn im Topf ist.
  Widget _lohntopf() => _karte(
    key: const Key('jobs_lohntopf'),
    hoehe: JobsScreen.lohntopfHoehe,
    kind: Row(
      children: [
        const _Bild(JobsScreen.lohntopfBild, key: Key('jobs_lohntopf_bild'), groesse: 64),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: MuenzReihe(
              key: const Key('jobs_lohn'),
              cent: _spiel.lohnCent,
              groesse: JobsScreen.muenzGroesse,
              mitZiffer: _mitZiffer,
              einEuroStuecke: _einEuroStuecke,
              zifferStil: AppText.karte,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        SizedBox(
          width: JobsScreen.einheitenBreite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                key: const Key('jobs_einheiten'),
                borderRadius: BorderRadius.circular(AppRadius.balken),
                child: SizedBox(
                  height: AppSpacing.s16,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: AppColors.bahn),
                      // Die Füllung beginnt links und wächst nach rechts –
                      // bei `StackFit.expand` wäre sie sonst mittig
                      // ausgerichtet (Sichtprüfung zu PR #48).
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: _spiel.fortschritt,
                        child: Container(
                          key: const Key('jobs_einheiten_fuellung'),
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _spiel.werte.einheiten; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.s4),
                    SymbolBild(
                      i < _spiel.erledigt ? Symbol.haken : Symbol.sternLeer,
                      key: Key('jobs_einheit_stern_$i'),
                      groesse: JobsScreen.sternchenGroesse,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  /// Die Szene: im Intro und in der Wahl die drei Job-Kacheln (erledigte mit
  /// Haken, gedämpft), während eines Jobs dessen Spiel, in der Nochmal-Phase
  /// die stehengebliebene Szene.
  Widget _szene() => SizedBox(
    width: JobsScreen.feldBreite,
    height: JobsScreen.szeneHoehe,
    child: switch (_spiel.phase) {
      JobsPhase.intro || JobsPhase.wahl || JobsPhase.geschafft => _wahl(),
      JobsPhase.spielen || JobsPhase.nochmal => switch (_spiel.job!) {
        JobArt.blumen => _blumen(),
        JobArt.roboter => _roboter(),
        JobArt.pakete => _pakete(),
      },
    },
  );

  /// Die Job-Wahl: drei Kacheln mit Bild und Wort; erledigte Jobs tragen den
  /// Haken und lassen sich nicht mehr antippen (im Intro ist nichts wählbar).
  Widget _wahl() => Row(
    key: const Key('jobs_wahl'),
    children: [
      for (final (i, job) in JobArt.values.indexed) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s16),
        Expanded(child: _jobKachel(job)),
      ],
    ],
  );

  Widget _jobKachel(JobArt job) {
    final erledigt = _spiel.istErledigt(job);
    final waehlbar = _spiel.phase == JobsPhase.wahl && !erledigt;
    final kachel = _karte(
      key: Key('jobs_kachel_${job.name}'),
      hell: waehlbar,
      kind: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              _Bild(_jobBild(job), key: Key('jobs_kachel_bild_${job.name}'), groesse: 160),
              if (erledigt)
                Container(
                  key: Key('jobs_kachel_haken_${job.name}'),
                  width: AppTouch.comfort,
                  height: AppTouch.comfort,
                  decoration: const BoxDecoration(
                    color: AppColors.karte,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(child: SymbolBild(Symbol.haken, groesse: 40)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(_jobLabel(job), style: AppText.karte, textAlign: TextAlign.center),
        ],
      ),
    );
    if (!waehlbar) {
      return KeyedSubtree(
        key: Key('jobs_kachel_fläche_${job.name}'),
        child: IgnorePointer(
          child: Opacity(opacity: erledigt ? 0.55 : 1, child: kachel),
        ),
      );
    }
    return GestureDetector(
      key: Key('jobs_kachel_fläche_${job.name}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _jobWaehlen(job),
      child: kachel,
    );
  }

  String _jobLabel(JobArt job) => switch (job) {
    JobArt.blumen => 'Blumen gießen',
    JobArt.roboter => 'Roboter putzen',
    JobArt.pakete => 'Pakete sortieren',
  };

  String _jobBild(JobArt job) => switch (job) {
    JobArt.blumen => JobsScreen.giesskanneBild,
    JobArt.roboter => JobsScreen.roboterBild,
    JobArt.pakete => JobsScreen.paketBild,
  };

  /// Blumen gießen: eine Reihe Blumen mit der Gießkanne darunter (Entwurf:
  /// „Gießkanne unter Blumenreihe“ – wie der Schwamm beim Roboter); die
  /// offenen stehen als Knospen gedämpft, jede angetippte blüht auf (Pop
  /// 300 ms) und ist nicht mehr tippbar. Die Reihe hat die Höhe einer
  /// Einheit, damit Kanne und Reihe zusammen in der Szene stehen.
  Widget _blumen() => Column(
    key: const Key('jobs_szene_blumen'),
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      SizedBox(
        height: JobsScreen.einheitGroesse,
        child: Row(
          children: [
            for (var i = 0; i < _spiel.werte.einheiten; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s16),
              Expanded(child: _einheitsZelle(i, kind: const _Bild(JobsScreen.blumeBild, groesse: JobsScreen.einheitGroesse))),
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.s8),
      const _Bild(JobsScreen.giesskanneBild, key: Key('jobs_giesskanne'), groesse: JobsScreen.werkzeugGroesse),
    ],
  );

  /// Roboter putzen: links der Roboter mit dem Schwamm darunter, rechts die
  /// Flecken; die offenen stehen voll sichtbar da, jeder angetippte Fleck
  /// ist weg (blendet aus, Haken im Topf) – der Fortschritt ist ohne Lesen
  /// an der Szene zu sehen.
  Widget _roboter() => Row(
    key: const Key('jobs_szene_roboter'),
    children: [
      SizedBox(
        width: JobsScreen.roboterGroesse,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              // Der Roboter glänzt, wenn alle Flecken weg sind.
              opacity: _spiel.erledigt == _spiel.werte.einheiten ? 1 : 0.85,
              child: const _Bild(JobsScreen.roboterBild, key: Key('jobs_roboter_bild'), groesse: JobsScreen.roboterGroesse),
            ),
            const SizedBox(height: AppSpacing.s8),
            const _Bild(JobsScreen.schwammBild, key: Key('jobs_schwamm'), groesse: JobsScreen.werkzeugGroesse),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.s16),
      Expanded(
        child: Row(
          children: [
            for (var i = 0; i < _spiel.werte.einheiten; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: _einheitsZelle(
                  i,
                  erledigtAusblenden: true,
                  kind: const _Bild(JobsScreen.fleckBild, groesse: JobsScreen.einheitGroesse),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );

  /// Pakete sortieren: oben das Paket mit seinem Farbpunkt, darunter die
  /// Kisten mit Farbpunkten als Knöpfe; die falsche Kiste wackelt.
  Widget _pakete() => Column(
    key: const Key('jobs_szene_pakete'),
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      _mitFarbpunkt(
        farbe: AppColors.bereich(_spiel.paketFarbe ?? 0),
        punktKey: const Key('jobs_paket_farbe'),
        kind: KeyedSubtree(
          key: ValueKey<int>(_spiel.erledigt),
          child: const _Bild(JobsScreen.paketBild, key: Key('jobs_paket'), groesse: JobsScreen.paketGroesse),
        ),
      ),
      Row(
        key: const Key('jobs_kisten'),
        children: [
          for (var i = 0; i < _spiel.werte.kisten; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s16),
            Expanded(child: _kistenKnopf(i)),
          ],
        ],
      ),
    ],
  );

  Widget _kistenKnopf(int i) {
    final aktiv = _spiel.phase == JobsPhase.spielen;
    final knopf = _karte(
      key: Key('jobs_kiste_$i'),
      hell: aktiv,
      kind: _mitFarbpunkt(
        farbe: AppColors.bereich(i),
        punktKey: Key('jobs_kiste_farbe_$i'),
        kind: _Bild(JobsScreen.kisteBild, key: Key('jobs_kiste_bild_$i'), groesse: JobsScreen.kisteGroesse),
      ),
    );
    final flaeche = aktiv
        ? GestureDetector(
            key: Key('jobs_kiste_fläche_$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _kisteTippen(i),
            child: knopf,
          )
        : KeyedSubtree(
            key: Key('jobs_kiste_fläche_$i'),
            child: IgnorePointer(child: knopf),
          );
    return Wackler(
      key: Key('jobs_kiste_wackler_$i'),
      nr: _wackelKiste == i ? _wackelNr : 0,
      child: flaeche,
    );
  }

  /// Eine Einheiten-Zelle (Blume bzw. Fleck): offen → tippbar (Tippfläche
  /// ≥ 48 dp, `jobs_einheit_$i`), erledigt → nicht mehr tippbar.
  ///
  /// Blumen (Standard): Knospe gedämpft, die gegossene Blume blüht hell auf
  /// (Pop). Flecken ([erledigtAusblenden]): Der offene Fleck steht voll
  /// sichtbar da, der weggeputzte blendet aus – der Fortschritt ist ohne
  /// Lesen an der Szene zu sehen.
  Widget _einheitsZelle(int i, {required Widget kind, bool erledigtAusblenden = false}) {
    final erledigt = i < _spiel.erledigt;
    final naechste = i == _spiel.erledigt && _spiel.phase == JobsPhase.spielen;
    final inhalt = AnimatedOpacity(
      opacity: erledigt
          ? (erledigtAusblenden ? 0 : 1)
          : (erledigtAusblenden ? 1 : JobsScreen.offenOpazitaet),
      duration: AppMotion.normal,
      curve: AppMotion.kurve,
      child: kind,
    );
    final zelle = Center(
      child: FittedBox(
        // In einer schmalen Zelle (fünf Einheiten neben dem Roboter) verkleinert
        // sich das Bild, statt über die Zelle zu ragen.
        fit: BoxFit.scaleDown,
        child: KeyedSubtree(
          key: ValueKey<bool>(erledigt),
          child: TweenAnimationBuilder<double>(
            // Der Pop gehört zur aufblühenden Blume; ein Fleck, der
            // verschwindet, skaliert nicht.
            tween: Tween(begin: erledigt && !erledigtAusblenden ? 0.6 : 1.0, end: 1.0),
            duration: AppMotion.normal,
            curve: AppMotion.kurve,
            builder: (context, t, child) => Transform.scale(scale: t, child: child),
            child: inhalt,
          ),
        ),
      ),
    );
    if (naechste) {
      return GestureDetector(
        key: Key('jobs_einheit_$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _einheitTippen(i),
        child: zelle,
      );
    }
    return KeyedSubtree(
      key: Key('jobs_einheit_$i'),
      child: IgnorePointer(child: zelle),
    );
  }

  /// Ein Bild mit Farbpunkt oben rechts (Paket und Kiste): der Punkt ist ein
  /// Kreis in [farbe] mit dunkler Kontur, [JobsScreen.farbpunktGroesse] groß.
  Widget _mitFarbpunkt({
    required Color farbe,
    required Key punktKey,
    required Widget kind,
  }) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      kind,
      Positioned(
        right: 0,
        top: 0,
        child: Container(
          key: punktKey,
          width: JobsScreen.farbpunktGroesse,
          height: JobsScreen.farbpunktGroesse,
          decoration: BoxDecoration(
            color: farbe,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.text, width: 3),
          ),
        ),
      ),
    ],
  );

  /// Die Knopf-Zeile: „Los!“ im Intro; „Nochmal“ nach einer abgelaufenen
  /// Uhr; sonst leer, die Zeile hält ihre Höhe, damit nichts springt. In der
  /// Feier deckt die Belohnung das Feld. Die Symbole stehen in Koralle auf
  /// der weißen Pille (der weiße Kreispfeil wäre unsichtbar).
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      JobsPhase.intro => PrimaryCtaButton(
        key: const Key('jobs_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: AppTouch.ziehObjekt,
        onTap: _los,
      ),
      JobsPhase.nochmal => PrimaryCtaButton(
        key: const Key('jobs_nochmal'),
        label: 'Nochmal',
        symbol: Symbol.nochmal,
        symbolFarbe: AppColors.aktionText,
        vollerBreite: true,
        hoehe: AppTouch.ziehObjekt,
        onTap: _nochmal,
      ),
      JobsPhase.wahl || JobsPhase.spielen || JobsPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('jobs_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }

  /// Die Fläche einer Karte: Glas-Karte mit [kind] mittig; [hell] → heller
  /// Rand (wählbare Kachel, Kiste im Spiel).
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
