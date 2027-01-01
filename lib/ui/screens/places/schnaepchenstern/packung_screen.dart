import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../../core/services/service_scope.dart';
import '../../../../core/services/sound.dart';
import '../../../../core/spiele/packung_logik.dart';
import '../../../../core/spiele/tabelle_stufe.dart';
import '../../../../core/spiele/welt4_schwierigkeit.dart';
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
import '../../../widgets/symbol_bild.dart';
import '../../../widgets/wackler.dart';

/// Ort „Große oder kleine Packung“ auf dem Schnäppchen-Stern (Issue „Sechs
/// neue Welten mit 18 Minispielen“, AP8): Die Kachel öffnet direkt das Spiel
/// ([PackungScreen]) – ein Ort, ein Minispiel, kein Zwischenschritt. Die
/// Liste der drei Schnäppchen-Stern-Orte liegt in `schnaepchenstern_orte.dart`
/// (mit dem noch nicht gebauten Angebots-Detektiv bis AP9).
class PackungOrt extends Place {
  const PackungOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`packung`), im Spielstand
  /// (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_packung`).
  static const String idWert = 'packung';

  /// Bild-Datei der großen Packung (tools/gen_welt4_bilder.dart) –
  /// derselbe Pfad wie [Packung.asset] der großen Packung.
  static const String packungGrossBild = 'assets/images/packung_gross.png';

  /// Bild-Datei der kleinen Packung (tools/gen_welt4_bilder.dart).
  static const String packungKleinBild = 'assets/images/packung_klein.png';

  /// Schlüssel der Münz-Reihe eines Gesamtpreises (für Tests und Layout-
  /// Prüfungen) – in jeder Packung genau einmal.
  static const Key muenzReihe = Key('packung_preis_muenzen');

  /// Schlüssel der Münz-Reihe eines Stückpreises („ein Stück kostet“).
  static const Key stueckpreisReihe = Key('packung_stueckpreis_muenzen');

  @override
  String get id => idWert;

  @override
  String get name => 'Große oder kleine Packung';

  @override
  String get unterzeile => 'Wo bekommst du mehr?';

  /// Die große und die kleine Packung – ohne Lesen erkennbar, um was es
  /// geht („Welche Packung ist besser?“).
  @override
  Widget get pictogram => const Row(
    key: Key('packung_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(PackungOrt.packungGrossBild, key: Key('packung_gross'), groesse: 96),
      SizedBox(width: AppSpacing.s4),
      _Bild(PackungOrt.packungKleinBild, key: Key('packung_klein'), groesse: 64),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const PackungScreen();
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

/// Minispiel „Große oder kleine Packung“ (AP8, Akzeptanzkriterium 1): Kosmo
/// erklärt den Vergleich („Große oder kleine Packung? Schau, was ein Stück
/// kostet …“). Zwei Packungen derselben Ware stehen nebeneinander – links die
/// große, rechts die kleine –, jede mit ihrem Inhalt als Stück-Symbole (das
/// Bild der Ware, so oft wie Stücke in der Packung sind), ihrem Gesamtpreis
/// als Münz-Reihe und darunter dem Preis **je Stück** als Münz-Reihe hinter
/// einem einzelnen Stück („ein Stück kostet“ – nur Bilder, kein
/// Rechenausdruck; 50 ct erscheint als halbe Münze (Halbkreis), damit der
/// feinste Fall 50 ct gegen 1 € ohne Lesen „weniger Münze“ ist; ab Altersstufe
/// 3 zusätzlich als Ziffer). Das Kind tippt die Packung an, in der ein Stück weniger
/// kostet: Richtig → die Kasse klingelt, ein Stern erscheint auf der Packung,
/// Kosmo lobt, „Weiter!“ bringt den nächsten Vergleich (letzter: „Fertig!“).
/// Falsch → die Packung wackelt, beide Stückpreis-Reihen werden hervorgehoben
/// (goldener Rand), Kosmo verweist auf den Preis je Stück – ein Fehlversuch
/// ohne Vorwurf, und das Kind versucht es noch einmal. Nach dem letzten
/// Vergleich feiert die Belohnung den Ort (Sterne über die Fehlversuche,
/// Fortschritt und Raketenteil über den bestehenden Mechanismus). „Nochmal“
/// legt neue Vergleiche auf.
///
/// Alles ohne Lesen und ohne Rechnen: Packungen als Bilder, Inhalt als
/// Stück-Symbole, Preise als Münz-Reihen, Fortschritt als Stern-Reihe über
/// den Waren der Vergleiche, das „Weiter“ als Piktogramm-Knopf; Kosmo erklärt
/// jeden Schritt per Sprachausgabe ([KosmoTexte.packung…]). Zahl der
/// Vergleiche, Stückzahlen, Gesamtpreise und Stückpreise richten sich nach
/// der Altersstufe ([PackungWerte]: 3 / 4 / 5 Vergleiche, Gesamtpreis bis
/// 5 / 10 / 20 €, Stückpreis 0,50–2 / 2 / 3 €, Unterschied ab 50 ct).
///
/// Aufbau im [MinigameRahmen] (wie Zwei Läden): Kopfzeile mit Zurück-Kreis
/// (zur Spielwelt) und dem Fortschritt als Stern-Reihe; Spielfeld in fester
/// Größe (688 × 576 dp, auf kleineren Flächen maßstäblich verkleinert) mit
/// der Waren-Reihe (ein Fach je Vergleich: gelöst mit Stern, der laufende
/// hell), den beiden Packungen und der Knopf-Zeile („Los!“ / „Weiter!“,
/// 64 dp hoch); Kosmo in der reservierten Fläche mit der Bild-Demo (Stück →
/// teurer Stückpreis → billiger Stückpreis → Stern).
///
/// Schlüssel (für Tests): `ort_screen_packung`, `packung_los`,
/// `packung_weiter`, `packung_knoepfe`, `packung_fortschritt_$i`,
/// `packung_warenreihe`, `packung_ware_$i` (Fach), `packung_ware_bild_$i`,
/// `packung_ware_stern_$i`, `packung_packungen` (Zeile),
/// `packung_karte_<name>` (Karte), `packung_wahl_<name>` (Tippfläche; im
/// Spiel ein InkWell, sonst eine KeyedSubtree), `packung_bild_<name>`
/// (Packungs-Bild), `packung_inhalt_<name>` (Stück-Symbole),
/// `packung_stueck_<name>_$j` (das j-te Stück), `packung_preis_<name>`
/// (Gesamtpreis-Karte mit [PackungOrt.muenzReihe]),
/// `packung_stueckpreis_<name>` (Stückpreis-Karte mit
/// [PackungOrt.stueckpreisReihe]), `packung_stueckpreis_bild_<name>` (das
/// einzelne Stück davor), `packung_stern_<name>` (Stern nach der richtigen
/// Wahl), `packung_demo`, `packung_abzeichen` – `<name>` ist `gross` oder
/// `klein`.
class PackungScreen extends StatefulWidget {
  const PackungScreen({super.key, this.random});

  /// Belohnung pro erfolgreichem Durchlauf (Balancing wie Zwei Läden und die
  /// Spiele des Brauchwas): +30 XP und +0,20 € Taschengeld.
  static const int belohnungXp = 30;
  static const int belohnungCent = 20;

  /// Entwurfsgröße des Spielfelds (dp) – passt auf dem Fire HD 10
  /// (1280 × 800 dp) und dem Lenovo Tab M10 Plus 1:1.
  static const double feldBreite = 688;
  static const double feldHoehe = 576;

  /// Höhe der Waren-Reihe (dp).
  static const double warenReiheHoehe = 88;

  /// Höhe der Packungs-Zeile (dp) – die Tippfläche einer Packung.
  static const double packungsZeileHoehe = 400;

  /// Größe des Packungs-Bilds (dp): die große Packung größer als die kleine.
  static const double bildGross = 88;
  static const double bildKlein = 72;

  /// Größe der Stück-Symbole im Inhalt (dp); höchstens fünf je Zeile.
  static const double stueckGroesse = 40;
  static const int stueckeProZeile = 5;

  /// Größe der Münzen der Preise (dp); Gesamtpreise in den Stufen 1–2 mit
  /// höchstens fünf Stücken je Zeile.
  static const double muenzGroesse = 32;
  static const int muenzenProZeile = 5;

  /// Größe des einzelnen Stücks vor dem Stückpreis (dp).
  static const double stueckpreisBild = 36;

  /// Größe des Waren-Bilds in der Waren-Reihe (dp).
  static const double wareKlein = 56;

  /// Größe des Sterns auf der gewählten Packung (dp).
  static const double sternGroesse = 72;

  /// Zufall für Waren, Stückzahlen, Stückpreise und die günstige Seite;
  /// `null` → der Zufall der App. Tests geben einen Seed.
  final Random? random;

  @override
  State<PackungScreen> createState() => _PackungScreenState();
}

class _PackungScreenState extends State<PackungScreen> {
  /// Der Zustand der Sitzung – Werte der Altersstufe des Kindes, beim Start
  /// aus dem Profil gelesen; ein laufendes Spiel behält sie bis zum Ende.
  late final PackungZustand _spiel;

  bool _gestartet = false;

  /// Zeigt die Preise zusätzlich als Ziffer (ab Altersstufe 3) und stückelt
  /// die Stufen 1–2 in 1-€-Stücke (Tabelle 1: gezählt, nicht gerechnet).
  late bool _mitZiffer;
  late bool _einEuroStuecke;

  /// Kosmos aktueller Satz und die Nummer des letzten Ereignisses (jeder
  /// Tipp lässt Kosmo neu sprechen, auch denselben Satz).
  String _kosmoText = KosmoTexte.packungAnleitung;
  int _kosmoEreignis = 0;

  /// Nummer des letzten Fehlversuchs und die Packung, deren Karte wackelt
  /// ([Wackler]); ein richtiger Tipp bringt beides zurück.
  int _wackelNr = 0;
  Packung? _wackelPackung;

  /// Nummer des letzten Moments, in dem ein Stern erschien – der Stern auf
  /// der Packung springt auf (endliche Pop-Animation, je Vergleich neu).
  int _sternNr = 0;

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
    _spiel = PackungZustand(
      werte: PackungRegeln.fuer(profil.stufe),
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

  /// Alle Vergleiche geschafft: Belohnung und Ort in den Spielstand –
  /// Sterne, Fortschrittsring, Freischaltung und Raketenteil folgen aus dem
  /// bestehenden Mechanismus (ein Speichervorgang).
  void _belohnen() {
    if (_belohnt) return;
    _belohnt = true;
    final stand = ZustandScope.maybeOf(context);
    unawaited(
      stand?.gibBelohnung(
        xpGewinn: PackungScreen.belohnungXp,
        centGewinn: PackungScreen.belohnungCent,
        sterneGewinn: _spiel.sterne,
        welt: WeltId.schnaepchenStern,
        ort: PackungOrt.idWert,
      ),
    );
  }

  void _los() {
    _sound?.play(SoundEffekt.klick);
    _spiel.start();
  }

  /// Das Kind tippt eine Packung an: Die mit dem günstigeren Stückpreis →
  /// Kasse klingelt, ein Stern springt auf, Kosmo lobt; die andere → die
  /// Karte wackelt, beide Stückpreise werden hervorgehoben, Kosmo verweist
  /// auf den Preis je Stück.
  void _tippen(Packung packung) {
    switch (_spiel.waehlen(packung)) {
      case PackungErgebnis.geschlossen:
        return;
      case PackungErgebnis.richtig:
        _sound?.play(SoundEffekt.muenze);
        setState(() {
          _wackelNr = 0;
          _wackelPackung = null;
          _sternNr++;
        });
        _sag(KosmoTexte.packungRichtig);
      case PackungErgebnis.falsch:
        _sound?.play(SoundEffekt.hinweis);
        setState(() {
          _wackelNr++;
          _wackelPackung = packung;
        });
        _sag(KosmoTexte.packungFalsch);
    }
  }

  /// „Weiter“ nach einem richtigen Vergleich: der nächste Vergleich (Kosmo
  /// schweigt, die Bilder wechseln) oder nach dem letzten die Feier.
  void _weiter() {
    switch (_spiel.weiter()) {
      case PackungWeiterErgebnis.geschlossen:
        return;
      case PackungWeiterErgebnis.naechster:
        _sound?.play(SoundEffekt.klick);
      case PackungWeiterErgebnis.geschafft:
        _sound?.play(SoundEffekt.erfolg);
        _belohnen();
        _sag(KosmoTexte.packungFertig);
    }
  }

  /// „Nochmal“ – aus der Belohnung: neue Vergleiche, gleich im Spiel; die
  /// Sitzungs-Merker der Oberfläche stehen wieder am Anfang, Kosmo sagt die
  /// Regel.
  void _nochmal() {
    _sound?.play(SoundEffekt.klick);
    if (_spiel.phase != PackungPhase.geschafft) return;
    setState(() {
      _belohnt = false;
      _wackelNr = 0;
      _wackelPackung = null;
      _sternNr = 0;
    });
    _spiel.nochmal();
    _sag(KosmoTexte.packungAnleitung);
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
        screenKey: const Key('ort_screen_packung'),
        titel: 'Große oder kleine Packung',
        phase: _fortschritt(),
        zurueckLabel: 'Zurück zur Spielwelt',
        zurueck: () => _zurueck(context),
        spielfeld: _spielfeld(),
        kosmoText: _kosmoText,
        kosmoEreignisNr: _kosmoEreignis,
        demo: _demo(),
        overlay: _spiel.phase == PackungPhase.geschafft
            ? BelohnungsOverlay(
                sterne: _spiel.sterne,
                xpGewinn: PackungScreen.belohnungXp,
                centGewinn: PackungScreen.belohnungCent,
                titel: 'Günstig gekauft!',
                // Den Erfolgssatz spricht Kosmos Leiste ([_weiter]) – Blase
                // und Stimme sagen denselben Satz, die Belohnung darüber
                // schweigt.
                spruch: null,
                beimNochmal: _nochmal,
                abzeichen: const _Bild(
                  PackungOrt.packungGrossBild,
                  key: Key('packung_abzeichen'),
                  groesse: 64,
                ),
              )
            : null,
      ),
    );
  }

  /// Fortschritts-Chip: je Vergleich ein Stern – gelöste voll, offene leer
  /// (ohne Lesen zählbar).
  Widget _fortschritt() => Row(
    key: const Key('packung_fortschritt'),
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _spiel.vergleiche.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s4),
        SymbolBild(
          _spiel.istGeloest(i) ? Symbol.stern : Symbol.sternLeer,
          key: Key('packung_fortschritt_$i'),
          groesse: 28,
        ),
      ],
    ],
  );

  /// Bild-Demo ohne Worte neben Kosmo: ein Stück → sein Preis (mehr Münzen:
  /// ein 1-€-Stück und die halbe Münze) → der billigere Preis (ein 1-€-Stück)
  /// → Stern. Der feinste Fall des Spiels (50 ct gegen 1 €) steht so schon in
  /// der Demo als „mehr“ und „weniger“ Münze ([MuenzReihe.halbeMuenze]).
  Widget _demo() => const Row(
    key: Key('packung_demo'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild('assets/images/keks.png', groesse: 40),
      SymbolBild(Symbol.pfeilRechts, groesse: 24),
      SizedBox(width: AppSpacing.s4),
      MuenzReihe(cent: 150, groesse: 22, einEuroStuecke: true, halbeMuenze: true),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.pfeilRechts, groesse: 24),
      SizedBox(width: AppSpacing.s4),
      MuenzReihe(cent: 100, groesse: 22, einEuroStuecke: true, halbeMuenze: true),
      SizedBox(width: AppSpacing.s4),
      SymbolBild(Symbol.stern, groesse: 36),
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
        width: PackungScreen.feldBreite,
        height: PackungScreen.feldHoehe,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_warenReihe(), _packungsZeile(), _knoepfe()],
        ),
      ),
    ),
  );

  /// Die Waren-Reihe: je Vergleich ein Fach mit dem Waren-Bild – gelöste mit
  /// einem Stern, der laufende mit hellem Rand, kommende gedämpft.
  Widget _warenReihe() => SizedBox(
    width: PackungScreen.feldBreite,
    height: PackungScreen.warenReiheHoehe,
    child: Row(
      key: const Key('packung_warenreihe'),
      children: [
        for (var i = 0; i < _spiel.vergleiche.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s12),
          Expanded(child: _warenFach(i)),
        ],
      ],
    ),
  );

  Widget _warenFach(int i) {
    final vergleich = _spiel.vergleiche[i];
    final geloest = _spiel.istGeloest(i);
    final laufend =
        i == _spiel.index && _spiel.phase == PackungPhase.spielen;
    return _karte(
      key: Key('packung_ware_$i'),
      hoehe: PackungScreen.warenReiheHoehe,
      hell: laufend,
      kind: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Opacity(
            opacity: i < _spiel.index || laufend
                ? 1
                : SymbolBild.platzhalterOpazitaet,
            child: _Bild(
              vergleich.ware.asset,
              key: Key('packung_ware_bild_$i'),
              groesse: PackungScreen.wareKlein,
            ),
          ),
          if (geloest) ...[
            const SizedBox(width: AppSpacing.s8),
            SymbolBild(
              Symbol.stern,
              key: Key('packung_ware_stern_$i'),
              groesse: 40,
            ),
          ],
        ],
      ),
    );
  }

  /// Die beiden Packungen nebeneinander – im Spiel die Tippflächen.
  Widget _packungsZeile() => SizedBox(
    width: PackungScreen.feldBreite,
    height: PackungScreen.packungsZeileHoehe,
    child: Row(
      key: const Key('packung_packungen'),
      children: [
        for (final (i, packung) in Packung.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s16),
          Expanded(child: _packungsKarte(packung)),
        ],
      ],
    ),
  );

  /// Eine Packung mit ihrem Inhalt, ihrem Gesamtpreis und dem Preis je
  /// Stück: im Intro schon da, aber noch nicht wählbar; im Spiel die
  /// Tippfläche; nach der richtigen Wahl mit Stern und hell (die andere
  /// gedämpft); nach einer falschen Wahl wackelnd, beide Stückpreise
  /// hervorgehoben (goldener Rand an den Stückpreis-Karten).
  Widget _packungsKarte(Packung packung) {
    final vergleich = _spiel.vergleich;
    final geloest = _spiel.geloest;
    final gewaehlt = _spiel.letzteWahl;
    final gross = packung == Packung.gross;
    final kind = _karte(
      key: Key('packung_karte_${packung.name}'),
      hoehe: PackungScreen.packungsZeileHoehe,
      hell: geloest && gewaehlt == packung,
      kind: Opacity(
        opacity: geloest && gewaehlt != packung ? 0.55 : 1,
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Bild(
                  packung.asset,
                  key: Key('packung_bild_${packung.name}'),
                  groesse: gross
                      ? PackungScreen.bildGross
                      : PackungScreen.bildKlein,
                ),
                const SizedBox(height: AppSpacing.s8),
                _inhalt(packung),
                const SizedBox(height: AppSpacing.s8),
                _preis(packung),
                const SizedBox(height: AppSpacing.s8),
                _stueckpreis(packung),
              ],
            ),
            if (geloest && gewaehlt == packung)
              Positioned(
                top: AppSpacing.s8,
                right: AppSpacing.s12,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<int>(_sternNr),
                  tween: Tween(begin: 0.3, end: 1.0),
                  duration: AppMotion.entry,
                  curve: AppMotion.kurve,
                  builder: (context, t, kind) =>
                      Transform.scale(scale: t, child: kind),
                  child: SymbolBild(
                    Symbol.stern,
                    key: Key('packung_stern_${packung.name}'),
                    groesse: PackungScreen.sternGroesse,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (_spiel.phase != PackungPhase.spielen || geloest) {
      // Intro oder gelöst: Die Packung steht da, lässt sich aber nicht wählen.
      return KeyedSubtree(
        key: Key('packung_wahl_${packung.name}'),
        child: kind,
      );
    }
    return Wackler(
      nr: _wackelPackung == packung ? _wackelNr : 0,
      child: Semantics(
        button: true,
        label:
            '${gross ? 'Große' : 'Kleine'} Packung mit '
            '${vergleich.stuecke(packung)} ${vergleich.ware.name} für '
            '${MuenzReihe.kurz(vergleich.preis(packung))}, ein Stück kostet '
            '${MuenzReihe.kurz(vergleich.stueckpreis(packung))}',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('packung_wahl_${packung.name}'),
            onTap: () => _tippen(packung),
            child: kind,
          ),
        ),
      ),
    );
  }

  /// Der Inhalt der Packung als Stück-Symbole: das Bild der Ware, so oft wie
  /// Stücke in der Packung sind (höchstens fünf je Zeile).
  Widget _inhalt(Packung packung) => SizedBox(
    key: Key('packung_inhalt_${packung.name}'),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.s4,
      runSpacing: AppSpacing.s4,
      children: [
        for (var j = 0; j < _spiel.vergleich.stuecke(packung); j++)
          _Bild(
            _spiel.vergleich.ware.asset,
            key: Key('packung_stueck_${packung.name}_$j'),
            groesse: PackungScreen.stueckGroesse,
          ),
      ],
    ),
  );

  /// Nach einem Fehlversuch tragen beide Stückpreis-Karten einen goldenen
  /// Rand – das Kind vergleicht die Stückpreise noch einmal (Entwurf:
  /// „Auflösung zeigt beide Preise je Tüte als Münzreihe“) –, bis die Wahl
  /// richtig ist.
  bool get _stueckpreiseHervorgehoben =>
      !_spiel.geloest &&
      _spiel.fehlerImVergleich > 0 &&
      _spiel.phase == PackungPhase.spielen;

  /// Der Gesamtpreis der Packung als Münz-Reihe (Stufen 1–2 in 1-€-Stücken,
  /// je Zeile höchstens fünf; ab Stufe 3 die Standard-Stückelung mit Ziffer);
  /// 50 ct als halbe Münze ([MuenzReihe.halbeMuenze], Review zu PR #45).
  Widget _preis(Packung packung) => _karte(
    key: Key('packung_preis_${packung.name}'),
    dicht: true,
    kind: MuenzReihe(
      key: PackungOrt.muenzReihe,
      cent: _spiel.vergleich.preis(packung),
      groesse: PackungScreen.muenzGroesse,
      mitZiffer: _mitZiffer,
      einEuroStuecke: _einEuroStuecke,
      maxProZeile: _einEuroStuecke ? PackungScreen.muenzenProZeile : null,
      halbeMuenze: true,
      zifferStil: AppText.zahl,
    ),
  );

  /// Der Preis je Stück als Münz-Reihe hinter einem einzelnen Stück – die
  /// Zeile „ein Stück kostet“ nur als Bild (kein Rechenausdruck). 50 ct zeigt
  /// die Reihe als halbe Münze ([MuenzReihe.halbeMuenze]): Im feinsten Fall
  /// der Stufe (50 ct gegen 1 €) sehen nicht lesende Kinder so direkt „weniger
  /// Münze“ gegen „ganze Münze“ – mit der ganzen goldenen 50-ct-Münze (größer
  /// als die 1-€-Münze) war der billigere Stückpreis nur über die Münzfarbe
  /// erkennbar und Kosmos „Hier sind es mehr Münzen. Such die mit weniger!“
  /// passte nicht zum Bild (Review zu PR #45).
  Widget _stueckpreis(Packung packung) => _karte(
    key: Key('packung_stueckpreis_${packung.name}'),
    dicht: true,
    rand: _stueckpreiseHervorgehoben ? AppColors.gold : null,
    kind: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Bild(
          _spiel.vergleich.ware.asset,
          key: Key('packung_stueckpreis_bild_${packung.name}'),
          groesse: PackungScreen.stueckpreisBild,
        ),
        const SizedBox(width: AppSpacing.s8),
        SymbolBild(Symbol.pfeilRechts, groesse: 28),
        const SizedBox(width: AppSpacing.s8),
        MuenzReihe(
          key: PackungOrt.stueckpreisReihe,
          cent: _spiel.vergleich.stueckpreis(packung),
          groesse: PackungScreen.muenzGroesse,
          mitZiffer: _mitZiffer,
          einEuroStuecke: _einEuroStuecke,
          halbeMuenze: true,
          zifferStil: AppText.zahl,
        ),
      ],
    ),
  );

  /// Die Knopf-Zeile: „Los!“ im Intro; im Spiel „Weiter!“ („Fertig!“ beim
  /// letzten Vergleich), sobald der Vergleich gelöst ist – sonst leer, die
  /// Zeile hält ihre Höhe, damit nichts springt. In der Feier deckt die
  /// Belohnung das Feld.
  Widget _knoepfe() {
    final Widget? knopf = switch (_spiel.phase) {
      PackungPhase.intro => PrimaryCtaButton(
        key: const Key('packung_los'),
        label: 'Los!',
        symbol: Symbol.pfeilRechtsAktion,
        vollerBreite: true,
        hoehe: AppTouch.ziehObjekt,
        onTap: _los,
      ),
      PackungPhase.spielen => _spiel.geloest
          ? PrimaryCtaButton(
              key: const Key('packung_weiter'),
              label: _spiel.letzter ? 'Fertig!' : 'Weiter!',
              symbol: _spiel.letzter ? Symbol.haken : Symbol.pfeilRechtsAktion,
              vollerBreite: true,
              hoehe: AppTouch.ziehObjekt,
              onTap: _weiter,
            )
          : null,
      PackungPhase.geschafft => null,
    };
    return SizedBox(
      key: const Key('packung_knoepfe'),
      height: AppTouch.ziehObjekt,
      child: Row(children: [if (knopf != null) Expanded(child: knopf)]),
    );
  }

  /// Die Fläche einer Karte: Glas-Karte in [hoehe] mit [kind] mittig; [hell]
  /// → heller Rand (der laufende Vergleich, die gewählte günstige Packung),
  /// [rand] → eigene Randfarbe (Hervorheben der Stückpreise nach einem
  /// Fehlversuch); [dicht] → kleiner Innenabstand (Preis-Karte).
  Widget _karte({
    Key? key,
    required Widget kind,
    double? hoehe,
    bool hell = false,
    Color? rand,
    bool dicht = false,
  }) => SizedBox(
    key: key,
    height: hoehe,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
        border: Border.fromBorderSide(
          BorderSide(
            color: rand ?? (hell ? AppColors.primaerHell : AppColors.glassRand),
            width: hell || rand != null ? 3 : 1,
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
