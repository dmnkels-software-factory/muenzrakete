import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/welt1_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt1_orte.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/sparschwein.dart';
import '../../../widgets/spiel_geruest.dart';
import '../../../widgets/spiel_uhr.dart';
import '../../../widgets/symbol_bild.dart';

/// Minispiel „Sparabenteuer: Münzen sparen“ (AK22–AK26, AP7; Gestalt nach
/// UI-Überholung AP2).
///
/// Das Kind wirft die Runden-Münzen per Drag-and-drop in ein eigenes
/// Sparschwein: Jede Münze fliegt in einer Wurf-Parabel in den Schlitz, das
/// Schwein hüpft, klirrt und der Füllstand wächst sichtbar (AK22). Eine zu
/// große Münze (die Ablenk-Münze über dem Runden-Ziel) wird freundlich
/// zurückgewiesen – Kosmo erklärt, die Münze bleibt liegen, nichts wird
/// abgezogen (AK25). Ist das Runden-Ziel erreicht, wird gefeiert (AK23): Das
/// Belohnungs-Overlay zeigt Sterne, XP und Taschengeld, und das gesparte
/// Spielgeld bleibt zusätzlich im echten Sparschwein der Bank (AK26,
/// Entwurf-Balancing: +40 XP, +0,30 €).
///
/// Layout nach den harten Regeln des Entwurfs: Spielfeld zentriert, maximal
/// 720 dp breit, Zieh-Objekte ≥ 64 dp, das Sparschwein als Ziel-Box weit
/// über 96×96 dp; Münzen oben, Ziele unten (Portrait) – in beiden Formaten
/// ohne Overflow (Wrap statt Skalierung).
class SparAbenteuerWerfen extends Minigame {
  const SparAbenteuerWerfen();

  /// Stabile ID – Teil der Route `/spiel/<id>` und der Test-Keys.
  static const String idWert = 'sparabenteuer_werfen';

  /// Belohnung pro Abschluss (Entwurf: Balancing): +40 XP und +0,30 €.
  static const int belohnungXp = 40;
  static const int belohnungCent = 30;

  /// Runden-Ziel der **mittleren Stufe** (8–9 Jahre) – die Runde, die ein
  /// Spiel ohne Altersangabe spielt. Welches Ziel und welche Münzen die
  /// aktuelle Runde hat, ergibt sich aus dem Schwierigkeits-Profil des Kindes
  /// ([SparabenteuerRegeln.runde], AP7); diese Konstanten dienen nur als
  /// Referenz für Tests ohne Alter.
  static final int rundenZielCent =
      SparabenteuerRegeln.runden[Altersstufe.jahr8bis9]!.zielCent;

  /// Spielgeld der Runde der mittleren Stufe (8–9 Jahre), große Werte zuerst:
  /// Die Stücke bis zum Ziel summieren sich genau darauf; das Stück darüber
  /// ist die **Ablenk-Münze** – sie passt nie hinein und wird freundlich
  /// abgelehnt (AK25, gleiche Idee wie die Wechselgeld-Schublade in AP6).
  static final List<int> rundenMuenzen =
      SparabenteuerRegeln.runden[Altersstufe.jahr8bis9]!.muenzenCent;

  @override
  String get id => idWert;

  /// Ort, für den dieses Minispiel den Fortschritt schreibt (Issue „Sechs
  /// neue Welten …“, AP1): die Bank in der ersten Welt.
  static const String ortIdWert = Welt1Orte.bank;

  @override
  String get name => 'Sparabenteuer';

  /// Münzen werfen bis das Ziel voll ist – der leichte Einstieg.
  @override
  int get schwierigkeit => 1;

  @override
  Widget get pictogram => const _Piktogramm();

  @override
  Widget buildScreen(BuildContext context) => const SparAbenteuerScreen();
}

enum _Phase { werfen, fertig }

class SparAbenteuerScreen extends StatefulWidget {
  const SparAbenteuerScreen({super.key});

  @override
  State<SparAbenteuerScreen> createState() => _SparAbenteuerScreenState();
}

class _SparAbenteuerScreenState extends State<SparAbenteuerScreen> {
  _Phase _phase = _Phase.werfen;

  /// Spielgeld der Runde, das noch nicht geworfen wurde.
  List<int> _muenzen = const <int>[];

  /// Die Runde (Ziel und Spielgeld) der Altersstufe des Kindes (AP7, R7) –
  /// beim Start aus dem Profil gelesen ([SparabenteuerRegeln.runde]); ein
  /// laufendes Spiel behält seine Runde bis zum Ende.
  late final SparabenteuerRunde _runde;

  /// Noch offener Betrag bis zum Runden-Ziel (AK22).
  int _rest = 0;

  /// Abgelehnte Würfe (zu große Münze); steuern die Sternevergabe. Zugleich
  /// die fortlaufende Nummer des letzten Fehler-Ereignisses an Kosmo
  /// (`kosmoEreignisNr`, 0 = noch keins): Wirft das Kind dieselbe zu große
  /// Münze wieder, bleibt der Tipp derselbe, und Kosmo liest ihn trotzdem
  /// erneut vor (AP10, AK21).
  int _fehler = 0;

  /// Aktueller freundlicher Tipp (AK25); `null` = nur die Anleitung.
  String? _tipp;

  /// Sterne des Durchlaufs – gesetzt, wenn das Ziel erreicht ist.
  int _sternGewinn = 0;

  /// Zeitdruck nach Alter (Issue „Sechs neue Welten …“, AP7): Das Profil
  /// wird beim Start gelesen (R7) – `null` bei 6–7 Jahren, dann gibt es keine
  /// Uhr. Jeder angenommene Wurf zählt als Zug und startet die Uhr neu
  /// ([_zug]); läuft sie ab, ermutigt Kosmo (zählt wie ein Fehlversuch für
  /// die Sterne), und die Uhr beginnt von vorn.
  Duration? _zeitLimit;
  int _zug = 0;

  /// Wurden Runde und Zeitlimit schon aus dem Profil gelesen? (Die Abhängigkeit
  /// vom Spielstand meldet jede Änderung – gelesen wird nur beim Start.)
  bool _gestartet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gestartet) return;
    _gestartet = true;
    final profil =
        ZustandScope.maybeOf(context)?.schwierigkeit ?? schwierigkeitsProfil(null);
    _zeitLimit = zeitLimitFuer(profil.zeitdruck);
    _runde = SparabenteuerRegeln.runde(profil);
    _muenzen = [..._runde.muenzenCent];
    _rest = _runde.zielCent;
  }

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  /// Bereits im Schwein der Runde (AK22: wächst mit jedem Wurf sichtbar).
  int get _eingeworfen => _runde.zielCent - _rest;

  double get _fuellstand => _eingeworfen / _runde.zielCent;

  /// Kosmos aktueller Hinweis: Tipp vor Anleitung (AK25).
  String get _anleitung => _tipp ?? KosmoTexte.sparabenteuerAnleitung;

  /// Wurf annehmen oder freundlich zurückweisen (AK25). Wird vom
  /// Sparschwein als Drop-Ziel aufgerufen; bei `false` wackelt das Schwein
  /// und die Münze bleibt in der Reihe – ohne jeden Abzug.
  bool _einwerfen(int cent) {
    if (cent > _rest) {
      _sound?.play(SoundEffekt.hinweis);
      setState(() {
        _fehler++;
        _tipp = KosmoTexte.sparabenteuerTippZuGross;
      });
      return false;
    }
    setState(() {
      _muenzen = [..._muenzen]..remove(cent);
      _rest -= cent;
      _tipp = null;
      _zug++;
      if (_rest == 0) _abschliessen();
    });
    return true;
  }

  /// Die Uhr ist abgelaufen (AP7): Kosmo ermutigt, die Uhr startet neu; der
  /// Fehlversuch zählt wie eine abgelehnte Münze (AK25, kein Abzug).
  void _zeitAbgelaufen() {
    _sound?.play(SoundEffekt.hinweis);
    setState(() {
      _fehler++;
      _tipp = KosmoTexte.zeitUm;
      _zug++;
    });
  }

  /// Sparziel der Runde erreicht: Spielgeld bleibt im echten Sparschwein
  /// (AK22/AK26), Belohnung wandert sofort in den gesicherten Spielstand
  /// (AK26, Anforderung 10 und 13) und die Feier erscheint (AK23). Der Ort
  /// gilt damit als geschafft (Fortschritt je Ort, Issue „Sechs neue
  /// Welten …“, AP1).
  void _abschliessen() {
    _phase = _Phase.fertig;
    _sternGewinn = GameState.sterneFuerFehler(_fehler);
    final stand = ZustandScope.maybeOf(context);
    unawaited(stand?.insSparschweinLegen(_runde.zielCent));
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: SparAbenteuerWerfen.belohnungXp,
        centGewinn: SparAbenteuerWerfen.belohnungCent,
        sterneGewinn: _sternGewinn,
        welt: Welt1Orte.welt,
        ort: SparAbenteuerWerfen.ortIdWert,
      ),
    );
  }

  Future<void> _zurueckZumOrt(BuildContext context) async {
    _sound?.play(SoundEffekt.klick);
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  /// „Nochmal“ (Entwurf: Ergebnis-Screen): frische Runde über dieselbe
  /// Route – neue Münzen, leeres Runden-Schwein.
  void _nochmal(BuildContext context) {
    _sound?.play(SoundEffekt.klick);
    Navigator.of(context)
        .pushReplacementNamed(MrRoutes.spiel(SparAbenteuerWerfen.idWert));
  }

  @override
  Widget build(BuildContext context) {
    return MinigameRahmen(
      screenKey: const Key('spiel_screen_${SparAbenteuerWerfen.idWert}'),
      titel: 'Sparabenteuer',
      phase: _phaseAnzeige(kompakt: false),
      phaseKompakt: _phaseAnzeige(kompakt: true),
      zurueck: () => _zurueckZumOrt(context),
      spielfeld: _spielBereich(),
      kosmoText: _anleitung,
      kosmoEreignisNr: _fehler,
      demo: _demo(),
      overlay: _phase == _Phase.fertig
          ? BelohnungsOverlay(
              sterne: _sternGewinn,
              xpGewinn: SparAbenteuerWerfen.belohnungXp,
              centGewinn: SparAbenteuerWerfen.belohnungCent,
              titel: 'Sparziel erreicht!',
              spruch: KosmoTexte.sparzielErreicht,
              beimNochmal: () => _nochmal(context),
              abzeichen: const SymbolBild(
                Symbol.geschenk,
                key: Key('ziel_erreicht'),
                groesse: 64,
              ),
            )
          : null,
    );
  }

  /// Phasen-Chip mit Uhr (AP7): ab 8 Jahren steht rechts vom Chip die
  /// Spiel-Uhr, nach Spielende nicht mehr.
  Widget _phaseAnzeige({required bool kompakt}) => phaseMitUhr(
    phase: _phasenChip(kompakt: kompakt),
    zeitLimit: _zeitLimit,
    zug: _zug,
    beiAbgelaufen: _zeitAbgelaufen,
    kompakt: kompakt,
    fertig: _phase == _Phase.fertig,
  );

  /// Phasen-Chip: Piktogramm + Text, nicht interaktiv – nur Orientierung.
  /// Im kompakten Phone-Querformat 40 dp hoch für die 64-dp-Fußzeile.
  Widget _phasenChip({required bool kompakt}) {
    return Container(
      key: const Key('phase_werfen'),
      height: kompakt ? 40 : null,
      padding: kompakt
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.s8,
              vertical: AppSpacing.s4,
            )
          : const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s8,
            ),
      decoration: BoxDecoration(
        color: AppColors.blau.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.chip)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SymbolBild(Symbol.sparschwein, groesse: kompakt ? 20 : 26),
          SizedBox(width: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          Text(
            'Sparen',
            style: kompakt
                ? AppText.hinweisLeiste.copyWith(fontWeight: FontWeight.w700)
                : AppText.fliessFett,
          ),
        ],
      ),
    );
  }

  Widget _spielBereich() {
    return RepaintBoundary(
      child: Builder(
        builder: (context) {
          final kompakt = SpielGeruest.istKompakt(context);
          if (kompakt) {
            // Im kompakten Phone-Querformat stehen Münzen + Sparziel-Karte
            // links und das Sparschwein rechts daneben – beide bleiben groß
            // genug für Touch/Drag und passen ohne Scrollen in 188 dp Höhe.
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _muenzenReihe(kompakt: true),
                      const SizedBox(height: AppSpacing.s12),
                      _zielKarte(kompakt: true),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s24),
                _sparschweinKarte(kompakt: true),
              ],
            );
          }
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _muenzenReihe(kompakt: false),
              const SizedBox(height: AppSpacing.s24),
              // Sparschwein (Ziel) und Runden-Ziel als Block – Wrap hält beide
              // neben- bzw. untereinander, ohne je zu überlaufen.
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.s16,
                  runSpacing: AppSpacing.s16,
                  children: [
                    _sparschweinKarte(kompakt: false),
                    _zielKarte(kompakt: false),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Das Sparschwein der Runde: Drop-Ziel mit Wurf-Parabel, Hüpfer und
  /// Klirren; darunter der sichtbar wachsende Füllstand (AK22).
  Widget _sparschweinKarte({required bool kompakt}) {
    return Container(
      key: const Key('sparschwein_karte'),
      padding: kompakt
          ? const EdgeInsets.fromLTRB(
              AppSpacing.s12,
              AppSpacing.s4,
              AppSpacing.s12,
              AppSpacing.s8,
            )
          : const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              AppSpacing.s8,
              AppSpacing.s16,
              AppSpacing.s12,
            ),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        boxShadow: AppShadows.karte,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SparschweinZiel(
            size: kompakt ? 152 : 280,
            fuellstand: _fuellstand,
            beiEinzahlung: _einwerfen,
          ),
          SizedBox(height: kompakt ? 2 : AppSpacing.s4),
          Text(
            key: const Key('fuellstand_anzeige'),
            'im Schwein: ${Geld.anzeigen(_eingeworfen)}',
            style: kompakt
                ? AppText.hinweisLeiste.copyWith(fontWeight: FontWeight.w700)
                : AppText.fliessFett,
          ),
        ],
      ),
    );
  }

  /// Das Runden-Ziel als Geschenk-Piktogramm mit Rest-Zähler und
  /// Fortschrittsbalken (AK22/AK25: ohne Lesen als „Schwein wird voll“
  /// erkennbar).
  Widget _zielKarte({required bool kompakt}) {
    final fortschritt = _fuellstand.clamp(0.0, 1.0);
    final balken = SizedBox(
      width: kompakt ? 180 : 200,
      height: kompakt ? 12 : 16,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.chip)),
        child: Stack(
          children: [
            Container(color: AppColors.primaer.withValues(alpha: 0.14)),
            FractionallySizedBox(
              widthFactor: fortschritt,
              child: Container(color: AppColors.primaer),
            ),
          ],
        ),
      ),
    );
    return Container(
      key: const Key('runden_ziel'),
      padding: EdgeInsets.all(kompakt ? AppSpacing.s12 : AppSpacing.s16),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        boxShadow: AppShadows.karte,
      ),
      child: kompakt
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SymbolBild(
                  Symbol.geschenk,
                  key: Key('sparziel_piktogramm'),
                  groesse: 40,
                ),
                const SizedBox(width: AppSpacing.s8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Sparziel',
                          style: AppText.hinweisLeiste.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Text(
                          key: const Key('sparziel_rest'),
                          _rest > 0 ? 'noch ${Geld.anzeigen(_rest)}' : 'voll!',
                          style: AppText.hinweisLeiste.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    balken,
                  ],
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SymbolBild(
                  Symbol.geschenk,
                  key: Key('sparziel_piktogramm'),
                  groesse: 56,
                ),
                const SizedBox(height: AppSpacing.s4),
                const Text('Sparziel', style: AppText.karte),
                const SizedBox(height: AppSpacing.s4),
                // Der Rest-Betrag in Weiß wie der Kartenname (UI-Überholung 2,
                // Teil 2 – AP9): In der Primärfarbe las er sich auf dem dunklen
                // Glas kaum – auf den Bildschirmfotos wirkte die untere Hälfte
                // abgeschnitten, obwohl Balken und Text 8 dp auseinanderliegen.
                Text(
                  key: const Key('sparziel_rest'),
                  _rest > 0 ? 'noch ${Geld.anzeigen(_rest)}' : 'voll!',
                  style: AppText.karte,
                ),
                const SizedBox(height: AppSpacing.s8),
                balken,
              ],
            ),
    );
  }

  /// Die Runden-Münzen am oberen Rand des Spielfelds, ziehbar (AK22).
  Widget _muenzenReihe({required bool kompakt}) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: kompakt ? AppSpacing.s4 : AppSpacing.s8,
        runSpacing: kompakt ? AppSpacing.s4 : AppSpacing.s8,
        children: [
          for (final cent in _muenzen)
            ZiehbaresGeldstueck(
              cent: cent,
              groesse: kompakt ? 52 : 84,
              minGroesse: kompakt ? AppTouch.min : AppTouch.ziehObjekt,
              padding: EdgeInsets.symmetric(
                horizontal: kompakt ? AppSpacing.s4 : 9,
              ),
            ),
        ],
      ),
    );
  }

  /// Anleitung als Bild ohne Worte (AK25): Münze in der Hand · in den Schlitz
  /// werfen · Schwein wird voll. Rein lesbar, nicht interaktiv.
  Widget _demo() {
    return Container(
      key: const Key('anleitung_demo'),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
        boxShadow: AppShadows.karte,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GeldStueckWidget(cent: 50, groesse: 44),
          SymbolBild(Symbol.pfeilRunter, groesse: 30),
          SymbolBild(Symbol.sparschwein, groesse: 44),
          SymbolBild(Symbol.pfeilRechts, groesse: 24),
          SymbolBild(Symbol.geschenk, groesse: 34),
        ],
      ),
    );
  }
}

/// Piktogramm des Minigame-Einstiegs: Münze fliegt ins Sparschwein – auch ohne
/// Lesen verständlich (Anforderung 6). Liegt auf der getönten Vorschau-
/// Fläche der Auswahl-Karte (Bereichsfarbe Blau).
class _Piktogramm extends StatelessWidget {
  const _Piktogramm();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GeldStueckWidget(cent: 50, groesse: 46),
        SizedBox(width: 2),
        SymbolBild(Symbol.pfeilRechts, groesse: 26),
        SizedBox(width: 2),
        SymbolBild(Symbol.sparschwein, groesse: 56),
      ],
    );
  }
}
