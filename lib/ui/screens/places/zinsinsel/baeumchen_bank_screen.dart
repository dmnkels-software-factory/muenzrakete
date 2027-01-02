import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/baeumchen_bank_logik.dart';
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
import '../../../widgets/preis_schild.dart';
import '../../../widgets/primary_cta_button.dart';
import '../../../widgets/reward.dart';
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';
import 'zinsinsel_orte.dart';

/// Minispiel „Bäumchen-Bank“ (AP13, Akzeptanzkriterium 3): Das Kind legt
/// sein Geld Stück für Stück in die Erde (Münzen aus dem Beutel antippen),
/// lässt mit dem Sonnen-Knopf Spieltage vergehen – das Bäumchen wächst mit
/// jedem Tag – und erntet nach der Spardauer die Früchte als Zinsen. Erntet
/// es vorher, wackelt das Bäumchen und Kosmo erklärt, dass Geld Zeit braucht;
/// dann ist der Ort geschafft (Sterne, Fortschrittsring, Freischaltung über
/// den bestehenden Mechanismus). Alle Erklärungen spricht Kosmo
/// ([KosmoTexte.bank…]); Beträge stehen nur als Münz-Reihen da: In den
/// Stufen 1–2 ist jeder ganze Euro ein eigenes 1-€-Stück (zählbar), ab der
/// dritten Stufe die Standard-Stückelung zusätzlich als Ziffer.
///
/// Aufbau im [MinigameRahmen]: Kopfzeile mit Zurück-Kreis (zur Spielwelt)
/// und der Tages-Reihe als Fortschritts-Chip; Spielfeld mit Geldbeutel,
/// Bäumchen auf der Erde (darunter das angelegte Geld) und der Zins-Karte
/// über der Knopf-Zeile (Sonne = nächster Tag, Ernten); Kosmo in der
/// reservierten Fläche mit der Bild-Demo (Münze → Setzling → Sonne →
/// Bäumchen mit Früchten). Touch-Ziele: Knöpfe 64 dp hoch, Münzen im Beutel
/// 64 dp, Zurück-Kreis 56 dp.
class BaeumchenBankScreen extends StatefulWidget {
  const BaeumchenBankScreen({super.key});

  /// Belohnung pro erfolgreicher Sitzung (Balancing wie die kurzen
  /// Minispiele der ersten Welt): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Bild-Dateien der Wachstumsstufen (tools/gen_welt6_bilder.dart); das
  /// reife Bäumchen mit Früchten ist zugleich das Kachel-Bild.
  static String baeumchenBild(int stufe) =>
      'assets/images/baeumchen_${stufe.clamp(0, BankRegeln.letzteStufe)}.png';
  static const String baeumchenReifBild = 'assets/images/baeumchen_3.png';

  /// Bild-Datei der Frucht (Abzeichen, Ernte-Knopf) und des Geldbeutels.
  static const String fruchtBild = 'assets/images/frucht.png';
  static const String geldsackBild = 'assets/images/geldsack.png';
  static const String sonneBild = 'assets/images/sonne.png';

  @override
  State<BaeumchenBankScreen> createState() => _BaeumchenBankScreenState();
}

class _BaeumchenBankScreenState extends State<BaeumchenBankScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final BaeumchenBankZustand _spiel;

  /// Zahlen ab der dritten Stufe neben den Münz-Reihen (Spezifikation).
  late final bool _mitZiffer;

  /// Stückelung der Stufen 1–2 (Tabelle 1, „gezählt, nicht gerechnet“).
  late final bool _einEuroStuecke;

  bool _gestartet = false;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jede
  /// Handlung lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.bankAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs (zu frühes Ernten) für den Wackler.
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
    _einEuroStuecke = tabellenStufe(profil.stufe) < 3;
    _spiel = BaeumchenBankZustand(
      werte: BankRegeln.fuer(profil.stufe),
      einEuroStuecke: _einEuroStuecke,
    )..addListener(_beimSpiel);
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
      case BankPhase.intro:
        break;
      case BankPhase.anlegen:
        break;
      case BankPhase.sparen:
        // Vom letzten Münz-Tipp ausgerufen: Das Geld liegt komplett.
        if (_spiel.tag == 0) {
          _sag(KosmoTexte.bankGeldAngelegt(_spiel.angelegtCent));
        }
      case BankPhase.ernte:
        _sag(KosmoTexte.bankFruechteReif(_spiel.zinsenCent));
      case BankPhase.geschafft:
        _belohnen();
    }
  }

  void _sag(String text) {
    setState(() {
      _kosmoText = text;
      _kosmoEreignis++;
    });
  }

  /// Die Früchte sind geerntet: Belohnung und Ort in den Spielstand –
  /// Sterne, Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: BaeumchenBankScreen.belohnungXp,
        centGewinn: BaeumchenBankScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.zinsinsel,
        ort: BaeumchenBankOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Eine Münze aus dem Beutel in die Erde. Mit dem letzten Stück sagt
  /// Kosmo (über [_beimSpiel]), dass der erste Tag kommen kann; sonst zählt
  /// er mit, wie viel schon liegt.
  void _muenzeAnlegen() {
    if (_spiel.muenzeAnlegen() != BankErgebnis.ok) return;
    _sound?.play(SoundEffekt.muenze);
    if (_spiel.phase == BankPhase.anlegen) {
      _sag(
        KosmoTexte.bankMuenzeGelegt(_spiel.angelegtCent, _spiel.beutel.length),
      );
    }
  }

  /// Ein Spieltag vergeht: Das Bäumchen wächst (Bild wechselt), Kosmo sagt
  /// den Tag – oder, nach dem letzten Tag, dass die Früchte reif sind
  /// (über [_beimSpiel]).
  void _tagVergehen() {
    if (_spiel.tagVergehen() != BankErgebnis.ok) return;
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase == BankPhase.sparen) {
      _sag(
        KosmoTexte.bankTagVergegangen(
          _spiel.tag,
          _spiel.werte.spardauer - _spiel.tag,
        ),
      );
    }
  }

  /// Ernten: Mit reifen Früchten ist der Ort geschafft (Belohnung über
  /// [_beimSpiel]); vorher wackelt das Bäumchen und Kosmo erklärt, dass
  /// Geld Zeit braucht.
  void _ernten() {
    final ergebnis = _spiel.ernten();
    if (ergebnis == BankErgebnis.zuFrueh) {
      _sound?.play(SoundEffekt.hinweis);
      setState(() => _fehlversuch++);
      _sag(KosmoTexte.bankZuFrueh);
      return;
    }
    if (ergebnis == BankErgebnis.ok) _sound?.play(SoundEffekt.erfolg);
  }

  /// „Nochmal“ – aus der Belohnung: eine frische Sitzung mit vollem Beutel
  /// (die Logik setzt Tage, Fehler und Sterne zurück); die Belohnung
  /// verschwindet mit der Phase, und der neue Durchlauf läuft wie der
  /// erste – Erfolg und Belohnung gibt es wieder einmal.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    _belohnt = false;
    _fehlversuch = 0;
    _spiel.nochmal();
    _sag(KosmoTexte.bankNochmal);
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
        screenKey: const Key('ort_screen_baeumchenBank'),
        titel: 'Bäumchen-Bank',
        phase: _tageReihe(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == BankPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: BaeumchenBankScreen.belohnungXp,
                centGewinn: BaeumchenBankScreen.belohnungCent,
                titel: 'Früchte geerntet!',
                spruch: KosmoTexte.bankFertig(
                  _spiel.zinsenCent,
                  _spiel.gesamtCent,
                ),
                beimNochmal: _nochmal,
                abzeichen: Image.asset(
                  BaeumchenBankScreen.fruchtBild,
                  key: const Key('bank_frucht_abzeichen'),
                  width: 64,
                  height: 64,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: die Tage als Symbole – vergangene mit Stern, der
  /// nächste mit der Tipphand (solange der Tag-Schalter aktiv ist), kommende
  /// leer.
  Widget _tageReihe() => Row(
    key: const Key('bank_tage'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= _spiel.werte.spardauer; i++) ...[
        if (i > 1) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          i <= _spiel.tag
              ? Symbol.stern
              : (i == _spiel.tag + 1 && _spiel.tagMoeglich
                    ? Symbol.tippen
                    : Symbol.sternLeer),
          key: Key('bank_tag_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: Münze in die Erde → Setzling →
  /// Sonne (Tage vergehen) → Bäumchen mit Früchten.
  Widget _demo() => Row(
    key: const Key('bank_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      const GeldStueckWidget(cent: 100, groesse: 48),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s4),
      _baumBild(0, 56),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s4),
      _sonne(48),
      const SizedBox(width: AppSpacing.s4),
      const SymbolBild(Symbol.pfeilRechts, groesse: 32),
      const SizedBox(width: AppSpacing.s4),
      _baumBild(BankRegeln.letzteStufe, 56),
    ],
  );

  Widget _baumBild(int stufe, double groesse) => Image.asset(
    BaeumchenBankScreen.baeumchenBild(stufe),
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  Widget _sonne(double groesse) => Image.asset(
    BaeumchenBankScreen.sonneBild,
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );

  /// Das Spielfeld: die Szene (Beutel – Bäumchen mit Erde – Zins-Karte)
  /// über der Knopf-Zeile; die Höhen folgen dem Platz, den der Rahmen lässt
  /// ([Flexible] für die Szene), die Knopf-Zeile ist fest 64 dp hoch.
  Widget _spielfeld() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Flexible(child: _szene()),
        _entscheidung(_spiel.phase),
      ],
    );
  }

  /// Die Szene in drei Spalten: links der Geldbeutel mit den noch
  /// tippbaren Stücken, in der Mitte das Bäumchen auf der Erde (das
  /// angelegte Geld liegt als Münz-Reihe auf dem Hügel), rechts die
  /// Zins-Karte – bis zur Ernte ein Platzhalter (Fragezeichen), dann die
  /// Frucht mit den Zinsen als Münzen. Ohne Lesen: „Geld in die Erde →
  /// Baum wächst → Früchte = Geld dazu“.
  Widget _szene() => Row(
    key: const Key('bank_szene'),
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(flex: 5, child: _beutel()),
      const SizedBox(width: AppSpacing.s12),
      Expanded(flex: 6, child: _baeumchen()),
      const SizedBox(width: AppSpacing.s12),
      Expanded(flex: 5, child: _zinsKarte()),
    ],
  );

  /// Der Geldbeutel: der Sack mit den Stücken, die noch hinein passen –
  /// jedes ein Touch-Ziel (64 dp). Ist alles in der Erde, zeigt der Sack
  /// das Häkchen.
  Widget _beutel() {
    final stuecke = _spiel.beutel;
    final Widget inhalt;
    if (stuecke.isEmpty) {
      inhalt = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sack(gedaempft: true),
          const SizedBox(height: AppSpacing.s8),
          const SymbolBild(
            Symbol.haken,
            key: Key('bank_beutel_leer'),
            groesse: 48,
          ),
        ],
      );
    } else {
      inhalt = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sack(gedaempft: false),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            key: const Key('bank_beutel'),
            alignment: WrapAlignment.center,
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final (i, cent) in stuecke.indexed) _beutelMuenze(i, cent),
            ],
          ),
        ],
      );
    }
    return KeyedSubtree(key: const Key('bank_beutel_bereich'), child: inhalt);
  }

  Widget _sack({required bool gedaempft}) => Opacity(
    opacity: gedaempft ? SymbolBild.platzhalterOpazitaet : 1,
    child: Image.asset(
      BaeumchenBankScreen.geldsackBild,
      key: const Key('bank_geldsack'),
      width: 96,
      height: 96,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    ),
  );

  /// Ein Stück im Beutel als Knopf (64 dp, Tippen legt es in die Erde). Im
  /// Intro liegt das Geld nur zur Schau (kein Tipp): Das Spiel beginnt mit
  /// „Los!“.
  Widget _beutelMuenze(int index, int cent) => Semantics(
    button: true,
    label: 'Münze in die Erde legen',
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        key: Key('bank_beutel_muenze_$index'),
        customBorder: const CircleBorder(),
        onTap: _spiel.phase == BankPhase.anlegen ? _muenzeAnlegen : null,
        child: SizedBox.square(
          dimension: AppTouch.ziehObjekt,
          child: Center(child: GeldStueckWidget(cent: cent, groesse: 56)),
        ),
      ),
    ),
  );

  /// Das Bäumchen in seiner Wachstumsstufe auf der Erde; das angelegte Geld
  /// liegt als Münz-Reihe auf dem Hügel. Nach einem zu frühen Ernten wackelt
  /// das ganze Bäumchen.
  Widget _baeumchen() {
    final stufe = _spiel.wachstumsStufe;
    return Wackler(
      key: const Key('bank_baeumchen'),
      nr: _fehlversuch,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            key: const Key('bank_baeumchen_bild'),
            duration: AppMotion.normal,
            switchInCurve: AppMotion.kurve,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: Tween(begin: 0.8, end: 1.0).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: KeyedSubtree(
              key: ValueKey('baeumchen_$stufe'),
              child: _baumBild(stufe, 260),
            ),
          ),
          // Das angelegte Geld liegt auf dem Hügel-Erde des Bildes.
          Transform.translate(
            offset: const Offset(0, -44),
            child: MuenzReihe(
              key: const Key('bank_angelegt'),
              cent: _spiel.angelegtCent,
              groesse: 40,
              mitZiffer: _mitZiffer,
              zifferStil: AppText.zahl,
              einEuroStuecke: _einEuroStuecke,
              maxProZeile: 5,
            ),
          ),
        ],
      ),
    );
  }

  /// Die Zins-Karte: bis die Früchte reif sind ein Platzhalter (damit das
  /// Kind sieht, dass hier noch etwas kommt), dann die Frucht mit den
  /// Zinsen als Münz-Reihe.
  Widget _zinsKarte() => _spiel.fruechteReif
      ? PreisSchild(
          key: const Key('bank_zinsen'),
          kind: Image.asset(
            BaeumchenBankScreen.fruchtBild,
            key: const Key('bank_frucht'),
            height: 120,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          preis: _spiel.zinsenCent,
          mitZiffer: _mitZiffer,
          // Zahlen ab Stufe 3 in 40 sp (Entwurf Abschnitt 5) – so groß wie
          // die Ziffer des angelegten Gelds darunter (AppText.zahl).
          zifferStil: AppText.zahl,
          einEuroStuecke: _einEuroStuecke,
        )
      : const PreisSchild(
          key: Key('bank_zinsen_platzhalter'),
          kind: SymbolBild(Symbol.frage, groesse: 96, gedaempft: true),
        );

  /// Die Knöpfe der Phase: „Los!“ im Intro; im Anlegen der gedämpfte
  /// Sonnen-Knopf (erst das Geld, dann die Tage – nicht tippbar); im Sparen
  /// „Nächster Tag“ und „Ernten“ nebeneinander; in der Ernte „Ernten“ über
  /// die volle Breite.
  ///
  /// Alle sind Kinder der `Row` `bank_knoepfe`: Ein voll breiter
  /// [PrimaryCtaButton] ist ein `SizedBox(width: double.infinity)` und braucht
  /// deshalb eine Breitengrenze – in der Reihe heißt das [Expanded]. Alle
  /// Knöpfe sind [AppTouch.ziehObjekt] hoch. Der Pfeil von „Los!“ ist der
  /// Koralle-Pfeil für den weißen CTA-Knopf ([Symbol.pfeilRechtsAktion]).
  List<Widget> _knopfe(BankPhase phase) => switch (phase) {
    BankPhase.intro => [
      Expanded(
        child: PrimaryCtaButton(
          key: const Key('bank_los'),
          label: 'Los!',
          symbol: Symbol.pfeilRechtsAktion,
          vollerBreite: true,
          hoehe: AppTouch.ziehObjekt,
          onTap: _los,
        ),
      ),
    ],
    BankPhase.anlegen => [
      const Expanded(
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: Opacity(
              key: Key('bank_tag_wartet'),
              opacity: SymbolBild.platzhalterOpazitaet,
              child: EntscheidKnopf(
                key: Key('bank_tag_gedaempft'),
                label: 'Nächster Tag',
                bild: _Sonne(48),
                onTap: _nichts,
              ),
            ),
          ),
        ),
      ),
    ],
    BankPhase.sparen => [
      Expanded(
        child: EntscheidKnopf(
          key: const Key('bank_tag'),
          label: 'Nächster Tag',
          bild: const _Sonne(48),
          onTap: _tagVergehen,
        ),
      ),
      const SizedBox(width: AppSpacing.s16),
      Expanded(
        child: EntscheidKnopf(
          key: const Key('bank_ernten'),
          label: 'Ernten',
          bild: const _Frucht(48),
          onTap: _ernten,
        ),
      ),
    ],
    BankPhase.ernte => [
      Expanded(
        child: EntscheidKnopf(
          key: const Key('bank_ernten'),
          label: 'Ernten',
          bild: const _Frucht(48),
          onTap: _ernten,
        ),
      ),
    ],
    BankPhase.geschafft => const [],
  };

  Widget _entscheidung(BankPhase phase) {
    final knopfe = _knopfe(phase);
    if (knopfe.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const Key('bank_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: knopfe),
    );
  }
}

/// Ein Tipp ohne Wirkung (für den gedämpften Knopf).
void _nichts() {}

/// Die Sonne als Knopf-Bild (Tag-Schalter).
class _Sonne extends StatelessWidget {
  const _Sonne(this.groesse);

  final double groesse;

  @override
  Widget build(BuildContext context) => Image.asset(
    BaeumchenBankScreen.sonneBild,
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );
}

/// Die Frucht als Knopf-Bild (Ernten).
class _Frucht extends StatelessWidget {
  const _Frucht(this.groesse);

  final double groesse;

  @override
  Widget build(BuildContext context) => Image.asset(
    BaeumchenBankScreen.fruchtBild,
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );
}
