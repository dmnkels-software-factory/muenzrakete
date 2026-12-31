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
import '../../../widgets/game_drop_zone.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/spiel_geruest.dart';
import '../../../widgets/spiel_uhr.dart';
import '../../../widgets/wackler.dart';
import '../../../widgets/ware.dart';
import '../../../widgets/symbol_bild.dart';

/// Minispiel „Einkaufsladen: Einkaufen und bezahlen“ (AK17–AK21, AP6; Gestalt
/// nach UI-Überholung AP2).
///
/// Drei Phasen:
/// 1. **Ware wählen**: die Waren des Regals mit Preisschild (Münz-Reihe +
///    Preis) – Antippen wählt die Ware (AK17). Wie viele Waren im Regal
///    stehen und was sie kosten, ergibt sich aus dem Schwierigkeits-Profil
///    des Kindes (Issue „Sechs neue Welten …“, AP7, R7:
///    [EinkaufsladenRegeln.angebot] – 2 / 3 / 4 Waren, Preise der Stufe).
/// 2. **Bezahlen**: Münzen aus dem Geldbeutel auf die Kasse ziehen; der
///    Rest-Zähler zeigt, wie viel noch offen ist.
/// 3. **Wechselgeld**: Wird zu viel gezahlt, öffnet sich die Schublade und das
///    Kind zieht genau den Restbetrag zurück (AK18); der Rest-Zähler zählt
///    mit jeder zurückgenommenen Münze herunter.
///
/// Layout nach den harten Regeln des Entwurfs: Spielfeld zentriert, maximal
/// 720 dp breit, Zieh-Objekte ≥ 64 dp, Ziel-Boxen (Kasse, Wechselgeld-Ablage)
/// ≥ 96×96 dp mit dickem Farbrand; Warenkarten ≥ 96 dp hoch. Portrait stapelt
/// Quelle und Ziel untereinander, Querformat stellt sie nebeneinander.
///
/// Das Spielgeld der Runde kommt aus dem Beutel der Ware, **nicht** aus dem
/// echten Taschengeld: Bezahlen übt ohne Verlustgefahr (Anforderung 14). Die
/// Belohnung (+40 XP, +0,80 €, Sterne) wandert nach dem Abschluss sofort in
/// den gesicherten Spielstand (AK21, `GameState.gibBelohnung`).
class EinkaufsladenBezahlen extends Minigame {
  const EinkaufsladenBezahlen();

  /// Stabile ID – Teil der Route `/spiel/<id>` und der Test-Keys.
  static const String idWert = 'einkaufsladen_bezahlen';

  /// Ort, für den dieses Minispiel den Fortschritt schreibt (Issue „Sechs
  /// neue Welten …“, AP1): der Einkaufsladen in der ersten Welt.
  static const String ortIdWert = Welt1Orte.einkaufsladen;

  /// Belohnung pro Abschluss (Entwurf: Balancing): +40 XP und +0,80 €.
  static const int belohnungXp = 40;
  static const int belohnungCent = 80;

  @override
  String get id => idWert;

  @override
  String get name => 'Einkaufen';

  /// Wählen, bezahlen und wechseln – das anspruchsvollste Minispiel.
  @override
  int get schwierigkeit => 3;

  @override
  Widget get pictogram => const _Piktogramm();

  @override
  Widget buildScreen(BuildContext context) =>
      const EinkaufsladenBezahlenScreen();
}

/// Rechenkasse des Ladens (reine Funktionen, unabhängig testbar).
class LadenKasse {
  LadenKasse._();

  /// Füllt die Wechselgeld-Schublade für einen Betrag: die körnige Zerlegung
  /// ([Geld.stueckeln]) plus eine **Ablenk-Münze**, die größer ist als das
  /// ganze Wechselgeld – sie ist immer falsch und wird freundlich
  /// zurückgewiesen (AK20). Jede Teilmenge der Zerlegung lässt sich immer
  /// vervollständigen, das Kind kann also nie in einer Sackgasse landen.
  static List<int> schubladeFuer(int wechselgeldCent) =>
      [...Geld.stueckeln(wechselgeldCent), ablenkStueck(wechselgeldCent)]
        ..sort((a, b) => b.compareTo(a));

  /// Kleinste Stückelung, die größer als [cent] ist (die Ablenk-Münze).
  static int ablenkStueck(int cent) {
    for (final wert in const [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000]) {
      if (wert > cent) return wert;
    }
    return 2000;
  }
}

enum _Phase { wareWaehlen, bezahlen, wechselgeld, fertig }

class EinkaufsladenBezahlenScreen extends StatefulWidget {
  const EinkaufsladenBezahlenScreen({super.key});

  @override
  State<EinkaufsladenBezahlenScreen> createState() =>
      _EinkaufsladenBezahlenScreenState();
}

class _EinkaufsladenBezahlenScreenState
    extends State<EinkaufsladenBezahlenScreen> {
  _Phase _phase = _Phase.wareWaehlen;

  /// Gewählte Ware; `null` in Phase 1.
  LadenWare? _ware;

  /// Spielgeld der Runde, das noch im Beutel liegt.
  List<int> _beutel = const <int>[];

  /// Münzen, die schon auf der Kasse liegen.
  final List<int> _bezahlt = <int>[];

  /// Wechselgeld in der Schublade (noch ziehbar) und schon zurückgenommen.
  final List<int> _schublade = <int>[];
  final List<int> _zurueck = <int>[];

  /// Noch offenes Wechselgeld in Cent (Rest-Zähler, AK18).
  int _wechselgeldOffen = 0;

  /// Fehlversuche (zu viel genommene Münze); steuern die Sternevergabe.
  /// Zugleich die fortlaufende Nummer des letzten Fehler-Ereignisses an
  /// Kosmo (`kosmoEreignisNr`, 0 = noch keins): Macht das Kind denselben
  /// Fehler wieder, bleibt der Tipp derselbe, und Kosmo liest ihn trotzdem
  /// erneut vor (AP10, AK21).
  int _fehler = 0;

  /// Ziel des letzten Fehlversuchs (Wackeln) und aktueller freundlicher Tipp.
  String? _erschuettertZiel;
  String? _tipp;

  /// Belohnung des Durchlaufs – gesetzt, wenn der Einkauf geschafft ist.
  int _sternGewinn = 0;

  /// Zeitdruck nach Alter (Issue „Sechs neue Welten …“, AP7): Das Profil
  /// wird beim Start gelesen (R7) – `null` bei 6–7 Jahren, dann gibt es keine
  /// Uhr. Jede richtige Handlung zählt als Zug und startet die Uhr neu
  /// ([_zug]); läuft sie ab, ermutigt Kosmo (zählt wie ein Fehlversuch für
  /// die Sterne), und die Uhr beginnt von vorn. Ein laufendes Spiel behält
  /// sein Limit bis zum Ende.
  Duration? _zeitLimit;
  int _zug = 0;

  /// Das Regal der Runde (AP7, R7): so viele Waren wie das Profil
  /// Auswahlmöglichkeiten nennt, mit den Preisen und Beuteln der Altersstufe
  /// ([EinkaufsladenRegeln.angebot]) – beim Start aus dem Profil gelesen,
  /// ein laufendes Spiel behält sein Regal bis zum Ende.
  late final List<LadenWare> _angebot;

  /// Wurden Regal und Zeitlimit schon aus dem Profil gelesen? (Die Abhängigkeit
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
    _angebot = EinkaufsladenRegeln.angebot(profil);
  }

  SoundService? get _sound => ServiceScope.maybeOf(context)?.sound;

  LadenWare get _gewaehlteWare => _ware!;

  int get _preis => _gewaehlteWare.preisCent;

  int get _bezahltSumme => _bezahlt.fold(0, (summe, cent) => summe + cent);

  /// Noch offener Betrag beim Bezahlen (Preis minus bezahlt).
  int get _nochOffen => _preis - _bezahltSumme;

  /// Kosmos aktueller Hinweis: Tipp vor Anleitung (AK20), sonst die
  /// Phasen-Anleitung (AK19). Hinter der Belohnung (`fertig`) bleibt der
  /// Hinweis der letzten Phase stehen (Issue „Einkaufen: Kosmo-Texte passen
  /// nicht zur Situation“, AP1): Mit genommenem Wechselgeld der
  /// Wechselgeld-Text, ohne der Bezahl-Text – kein Rückfall auf die erste
  /// Phase. Das passt zur Szene darunter ([_spielBereich]).
  String get _anleitung =>
      _tipp ??
      switch (_phase) {
        _Phase.wareWaehlen => KosmoTexte.einkaufsladenWaehlen,
        _Phase.wechselgeld => KosmoTexte.einkaufsladenWechselgeld,
        _Phase.fertig => _zurueck.isNotEmpty
            ? KosmoTexte.einkaufsladenWechselgeld
            : KosmoTexte.einkaufsladenBezahlen,
        _ => KosmoTexte.einkaufsladenBezahlen,
      };

  void _wareAnnehmen(LadenWare ware) {
    _sound?.play(SoundEffekt.klick);
    setState(() {
      _ware = ware;
      _beutel = [...ware.beutelCent];
      _phase = _Phase.bezahlen;
      _tipp = null;
      _zug++;
    });
  }

  /// Die Uhr ist abgelaufen (AP7): Kosmo ermutigt, die Uhr startet neu; der
  /// Fehlversuch zählt wie eine abgelehnte Münze (AK20, kein Abzug).
  void _zeitAbgelaufen() {
    _sound?.play(SoundEffekt.hinweis);
    setState(() {
      _fehler++;
      _erschuettertZiel = null;
      _tipp = KosmoTexte.zeitUm;
      _zug++;
    });
  }

  /// Münze aus dem Beutel auf die Kasse gezogen (AK17).
  void _muenzeAufKasse(int cent) {
    _sound?.play(SoundEffekt.muenze);
    setState(() {
      _beutel.remove(cent);
      _bezahlt.add(cent);
      _tipp = null;
      _zug++;
      final summe = _bezahltSumme;
      if (summe == _preis) {
        // Genau bezahlt: Einkauf geschafft, kein Wechselgeld nötig.
        _abschliessen();
      } else if (summe > _preis) {
        // Zu viel gezahlt: Schublade öffnet sich (AK18).
        _wechselgeldOffen = summe - _preis;
        _schublade
          ..clear()
          ..addAll(LadenKasse.schubladeFuer(_wechselgeldOffen));
        _phase = _Phase.wechselgeld;
      }
    });
  }

  /// Münze aus der Schublade zurückgenommen (AK18). Eine Münze, die größer
  /// ist als der Rest, wird freundlich abgelehnt (AK20) – ohne Abzug.
  void _wechselgeldNehmen(int cent) {
    if (cent > _wechselgeldOffen) {
      _sound?.play(SoundEffekt.hinweis);
      setState(() {
        _fehler++;
        _erschuettertZiel = 'wechselgeld_fach';
        _tipp = KosmoTexte.einkaufsladenTippZuViel;
      });
      return;
    }
    _sound?.play(SoundEffekt.muenze);
    setState(() {
      _schublade.remove(cent);
      _zurueck.add(cent);
      _wechselgeldOffen -= cent;
      _tipp = null;
      _zug++;
      if (_wechselgeldOffen == 0) _abschliessen();
    });
  }

  /// Einkauf geschafft: Belohnung in den Spielstand schreiben (AK21,
  /// Anforderung 10 und 13) und Overlay zeigen. Der Ort gilt damit als
  /// geschafft (Fortschritt je Ort, Issue „Sechs neue Welten …“, AP1).
  void _abschliessen() {
    _phase = _Phase.fertig;
    _sternGewinn = GameState.sterneFuerFehler(_fehler);
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: EinkaufsladenBezahlen.belohnungXp,
        centGewinn: EinkaufsladenBezahlen.belohnungCent,
        sterneGewinn: _sternGewinn,
        welt: Welt1Orte.welt,
        ort: EinkaufsladenBezahlen.ortIdWert,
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

  /// „Nochmal“ (Entwurf: Ergebnis-Screen): frischer Einkauf über dieselbe
  /// Route – alle Phasen beginnen von vorn.
  void _nochmal(BuildContext context) {
    _sound?.play(SoundEffekt.klick);
    Navigator.of(context)
        .pushReplacementNamed(MrRoutes.spiel(EinkaufsladenBezahlen.idWert));
  }

  @override
  Widget build(BuildContext context) {
    return MinigameRahmen(
      screenKey: const Key('spiel_screen_${EinkaufsladenBezahlen.idWert}'),
      titel: 'Einkaufen',
      phase: _phaseAnzeige(kompakt: false),
      phaseKompakt: _phaseAnzeige(kompakt: true),
      zurueck: () => _zurueckZumOrt(context),
      spielfeld: _spielBereich(),
      kosmoText: _anleitung,
      kosmoEreignisNr: _fehler,
      demo: _demo(),
      // Unter dem Belohnungs-Overlay bleibt die letzte Szene sichtbar.
      overlay: _phase == _Phase.fertig
          ? BelohnungsOverlay(
              sterne: _sternGewinn,
              xpGewinn: EinkaufsladenBezahlen.belohnungXp,
              centGewinn: EinkaufsladenBezahlen.belohnungCent,
              beimNochmal: () => _nochmal(context),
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
    final (symbol, text, keyName) = switch (_phase) {
      _Phase.wareWaehlen => (Symbol.laden, 'Ware wählen', 'phase_ware'),
      _Phase.wechselgeld => (
        Symbol.sparschwein,
        'Wechselgeld',
        'phase_wechselgeld',
      ),
      _ => (Symbol.kasse, 'Bezahlen', 'phase_bezahlen'),
    };
    return Container(
      key: Key(keyName),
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
          SymbolBild(symbol, groesse: kompakt ? 20 : 26),
          SizedBox(width: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          Text(
            text,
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
      child: LayoutBuilder(
        builder: (context, mass) {
          final kompakt = SpielGeruest.istKompakt(context);
          final quer = mass.maxWidth >= mass.maxHeight;
          return switch (_phase) {
            _Phase.wareWaehlen => _wareWaehlBereich(kompakt: kompakt),
            _Phase.bezahlen => _bezahlenBereich(quer, kompakt: kompakt),
            _Phase.wechselgeld => _wechselgeldBereich(kompakt: kompakt),
            // Unter dem Belohnungs-Overlay bleibt die letzte Szene sichtbar.
            _Phase.fertig =>
              _schublade.isEmpty && _zurueck.isEmpty
                  ? _bezahlenBereich(quer, kompakt: kompakt)
                  : _wechselgeldBereich(kompakt: kompakt),
          };
        },
      ),
    );
  }

  /// Phase 1 (AK17): die Waren des Regals mit Bild, Name und Preisschild
  /// (Münz-Reihe + Preis) – Antippen wählt. Karten ≥ 96 dp hoch (Entwurf
  /// Abschnitt 4); Wrap bricht um, statt zu überlaufen.
  Widget _wareWaehlBereich({required bool kompakt}) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpacing.s12,
        runSpacing: AppSpacing.s12,
        children: [
          for (final ware in _angebot)
            _WarenKarte(
              ware: ware,
              kompakt: kompakt,
              onTap: () => _wareAnnehmen(ware),
            ),
        ],
      ),
    );
  }

  /// Phase 2 (AK17): gewählte Ware mit Preis und Geldbeutel als Quelle, die
  /// Kasse (Drop-Ziel) daneben/darunter – Portrait untereinander, Querformat
  /// nebeneinander (Entwurf Abschnitt 4).
  Widget _bezahlenBereich(bool quer, {required bool kompakt}) {
    final quelle = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _gewaehlteWareKarte(kompakt: kompakt),
        SizedBox(height: kompakt ? AppSpacing.s8 : AppSpacing.s16),
        _beutelReihe(kompakt: kompakt),
      ],
    );
    if (quer || kompakt) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(child: Center(child: quelle)),
          SizedBox(width: kompakt ? AppSpacing.s16 : AppSpacing.s24),
          Flexible(child: _kasse(kompakt: kompakt)),
        ],
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        quelle,
        const SizedBox(height: AppSpacing.s24),
        _kasse(kompakt: kompakt),
      ],
    );
  }

  /// Phase 3 (AK18): Schublade mit Wechselgeld als Quelle, Ablage des Kindes
  /// mit Rest-Zähler als Ziel – Münzen zurückziehen, bis der Rest bei null
  /// ist. Auf Tablets untereinander, im kompakten Phone-Querformat
  /// nebeneinander, damit beide vollständig in die verfügbare Höhe passen.
  Widget _wechselgeldBereich({required bool kompakt}) {
    if (kompakt) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(child: Center(child: _schubladeCard(kompakt: true))),
          const SizedBox(width: AppSpacing.s16),
          Flexible(child: _wechselgeldFach(kompakt: true)),
        ],
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _schubladeCard(kompakt: false),
        const SizedBox(height: AppSpacing.s24),
        _wechselgeldFach(kompakt: false),
      ],
    );
  }

  Widget _gewaehlteWareKarte({required bool kompakt}) {
    final ware = _gewaehlteWare;
    return Container(
      key: const Key('ware_gewaehlt'),
      padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s16),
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
                WareBild(ware: ware.id, groesse: 52),
                const SizedBox(width: AppSpacing.s8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ware.name, style: AppText.fliessFett),
                    const SizedBox(height: AppSpacing.s4),
                    PreisSchild(
                      key: const Key('preis_gewaehlt'),
                      preisCent: _preis,
                      muenzGroesse: 20,
                      textGroesse: 16,
                    ),
                  ],
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                WareBild(ware: ware.id, groesse: 104),
                const SizedBox(height: AppSpacing.s4),
                Text(ware.name, style: AppText.karte),
                const SizedBox(height: AppSpacing.s8),
                PreisSchild(
                  key: const Key('preis_gewaehlt'),
                  preisCent: _preis,
                ),
              ],
            ),
    );
  }

  /// Die Kasse: Drop-Ziel für Münzen (AK17) – Ziel-Box nach Entwurf mit
  /// dickem Farbrand. Das Display zeigt die gezahlte Summe, darunter liegen
  /// die eingezahlten Münzen; der Rest-Zähler nennt den noch offenen Betrag
  /// mit Münz-Symbol (Entwurf Abschnitt 4).
  Widget _kasse({required bool kompakt}) {
    return GameDropZone<int>(
      key: const Key('kasse'),
      breite: kompakt ? 240 : 300,
      padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s12),
      onNehmen: _muenzeAufKasse,
      inhalt: (context, aktiv) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Display: Summe der eingezahlten Münzen.
          Container(
            key: const Key('kasse_bezahlt'),
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: kompakt ? 2 : AppSpacing.s4,
            ),
            decoration: const BoxDecoration(
              color: AppColors.anzeigeFlaeche,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
            ),
            child: Center(
              child: Text(
                Geld.anzeigen(_bezahltSumme),
                style: (kompakt ? AppText.fliessFett : AppText.karte).copyWith(
                  color: AppColors.anzeigeText,
                ),
              ),
            ),
          ),
          SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          SizedBox(
            height: kompakt ? 40 : 48,
            child: Center(
              child: _bezahlt.isEmpty
                  ? SymbolBild(
                      Symbol.tippen,
                      groesse: kompakt ? 32 : 40,
                      gedaempft: true,
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final cent in _bezahlt)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: GeldStueckWidget(
                                cent: cent,
                                groesse: kompakt ? 36 : 44,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          // Rest-Zähler: noch offener Betrag mit Münz-Symbol.
          Container(
            key: const Key('kasse_rest'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GeldStueckWidget(cent: 10, groesse: kompakt ? 24 : 30),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    _nochOffen > 0
                        ? 'noch ${Geld.anzeigen(_nochOffen)}'
                        : 'bezahlt!',
                    style: kompakt
                        ? AppText.hinweisLeiste.copyWith(
                            fontWeight: FontWeight.w700,
                          )
                        : AppText.fliessFett,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Die geöffnete Schublade des Verkäufers mit dem Wechselgeld (AK18): die
  /// Münzen sind ziehbar, die zu große Ablenk-Münze bleibt nach einem
  /// freundlichen Tipp liegen (AK20).
  Widget _schubladeCard({required bool kompakt}) {
    return Container(
      key: const Key('schublade'),
      padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.gold,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
        boxShadow: AppShadows.karte,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Schublade',
            style: (kompakt
                    ? AppText.hinweisLeiste.copyWith(
                        fontWeight: FontWeight.w700,
                      )
                    : AppText.fliessFett)
                .copyWith(color: AppColors.textAufGold),
          ),
          SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.s8,
              vertical: kompakt ? AppSpacing.s8 : AppSpacing.s12,
            ),
            decoration: const BoxDecoration(
              color: AppColors.karte,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.s4,
              runSpacing: AppSpacing.s4,
              children: [
                for (final cent in _schublade)
                  ZiehbaresGeldstueck(
                    cent: cent,
                    keyPraefix: 'schublade',
                    groesse: kompakt ? 52 : 84,
                    minGroesse: kompakt ? AppTouch.min : AppTouch.ziehObjekt,
                    padding: EdgeInsets.symmetric(
                      horizontal: kompakt ? AppSpacing.s4 : 9,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Ablage des Kindes fürs Wechselgeld: Drop-Ziel (AK18) mit Rest-Zähler.
  /// Eine zu große Münze lässt die Ablage wackeln und Kosmo einen Tipp
  /// geben – die Münze bleibt in der Schublade (AK20, keine Bestrafung).
  Widget _wechselgeldFach({required bool kompakt}) {
    return Wackler(
      nr: _erschuettertZiel == 'wechselgeld_fach' ? _fehler : 0,
      child: GameDropZone<int>(
        key: const Key('wechselgeld_fach'),
        breite: kompakt ? 240 : 300,
        padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s12),
        akzentfarbe: AppColors.gold,
        onNehmen: _wechselgeldNehmen,
        inhalt: (context, aktiv) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Rest-Zähler: noch ausstehendes Wechselgeld mit Münz-Symbol.
            Container(
              key: const Key('wechselgeld_rest'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GeldStueckWidget(cent: 50, groesse: kompakt ? 24 : 30),
                    const SizedBox(width: AppSpacing.s8),
                    Text(
                      'noch ${Geld.anzeigen(_wechselgeldOffen)}',
                      style: kompakt
                          ? AppText.hinweisLeiste.copyWith(
                              fontWeight: FontWeight.w700,
                            )
                          : AppText.fliessFett,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
            // Ablage: das schon zurückgenommene Wechselgeld.
            Container(
              key: const Key('wechselgeld_geld'),
              width: double.infinity,
              height: kompakt ? 64 : 96,
              decoration: BoxDecoration(
                color: AppColors.primaer.withValues(alpha: 0.12),
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.chip),
                ),
              ),
              child: Center(
                child: _zurueck.isEmpty
                    ? SymbolBild(
                        Symbol.sparschwein,
                        groesse: kompakt ? 36 : 44,
                        gedaempft: true,
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final cent in _zurueck)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: GeldStueckWidget(
                                  cent: cent,
                                  groesse: kompakt ? 44 : 64,
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _beutelReihe({required bool kompakt}) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: kompakt ? AppSpacing.s4 : AppSpacing.s8,
        runSpacing: kompakt ? AppSpacing.s4 : AppSpacing.s8,
        children: [
          for (final cent in _beutel)
            ZiehbaresGeldstueck(
              cent: cent,
              groesse: kompakt ? 56 : 84,
              minGroesse: kompakt ? AppTouch.min : AppTouch.ziehObjekt,
              padding: EdgeInsets.symmetric(
                horizontal: kompakt ? AppSpacing.s4 : 9,
              ),
            ),
        ],
      ),
    );
  }

  /// Anleitung als Bild ohne Worte (AK19): Ware antippen · Münze auf die
  /// Kasse · Wechselgeld von der Kasse zurückholen. Rein lesbar.
  Widget _demo() {
    return Container(
      key: const Key('anleitung_demo'),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
        boxShadow: AppShadows.karte,
      ),
      child: switch (_phase) {
        _Phase.wareWaehlen => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const WareBild(ware: WarenIds.apfel, groesse: 44),
            const SymbolBild(Symbol.tippen, groesse: 30),
            const SymbolBild(Symbol.pfeilRechts, groesse: 28),
            const SymbolBild(Symbol.haken, groesse: 34),
          ],
        ),
        _Phase.wechselgeld => const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SymbolBild(Symbol.kasse, groesse: 36),
            SymbolBild(Symbol.pfeilLinks, groesse: 28),
            GeldStueckWidget(cent: 50, groesse: 44),
          ],
        ),
        _ => const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GeldStueckWidget(cent: 100, groesse: 44),
            SymbolBild(Symbol.pfeilRechts, groesse: 28),
            SymbolBild(Symbol.kasse, groesse: 38),
          ],
        ),
      },
    );
  }
}

/// Warenkarte der Phase 1: großes Bild, Name und Preisschild – rein per Touch
/// wählbar, jede Karte mindestens 96 dp hoch (Entwurf Abschnitt 4).
class _WarenKarte extends StatelessWidget {
  const _WarenKarte({
    required this.ware,
    required this.onTap,
    this.kompakt = false,
  });

  final LadenWare ware;
  final VoidCallback onTap;
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${ware.name} kaufen, Preis ${Geld.anzeigen(ware.preisCent)}',
      child: DecoratedBox(
        // Stabile Key-Konvention seit AP6 (`ware_<id>`) – die Tests der
        // Abnahme finden die Warenkarte darüber.
        key: Key('ware_${ware.id}'),
        decoration: const BoxDecoration(
          color: AppColors.karte,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
          boxShadow: AppShadows.karte,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.karte),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(kompakt ? AppSpacing.s8 : AppSpacing.s12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WareBild(ware: ware.id, groesse: kompakt ? 68 : 104),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    ware.name,
                    style: kompakt ? AppText.fliessFett : AppText.karte,
                  ),
                  SizedBox(height: kompakt ? AppSpacing.s4 : AppSpacing.s8),
                  PreisSchild(
                    key: Key('preis_${ware.id}'),
                    preisCent: ware.preisCent,
                    muenzGroesse: kompakt ? 20 : 30,
                    textGroesse: kompakt ? 18 : 26,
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

/// Piktogramm des Minigame-Einstiegs: Münze fliegt auf die Kasse – auch ohne
/// Lesen verständlich (Anforderung 6). Liegt auf der getönten Vorschau-
/// Fläche der Auswahl-Karte (Bereichsfarbe Blau).
class _Piktogramm extends StatelessWidget {
  const _Piktogramm();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GeldStueckWidget(cent: 100, groesse: 46),
        SizedBox(width: 2),
        SymbolBild(Symbol.pfeilRechts, groesse: 26),
        SizedBox(width: 2),
        SymbolBild(Symbol.kasse, groesse: 56),
      ],
    );
  }
}
