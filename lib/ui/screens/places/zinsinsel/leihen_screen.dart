import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/leihen_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt6_schwierigkeit.dart';
import '../../../../core/state/alter_stufe.dart';
import '../../../../core/state/game_state.dart';
import '../../../../core/welten/welt_id.dart';
import '../../../routes.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/companion.dart';
import '../../../widgets/entscheid_knopf.dart';
import '../../../widgets/minigame_rahmen.dart';
import '../../../widgets/muenz_reihe.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';
import 'zinsinsel_orte.dart';

/// Minispiel „Leihen kostet etwas“ (AP14, Akzeptanzkriterium 1): Kosmo leiht
/// dem Kind Geld – in gleich großen Stücken –, das Kind legt die Stücke
/// Stück für Stück in die Rückgabe und dazu die **rote** Münze aus seinem
/// eigenen Beutel: das kostet das Leihen. Will es ohne die rote Münze
/// „Fertig“ sein, wackelt die Rückgabe und Kosmo erklärt, dass Geliehenes
/// teurer zurückkommt (ein Fehlversuch); mit der letzten Münze ist der Ort
/// geschafft (Sterne, Fortschrittsring, Freischaltung über den bestehenden
/// Mechanismus). Alle Erklärungen spricht Kosmo ([KosmoTexte.leihen…]);
/// Beträge stehen nur als Münzen da: In den Stufen 1–2 ist jedes Stück ein
/// 1-€-Stück (fünf gelbe, eine rote), ab der dritten Stufe 2-€-Stücke
/// (fünf gelbe, eine rote) zusätzlich als Ziffer (40 sp).
///
/// Aufbau im [MinigameRahmen]: Kopfzeile mit Zurück-Kreis (zur Spielwelt)
/// und dem Rückgabe-Fortschritt als Chip (fünf Sterne und die rote Münze);
/// Spielfeld mit Kosmo und seinem Angebot (links), der Rückgabe-Leiste mit
/// sechs Fächern (rechts), darunter „Dein Geld“ – die geliehenen Stücke und
/// der eigene Beutel mit der roten Münze – und der Knopf-Zeile („Los!“,
/// „Geld nehmen“, „Fertig“); Kosmo in der reservierten Fläche mit der
/// Bild-Demo (Hand → gelbes Stück → rote Münze → Haken). Touch-Ziele: Knöpfe
/// 64 dp hoch, Münzen beim Kind 64 dp, Zurück-Kreis 56 dp.
class LeihenScreen extends StatefulWidget {
  const LeihenScreen({super.key});

  /// Belohnung pro erfolgreicher Sitzung (Balancing wie die kurzen
  /// Minispiele der ersten Welt): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Bild-Dateien (tools/gen_welt6_bilder.dart): die Hand mit dem Geld
  /// (Kachel, Knopf „Geld nehmen“, Abzeichen), die rote Münze, Kosmo und der
  /// eigene Geldbeutel.
  static const String handBild = 'assets/images/leihen_hand.png';
  static const String roteMuenzeBild = 'assets/images/muenze_rot.png';
  static const String kosmoBild = 'assets/images/kosmo.png';
  static const String geldsackBild = 'assets/images/geldsack.png';

  @override
  State<LeihenScreen> createState() => _LeihenScreenState();
}

class _LeihenScreenState extends State<LeihenScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final LeihZustand _spiel;

  /// Zahlen ab der dritten Stufe neben den Münzen (Spezifikation).
  late final bool _mitZiffer;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jede
  /// Handlung lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.leihenAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs („Fertig“ ohne die rote Münze) für den
  /// Wackler.
  int _fehlversuch = 0;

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
    _spiel = LeihZustand(werte: LeihRegeln.fuer(profil.stufe))
      ..addListener(_beimSpiel);
  }

  @override
  void dispose() {
    _spiel.removeListener(_beimSpiel);
    _spiel.dispose();
    super.dispose();
  }

  /// Reagiert auf den Spielzustand: der Erfolg im Spielstand. Die Sätze
  /// setzt die jeweilige Handlung.
  void _beimSpiel() {
    if (!mounted) return;
    if (_spiel.phase == LeihPhase.geschafft) _belohnen();
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Alles ist zurück: Belohnung und Ort in den Spielstand – Sterne,
  /// Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: LeihenScreen.belohnungXp,
        centGewinn: LeihenScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.zinsinsel,
        ort: LeihenOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
    _sag(KosmoTexte.leihenNehmen);
  }

  /// Das Kind nimmt das Geld: Die Stücke wandern zu ihm, die Rückgabe beginnt.
  void _nehmen() {
    if (_spiel.geldNehmen() != LeihErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    _sag(KosmoTexte.leihenGeliehen(_spiel.werte.geliehenCent));
  }

  /// Ein Stück zurück: Kosmo zählt, oder hebt die rote Münze hervor. Mit der
  /// letzten Münze ist der Ort geschafft (Belohnung über [_beimSpiel]).
  void _muenzeZurueck({required bool rote}) {
    if (_spiel.muenzeZurueck(rote: rote) != LeihErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    if (_spiel.phase == LeihPhase.geschafft) {
      _sound?.play(SoundEffekt.erfolg);
      return;
    }
    if (rote) {
      _sag(KosmoTexte.leihenRoteZurueck);
      return;
    }
    _sag(
      KosmoTexte.leihenStueckZurueck(
        _spiel.gelieheneZurueck,
        _spiel.anzahlGeliehene,
      ),
    );
  }

  /// „Fertig“ ohne die rote Münze: Kosmo erklärt, dass Geliehenes teurer
  /// zurückkommt; die Rückgabe wackelt.
  void _fertig() {
    if (_spiel.fertigTippen() != LeihErgebnis.roteFehlt) return;
    _sound?.play(SoundEffekt.hinweis);
    setState(() => _fehlversuch++);
    _sag(KosmoTexte.leihenRoteFehlt);
  }

  /// „Nochmal“ – aus der Belohnung: Kosmo hält das Geld wieder hin (die
  /// Logik setzt Rückgabe, Fehler und Sterne zurück); die Belohnung
  /// verschwindet mit der Phase, und der neue Durchlauf läuft wie der erste –
  /// Erfolg und Belohnung gibt es wieder einmal.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    _belohnt = false;
    _fehlversuch = 0;
    _spiel.nochmal();
    _sag(KosmoTexte.leihenNochmal);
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
        screenKey: const Key('ort_screen_leihen'),
        titel: 'Leihen kostet etwas',
        phase: _fortschrittsChip(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == LeihPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: LeihenScreen.belohnungXp,
                centGewinn: LeihenScreen.belohnungCent,
                titel: 'Alles zurückgegeben!',
                spruch: KosmoTexte.leihenFertig(
                  _spiel.werte.geliehenCent,
                  _spiel.werte.zurueckCent,
                  _spiel.werte.kostenCent,
                ),
                beimNochmal: _nochmal,
                abzeichen: Image.asset(
                  LeihenScreen.handBild,
                  key: const Key('leihen_abzeichen'),
                  width: 72,
                  height: 72,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: die geliehenen Stücke als Sterne (zurück = voll) und
  /// die rote Münze (gedämpft, bis sie zurück ist).
  Widget _fortschrittsChip() => Row(
    key: const Key('leihen_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.anzahlGeliehene; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          i < _spiel.gelieheneZurueck ? Symbol.stern : Symbol.sternLeer,
          key: Key('leihen_fortschritt_$i'),
          groesse: 28,
        ),
      ],
      const SizedBox(width: AppSpacing.s8),
      RoteMuenze(
        key: const Key('leihen_fortschritt_rote'),
        groesse: 28,
        stueckCent: _spiel.stueckCent,
        gedaempft: !_spiel.roteZurueck,
      ),
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Hand mit Geld → gelbes Stück → rote
  /// Münze → Haken (alles zurück).
  Widget _demo() => Row(
    key: const Key('leihen_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _hand(56),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s4),
      GeldStueckWidget(cent: _spiel.stueckCent, groesse: 48),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s4),
      RoteMuenze(groesse: 48, stueckCent: _spiel.stueckCent),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.haken, groesse: 40),
    ],
  );

  Widget _hand(double groesse) => Image.asset(
    LeihenScreen.handBild,
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  /// Das Spielfeld: die Szene (Kosmo mit Angebot – Rückgabe-Leiste, darunter
  /// „Dein Geld“) über der Knopf-Zeile; die Szene nimmt den Platz, den der
  /// Rahmen lässt, die Knopf-Zeile ist fest 64 dp hoch.
  Widget _spielfeld() => Column(
    children: [
      Expanded(child: _szene()),
      _entscheidung(_spiel.phase),
    ],
  );

  Widget _szene() => Column(
    key: const Key('leihen_szene'),
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      // Obere Zeile: Kosmo mit dem Geld – die Rückgabe-Leiste daneben.
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          key: const Key('leihen_theke'),
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _kosmoMitAngebot(),
            const SizedBox(width: AppSpacing.s24),
            _rueckgabe(),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.s16),
      _deinGeld(),
    ],
  );

  /// Abstand zwischen Kosmo (Rakete mit Flamme unten) und seiner Angebots-
  /// Karte. Die Flamme endet nur knapp über der Bild-Kante, und mit den
  /// Ziffern ab der dritten Stufe wird die Karte höher – mit 8 dp stand ihre
  /// Oberkante an der Flamme (Sichtprüfung zu PR #53, Foto ap14-0-7: 10 Jahre
  /// auf dem Fire HD 10). 16 dp halten die Karte auch dann klar von der Figur
  /// getrennt (in der eingepassten Intro-Zeile entsprechend mitverkleinert,
  /// mindestens aber die 12 dp zwischen getrennten Blöcken).
  static const double abstandKosmoKarte = AppSpacing.s16;

  /// Kosmo mit der Angebots-Karte: Solange er das Geld hält (Intro und
  /// „Geld nehmen“), liegen die Stücke auf der Karte; nach dem Nehmen ist
  /// die Hand leer (Platzhalter). Die Ziffer nennt weiter den Betrag, das
  /// Kosmo geliehen hat.
  Widget _kosmoMitAngebot() {
    final angebotDa =
        _spiel.phase == LeihPhase.intro || _spiel.phase == LeihPhase.leihen;
    return Column(
      key: const Key('leihen_kosmo_bereich'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          LeihenScreen.kosmoBild,
          key: const Key('leihen_kosmo'),
          width: 150,
          height: 150,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
        const SizedBox(height: abstandKosmoKarte),
        _karte(
          karteKey: const Key('leihen_angebot'),
          inhalt: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: angebotDa ? 1 : SymbolBild.platzhalterOpazitaet,
                child: _hand(80),
              ),
              const SizedBox(height: AppSpacing.s8),
              if (angebotDa)
                Wrap(
                  key: const Key('leihen_angebot_muenzen'),
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final (i, cent) in _spiel.gelieheneStuecke.indexed)
                      GeldStueckWidget(
                        key: Key('leihen_angebot_muenze_$i'),
                        cent: cent,
                        groesse: 48,
                      ),
                  ],
                )
              else
                const SymbolBild(
                  Symbol.sternLeer,
                  key: Key('leihen_angebot_leer'),
                  groesse: 40,
                ),
              if (_mitZiffer) ...[
                const SizedBox(height: AppSpacing.s4),
                Text(
                  MuenzReihe.kurz(_spiel.werte.geliehenCent),
                  key: const Key('leihen_angebot_ziffer'),
                  style: AppText.zahl,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Die Rückgabe-Leiste: ein Pfeil zu Kosmo und sechs Fächer – fünf für die
  /// geliehenen Stücke (goldener Rand), eines für die rote Münze (roter
  /// Rand); zurückgelegte Stücke liegen sichtbar im Fach. Nach einem
  /// „Fertig“ ohne die rote Münze wackelt die ganze Leiste.
  Widget _rueckgabe() => Wackler(
    key: const Key('leihen_rueckgabe_wackler'),
    nr: _fehlversuch,
    child: _karte(
      karteKey: const Key('leihen_rueckgabe'),
      inhalt: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SymbolBild(
            Symbol.pfeilLinks,
            key: Key('leihen_pfeil'),
            groesse: 32,
          ),
          const SizedBox(height: AppSpacing.s4),
          Row(
            key: const Key('leihen_slots'),
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, cent) in _spiel.gelieheneStuecke.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.s8),
                _slot(
                  index: i,
                  cent: cent,
                  rote: false,
                  gefuellt: i < _spiel.gelieheneZurueck,
                ),
              ],
              const SizedBox(width: AppSpacing.s8),
              _slot(
                index: _spiel.anzahlGeliehene,
                cent: _spiel.werte.kostenCent,
                rote: true,
                gefuellt: _spiel.roteZurueck,
              ),
            ],
          ),
          if (_mitZiffer) ...[
            const SizedBox(height: AppSpacing.s4),
            Text(
              MuenzReihe.kurz(
                _spiel.gelieheneZurueck * _spiel.stueckCent +
                    (_spiel.roteZurueck ? _spiel.werte.kostenCent : 0),
              ),
              key: const Key('leihen_rueckgabe_ziffer'),
              style: AppText.zahl,
            ),
          ],
        ],
      ),
    ),
  );

  /// Ein Fach der Rückgabe (64 dp): leerer Ring in der Farbe der Münze, die
  /// hineingehört; gelegt liegt das Stück darin.
  Widget _slot({
    required int index,
    required int cent,
    required bool rote,
    required bool gefuellt,
  }) => SizedBox.square(
    key: Key('leihen_slot_$index'),
    dimension: AppTouch.ziehObjekt,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.karte,
        border: Border.all(
          color: rote ? AppColors.fehler : AppColors.gold,
          width: AppSpacing.s4,
        ),
      ),
      child: Center(
        child: gefuellt
            ? (rote
                  ? RoteMuenze(
                      key: Key('leihen_slot_muenze_$index'),
                      groesse: 52,
                      stueckCent: cent,
                    )
                  : GeldStueckWidget(
                      key: Key('leihen_slot_muenze_$index'),
                      cent: cent,
                      groesse: 52,
                    ))
            : null,
      ),
    ),
  );

  /// „Dein Geld“: links die geliehenen Stücke (im Spiel tippbar – ein Tipp
  /// legt das Stück in die Rückgabe), rechts der eigene Beutel mit der roten
  /// Münze (tippbar, sobald das Geld da ist). Vor dem Nehmen liegt hier nichts
  /// (gedämpft, nicht tippbar); ist alles zurück, zeigt das Häkchen es.
  Widget _deinGeld() {
    final phase = _spiel.phase;
    final imSpiel = phase == LeihPhase.zurueckgeben;
    final fertig = phase == LeihPhase.geschafft;
    final Widget geliehene;
    if (imSpiel && _spiel.gelieheneBeimKind > 0) {
      geliehene = Wrap(
        key: const Key('leihen_geliehene'),
        spacing: AppSpacing.s8,
        children: [
          for (var i = 0; i < _spiel.gelieheneBeimKind; i++) _muenzeKnopf(i),
        ],
      );
    } else if (fertig || (imSpiel && _spiel.gelieheneKomplett)) {
      geliehene = const SymbolBild(
        Symbol.haken,
        key: Key('leihen_geliehene_leer'),
        groesse: 48,
      );
    } else {
      geliehene = Opacity(
        key: const Key('leihen_geliehene_platzhalter'),
        opacity: SymbolBild.platzhalterOpazitaet,
        child: Wrap(
          spacing: AppSpacing.s8,
          children: [
            for (final cent in _spiel.gelieheneStuecke)
              GeldStueckWidget(cent: cent, groesse: 48),
          ],
        ),
      );
    }

    final Widget rote;
    if (_spiel.roteBeimKind) {
      rote = _roteMuenzeKnopf();
    } else {
      rote = RoteMuenze(
        key: const Key('leihen_rote_muenze'),
        groesse: 52,
        stueckCent: _spiel.stueckCent,
        gedaempft: !_spiel.roteZurueck,
      );
    }

    return _karte(
      karteKey: const Key('leihen_dein_geld'),
      inhalt: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: AppTouch.ziehObjekt + AppSpacing.s16,
            child: Center(
              child: KeyedSubtree(key: const Key('leihen_geliehene_bereich'), child: geliehene),
            ),
          ),
          const SizedBox(width: AppSpacing.s24),
          Column(
            key: const Key('leihen_beutel_bereich'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                LeihenScreen.geldsackBild,
                key: const Key('leihen_eigener_beutel'),
                width: 88,
                height: 88,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
              const SizedBox(height: AppSpacing.s4),
              rote,
              if (_mitZiffer) ...[
                const SizedBox(height: AppSpacing.s4),
                Text(
                  MuenzReihe.kurz(_spiel.werte.kostenCent),
                  key: const Key('leihen_rote_ziffer'),
                  style: AppText.zahl,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Ein geliehenes Stück beim Kind als Knopf (64 dp): Tippen legt es in die
  /// Rückgabe.
  Widget _muenzeKnopf(int index) => Semantics(
    button: true,
    label: 'Stück zurückgeben',
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        key: Key('leihen_geliehene_muenze_$index'),
        customBorder: const CircleBorder(),
        onTap: () => _muenzeZurueck(rote: false),
        child: SizedBox.square(
          dimension: AppTouch.ziehObjekt,
          child: Center(
            child: GeldStueckWidget(cent: _spiel.stueckCent, groesse: 52),
          ),
        ),
      ),
    ),
  );

  /// Die rote Münze aus dem eigenen Beutel als Knopf (64 dp).
  Widget _roteMuenzeKnopf() => Semantics(
    button: true,
    label: 'Rote Münze zurückgeben',
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        key: const Key('leihen_rote_muenze'),
        customBorder: const CircleBorder(),
        onTap: () => _muenzeZurueck(rote: true),
        child: SizedBox.square(
          dimension: AppTouch.ziehObjekt,
          child: Center(
            child: RoteMuenze(
              key: const Key('leihen_rote_stueck'),
              groesse: 52,
              stueckCent: _spiel.stueckCent,
            ),
          ),
        ),
      ),
    ),
  );

  /// Die Glas-Karte der Szene (wie [PreisSchild] ohne Preis-Reihe).
  Widget _karte({required Key karteKey, required Widget inhalt}) =>
      DecoratedBox(
        key: karteKey,
        decoration: BoxDecoration(
          color: AppColors.karte,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.glassRand),
          ),
          boxShadow: AppShadows.karte,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Center(child: inhalt),
        ),
      );

  /// Die Knöpfe der Phase: „Los!“ im Intro; „Geld nehmen“, solange Kosmo das
  /// Geld hält; in der Rückgabe „Fertig“ – gedämpft und nicht treffbar, solange
  /// noch geliehene Stücke beim Kind liegen, dann aktiv (ohne die rote Münze
  /// erklärt Kosmo den Fehler).
  ///
  /// Alle sind Kinder der `Row` `leihen_knoepfe`: Ein voll breiter
  /// [PrimaryCtaButton] ist ein `SizedBox(width: double.infinity)` und braucht
  /// deshalb eine Breitengrenze – in der Reihe heißt das [Expanded]. Alle
  /// Knöpfe sind [AppTouch.ziehObjekt] hoch.
  List<Widget> _knopfe(LeihPhase phase) => switch (phase) {
    LeihPhase.intro => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('leihen_los'),
          label: 'Los!',
          symbol: Symbol.pfeilRechtsAktion,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _los,
        ),
      ),
    ],
    LeihPhase.leihen => [
      Expanded(
        child: EntscheidKnopf(
          key: const Key('leihen_nehmen'),
          label: 'Geld nehmen',
          bild: _hand(48),
          onTap: _nehmen,
        ),
      ),
    ],
    LeihPhase.zurueckgeben => [
      Expanded(
        child: _spiel.gelieheneKomplett && !_spiel.roteZurueck
            ? EntscheidKnopf(
                key: const Key('leihen_fertig'),
                label: 'Fertig',
                bild: const SymbolBild(Symbol.haken, groesse: 40),
                onTap: _fertig,
              )
            : ExcludeSemantics(
                child: IgnorePointer(
                  child: Opacity(
                    key: const Key('leihen_fertig_wartet'),
                    opacity: SymbolBild.platzhalterOpazitaet,
                    child: EntscheidKnopf(
                      key: const Key('leihen_fertig_gedaempft'),
                      label: 'Fertig',
                      bild: const SymbolBild(Symbol.haken, groesse: 40),
                      onTap: _nichts,
                    ),
                  ),
                ),
              ),
      ),
    ],
    LeihPhase.geschafft => const [],
  };

  Widget _entscheidung(LeihPhase phase) {
    final knopfe = _knopfe(phase);
    if (knopfe.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const Key('leihen_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: knopfe),
    );
  }
}

/// Ein Tipp ohne Wirkung (für den gedämpften Knopf).
void _nichts() {}

/// Die rote Münze („Leihen kostet etwas“, AP14): so groß wie das Stück, das
/// sie kostet ([stueckCent]: 1 € etwas kleiner als die Kante, 2 € die volle
/// Kante – wie [GeldStueckWidget]), in Rot ohne Wertzahl. [gedaempft] zeigt
/// sie als Platzhalter (35 % Deckkraft), z. B. im Fortschritts-Chip, solange
/// sie noch nicht zurück ist.
class RoteMuenze extends StatelessWidget {
  const RoteMuenze({
    super.key,
    required this.groesse,
    this.stueckCent = 100,
    this.gedaempft = false,
  });

  /// Kantenlänge in dp.
  final double groesse;

  /// Wert des Stücks, für das die Münze steht (1 € oder 2 €) – bestimmt ihre
  /// Größe wie bei einem echten Geldstück.
  final int stueckCent;

  /// Platzhalter-Darstellung mit 35 % Deckkraft.
  final bool gedaempft;

  /// Anteil der Münze an der Kantenlänge: ein 2-€-Stück füllt die Kante, ein
  /// 1-€-Stück ist wie bei [GeldStueckWidget] etwas kleiner.
  static double anteil(int stueckCent) => stueckCent == 200 ? 1.0 : 0.911;

  @override
  Widget build(BuildContext context) {
    final bild = Image.asset(
      LeihenScreen.roteMuenzeBild,
      width: groesse * anteil(stueckCent),
      height: groesse * anteil(stueckCent),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    return SizedBox.square(
      dimension: groesse,
      child: Center(
        child: gedaempft
            ? Opacity(opacity: SymbolBild.platzhalterOpazitaet, child: bild)
            : bild,
      ),
    );
  }
}
