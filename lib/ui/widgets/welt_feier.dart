import 'package:material_ui/material_ui.dart';

import '../../core/rakete/raketenteil.dart';
import '../../core/services/service_scope.dart';
import '../../core/services/sound.dart';
import '../../core/welten/welt_id.dart';
import '../theme.dart';
import 'companion.dart';
import 'dialog_karte.dart';
import 'feier_layout.dart';
import 'fortschritts_ring.dart';
import 'konfetti_regen.dart';
import 'raketen_ansicht.dart';
import 'symbol_bild.dart';

/// Feier zum Abschluss einer Welt (Issue „Sechs neue Welten …“, AP6, R3;
/// Annahme A4; Entwurf Abschnitt 4 „Feier-Overlay“).
///
/// Die Übersicht zeigt sie als modales Overlay, sobald eine Welt vollständig
/// geschafft ist und ihre Feier noch aussteht (`GameState.weltFeierAusstehend`
/// – die Flag setzt der Spielstand mit dem letzten Ort, auch über einen
/// Neustart). Zu sehen: Sternregen (höchstens 56 Teilchen als Assets, über
/// dem Abdunkeln und der Karte, damit er sichtbar bleibt), die
/// vollständige Welt mit geschlossenem Ring, und das neue Raketenteil, das
/// einfliegt und sich an der Rakete ansetzt; Kosmo lobt per Sprachausgabe.
///
/// Die Feier **endet von selbst** nach [dauer] (3–5 s, A4) und ist überall
/// antippbar zum Überspringen – beides ruft [beimFertig] genau einmal; danach
/// ist die Übersicht wieder bedienbar. Bei der System-Einstellung
/// „Animationen aus“ dauert sie 1 s ohne Sternregen (Entwurf Abschnitt 5).
/// Alle Animationen sind endlich, damit `pumpAndSettle` in Tests endet.
class WeltFeier extends StatefulWidget {
  const WeltFeier({
    super.key,
    required this.welt,
    required this.beimFertig,
  });

  /// Die gefeierte Welt.
  final WeltId welt;

  /// Wird genau einmal aufgerufen, wenn die Feier vorbei ist (von selbst
  /// oder nach dem Antippen).
  final VoidCallback beimFertig;

  /// Dauer der Feier (Annahme A4: 3–5 s).
  static const Duration dauer = Duration(seconds: 4);

  /// Dauer bei „Animationen aus“ (Entwurf Abschnitt 5).
  static const Duration dauerOhneAnimation = Duration(seconds: 1);

  /// Dauer des Sternregens.
  static const Duration sternregenDauer = Duration(milliseconds: 2600);

  /// Größte Höhe der Rakete in der Feier (dp).
  static const double raketeHoehe = AppRakete.feierHoehe;

  /// Größe der vollständigen Welt in der Feier (dp).
  static const double planetGroesse = 72;

  /// Teil des Ablaufs, in dem das Teil einfliegt (von 0 bis 1).
  static const (double, double) flugIntervall = (0.2, 0.55);

  @override
  State<WeltFeier> createState() => _WeltFeierState();
}

class _WeltFeierState extends State<WeltFeier>
    with TickerProviderStateMixin {
  /// Der ganze Ablauf: 0 → 1 in [WeltFeier.dauer]; am Ende ist die Feier
  /// vorbei. Bei „Animationen aus“ kürzt [didChangeDependencies] auf
  /// [WeltFeier.dauerOhneAnimation].
  late final AnimationController _ablauf = AnimationController(
    vsync: this,
    duration: WeltFeier.dauer,
    // Die Kürzung bei „Animationen aus“ macht die Feier selbst (1 s) –
    // nicht die Framework-Skalierung auf 5 %, die auch das Lob überdecken
    // würde.
    animationBehavior: AnimationBehavior.preserve,
  );

  /// Sternregen, läuft einmal durch (nur mit Animationen).
  late final AnimationController _sterne = AnimationController(
    vsync: this,
    duration: WeltFeier.sternregenDauer,
  );

  /// Stern-Teilchen: fest bestimmt (seedierter Zufall), höchstens 56.
  late final List<KonfettiTeil> _teilchen = List.generate(
    56,
    KonfettiTeil.sterne,
  );

  /// System-Einstellung „Animationen aus“ (steht erst in
  /// [didChangeDependencies] fest).
  bool _ohneAnimation = false;

  bool _gefeiert = false;
  bool _erledigt = false;

  /// Das neue Raketenteil (Teil n für Welt n).
  Raketenteil get _teil => Raketenteil.values[widget.welt.index];

  @override
  void initState() {
    super.initState();
    _ablauf.addStatusListener((status) {
      if (status == AnimationStatus.completed) _fertig();
    });
    _ablauf.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gefeiert) return;
    _gefeiert = true;
    _ohneAnimation = MediaQuery.disableAnimationsOf(context);
    if (_ohneAnimation) {
      // Kurz und ohne Sternregen (Entwurf Abschnitt 5).
      _ablauf
        ..stop()
        ..duration = WeltFeier.dauerOhneAnimation
        ..forward();
    } else {
      _sterne.forward();
    }
    // Fanfare und Kosmos Lob (R3) – einmalig beim Erscheinen. Beide Sätze
    // in einem `speak`: Ein zweiter Aufruf bräche den ersten ab.
    final dienste = ServiceScope.maybeOf(context);
    dienste?.sound.play(SoundEffekt.levelUp);
    dienste?.sprache.speak(KosmoTexte.weltGefeiert(widget.welt, _teil));
  }

  @override
  void dispose() {
    _ablauf.dispose();
    _sterne.dispose();
    super.dispose();
  }

  /// Die Feier ist vorbei – von selbst oder nach dem Antippen: genau einmal.
  void _fertig() {
    if (_erledigt) return;
    _erledigt = true;
    widget.beimFertig();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      key: const Key('welt_feier'),
      // Überall antippbar zum Überspringen (A4).
      child: GestureDetector(
        onTap: _fertig,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: AppColors.scrim,
              child: SafeArea(
                child: Center(
                  // Skaliert die Gruppe als Ganzes herunter, wo sie nicht
                  // hinpasst (Phone-Quer); auf den Tablets steht sie in
                  // voller Größe.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Kosmo freut sich mit über der Karte.
                          RepaintBoundary(
                            child: SizedBox(
                              key: const Key('welt_feier_kosmo'),
                              width: FeierLayout.kosmoGroesse,
                              height: FeierLayout.kosmoGroesse,
                              child: Image.asset(
                                'assets/images/kosmo.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          _karte(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Zuletzt im Stack: Der Sternregen fällt sichtbar über dem
            // Abdunkeln und der Karte (Entwurf: sichtbarer Teil der Feier).
            // Er ignoriert Berührungen, ein Tipp überall überspringt weiter.
            if (!_ohneAnimation)
              KonfettiRegen(animation: _sterne, teile: _teilchen),
          ],
        ),
      ),
    );
  }

  Widget _karte() {
    final untertitel = KosmoTexte.raketenteilLob(_teil);
    return DialogKarte(
      key: const Key('welt_feier_karte'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              key: const Key('welt_feier_titel'),
              KosmoTexte.weltLob(widget.welt),
              textAlign: TextAlign.center,
              style: AppText.display.copyWith(color: AppColors.primaerHell),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              untertitel,
              key: const Key('welt_feier_teil_text'),
              textAlign: TextAlign.center,
              style: AppText.karte,
            ),
            const SizedBox(height: AppSpacing.s24),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _planetVoll(),
                const SizedBox(width: AppSpacing.s32),
                _raketeMitEinflug(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Die vollständige Welt: farbige Scheibe, geschlossener Ring in der
  /// Planetenfarbe, Stern – so wie die Planeten-Karte der Übersicht ein
  /// abgeschlossenes Ziel zeigt. Der Ring füllt sich nicht erst von 0 auf,
  /// sondern steht vom ersten Frame an geschlossen (Entwurf Abschnitt 4:
  /// „der vollständige Planet mit geschlossenem Ring“).
  Widget _planetVoll() {
    return Semantics(
      label: '${KosmoTexte.weltLob(widget.welt)} Alle Orte geschafft.',
      child: FortschrittsRing(
        key: const Key('welt_feier_planet'),
        geschafft: 3,
        gesamt: 3,
        farbe: AppColors.planetFarbe(widget.welt),
        groesse: WeltFeier.planetGroesse,
        ringBreite: 8,
        fuellenAnimieren: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.planetFarbe(widget.welt),
          ),
          child: const Center(
            child: SymbolBild(Symbol.stern, groesse: 28),
          ),
        ),
      ),
    );
  }

  /// Die Rakete mit dem einfliegenden Teil: Bis zur Landung zeigt sie die
  /// Silhouette des Teils, dann liegt es in Farbe an seinem Platz – und
  /// die fliegende Grafik (dieselbe Ebene) gleitet genau dorthin.
  Widget _raketeMitEinflug() {
    const hoehe = WeltFeier.raketeHoehe;
    final breite = RaketenAnsicht.breiteFuer(hoehe);
    final teile = {
      for (final teil in Raketenteil.values)
        if (teil.index < _teil.index) teil,
    };
    return AnimatedBuilder(
      animation: _ablauf,
      builder: (context, _) {
        final (anfang, ende) = WeltFeier.flugIntervall;
        final t = _ablauf.value;
        final roh = _ohneAnimation
            ? 1.0
            : ((t - anfang) / (ende - anfang)).clamp(0.0, 1.0);
        final e = AppMotion.kurve.transform(roh);
        final gelandet = e >= 1.0;
        return SizedBox(
          key: const Key('welt_feier_rakete'),
          width: breite,
          height: hoehe,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RaketenAnsicht(
                teile: {...teile, if (gelandet) _teil},
                hoehe: hoehe,
                schluesselPraefix: 'welt_feier_rakete',
              ),
              if (!gelandet)
                Opacity(
                  opacity: e,
                  child: Transform.translate(
                    offset: Offset(0, -AppRakete.feierHoehe * 0.6 * (1 - e)),
                    child: RaketenAnsicht.ebene(
                      context,
                      _teil.assetName,
                      breite: breite,
                      hoehe: hoehe,
                      schluessel: const Key('welt_feier_teil'),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
