import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/services/service_scope.dart';
import '../../core/services/sound.dart';
import '../theme.dart';
import 'companion.dart';
import 'dialog_karte.dart';
import 'feier_layout.dart';
import 'rocket.dart';
import 'spiel_geruest.dart' show istSpielGeruestKompaktAuf;
import 'symbol_bild.dart';

/// Feier eines Level-Aufstiegs (AP8, AK28): Die Rakete startet mit Fanfare.
///
/// Die Spielwelt zeigt diese Feier, sobald das Kind nach einem Level-Aufstieg
/// (erkennbar am `levelAufstiegAusstehend`-Flag im Spielstand) dorthin
/// zurückkehrt – das Belohnungs-Overlay des Minispiels feiert zuerst
/// ungestört, danach startet hier die Rakete. Alle Animationen sind endlich,
/// damit `pumpAndSettle` in Tests endet.
///
/// Gestalt nach der UI-Überholung AP5: die Belohnungs-Karte (weiß,
/// E2-Dialog-Schatten, keine dunkle Kontur) auf dem zentralen Scrim-Token –
/// Bedienung, Keys und Texte unverändert.
///
/// Issue „Level-Aufstieg-Feier im Querformat: Rakete verdeckt Kopfzeile“,
/// AP1 – das ruhige Bild (Werte und Regel in [FeierLayout]):
///
/// - Die Rakete ist 110 dp klein (vorher 170) und sitzt als Halbbadge auf der
///   Kartenoberkante: die halbe Rakete über dem Kartenrand, die andere
///   Hälfte auf der Karte. Sie fliegt nicht mehr durchs Bild, sondern gleitet
///   zu Beginn 10 dp zu ihrem Anker – innerhalb des Korridors überdeckt sie
///   weder die Kopfzeile der Spielwelt noch einen Text der Karte.
/// - Die Karte steht in der Fläche zwischen Kopfzeile und unterem
///   Safe-Area-Rand vertikal mittig; ein „Weiter!“-Knopf läuft nicht mehr am
///   unteren Rand aus dem Bild.
/// - Kosmo sitzt mit 12 dp Luft über der Rakete (vorher über der Karte, wo
///   jetzt die Rakete sitzt) – weiterhin mittig, niemals auf der Karte.
/// - Die Feier-Karte ist eine [DialogKarte] mit deckender Unterlage: Nichts
///   aus der Spielwelt (Kachel-Ecken, Sparschwein) scheint durch sie hindurch.
///
/// Blocker „Beim Level-Aufstieg liegt ‚Weiter!‘ außerhalb des Bildes“, AP1:
/// Auf Phone-Quer-Bildschirmen (kompaktes Gerüst, verfügbare Höhe unter
/// 480 dp – z. B. Pixel 7 Pro mit 891×411 dp) reichte die Höhe für Kosmo,
/// Rakete und Karte nicht mehr: „Weiter!“ lag unter dem Bildrand, und weil
/// der Aufstieg gespeichert ist, hing das Kind fest. Deshalb:
///
/// - Im kompakten Layout steht nur die Karte (mit ihrer Rakete als Halbbadge)
///   in SafeArea > Center > FittedBox(scaleDown) wie in der Welt-Feier – die
///   Gruppe passt immer ins Bild, das separate Kosmo-Bild entfällt (es war
///   die „zweite Rakete“ aus dem Issue); über der Karte bleibt der Raum für
///   Raketen-Überstand und Korridor frei.
/// - Ein Tipp irgendwo auf der Feier schließt sie wie „Weiter!“ – die Feier
///   ist damit nie unerreichbar. Beides ruft [LevelUpFeier.beimWeiter] genau
///   einmal.
/// - Das Tablet-Layout (CustomSingleChildLayout nach [FeierLayout]) bleibt
///   unverändert.
class LevelUpFeier extends StatefulWidget {
  const LevelUpFeier({
    super.key,
    required this.level,
    required this.beimWeiter,
    this.kopfzeileUnten,
  });

  /// Das neu erreichte Level.
  final int level;

  /// Wird mit dem „Weiter!“-Button aufgerufen (Feier bestätigen).
  final VoidCallback beimWeiter;

  /// Unterkante der Kopfzeile des Screens dahinter in dp vom oberen
  /// Bildrand (bei Safe Area inklusive Statusleiste): Ab hier darf die Feier
  /// beginnen. `null` → der obere Safe-Area-Rand (kein Screen mit Kopfzeile
  /// darunter, wie in Tests).
  final double? kopfzeileUnten;

  /// Größe der Rakete in dp ([FeierLayout.raketeGroesse]).
  static const double raketeGroesse = FeierLayout.raketeGroesse;

  /// Dauer der Start-Animation der Rakete (unverändert; easeInCubic).
  static const Duration flugDauer = Duration(milliseconds: 2200);

  @override
  State<LevelUpFeier> createState() => _LevelUpFeierState();
}

/// Platziert die Gruppe der Feier (Kosmo, Luft, Karte) nach
/// [berechneFeierLayout]: horizontal mittig, die Karte in der Fläche zwischen
/// Kopfzeile ([kopfzeileUnten]) und unterem Safe-Area-Rand (Fläche unter dem
/// unteren Inset [untenInset]) vertikal zentriert (mit Klemmregel).
///
/// Die Gruppe wird mit unbegrenzter Höhe gemessen – ist sie höher als die
/// Fläche, ragt sie über den Rand hinaus, statt einen Layout-Überlauf zu
/// werfen (auf den Zielgeräten reicht der Platz immer).
class _FeierPlatzierung extends SingleChildLayoutDelegate {
  const _FeierPlatzierung({
    required this.kopfzeileUnten,
    required this.untenInset,
  });

  final double kopfzeileUnten;
  final double untenInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    // Ohne Höhe (unbeschränkt) gibt es keine Fläche zum Zentrieren: Die
    // Gruppe beginnt dann unter der Kopfzeile.
    final bildUnten = size.height.isFinite
        ? size.height - untenInset
        : kopfzeileUnten;
    final werte = berechneFeierLayout(
      FeierLayoutQuery(
        kopfzeileUnten: kopfzeileUnten,
        bildUnten: bildUnten,
        gruppenHoehe: childSize.height,
      ),
    );
    return Offset((size.width - childSize.width) / 2, werte.gruppenOben);
  }

  @override
  bool shouldRelayout(_FeierPlatzierung alt) =>
      alt.kopfzeileUnten != kopfzeileUnten || alt.untenInset != untenInset;
}

class _LevelUpFeierState extends State<LevelUpFeier>
    with SingleTickerProviderStateMixin {
  /// Start-Animation der Rakete: Sie gleitet von 10 dp unter ihrem Anker zum
  /// Anker (Korridor, [FeierLayout.raketeKorridor]), beschleunigt
  /// (easeInCubic) – Dauer und Kurve wie der frühere Flug.
  late final AnimationController _flug = AnimationController(
    vsync: this,
    duration: LevelUpFeier.flugDauer,
  );

  bool _gefeiert = false;

  /// Die Feier ist bereits bestätigt („Weiter!“ oder Tipp): [LevelUpFeier.beimWeiter]
  /// wird genau einmal aufgerufen.
  bool _erledigt = false;

  @override
  void initState() {
    super.initState();
    _flug.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gefeiert) return;
    _gefeiert = true;
    // Fanfare und Kosmos Lob (AK28) – einmalig beim Erscheinen.
    final dienste = ServiceScope.maybeOf(context);
    dienste?.sound.play(SoundEffekt.levelUp);
    dienste?.sprache.speak(KosmoTexte.levelAufstieg(widget.level));
  }

  @override
  void dispose() {
    _flug.dispose();
    super.dispose();
  }

  /// Die Feier bestätigen – über „Weiter!“ oder einen Tipp irgendwo auf der
  /// Feier: Klick, dann [LevelUpFeier.beimWeiter], genau einmal.
  void _weiter() {
    if (_erledigt) return;
    _erledigt = true;
    ServiceScope.maybeOf(context)?.sound.play(SoundEffekt.klick);
    widget.beimWeiter();
  }

  @override
  Widget build(BuildContext context) {
    // Kompaktes Phone-Querformat: Dieselbe Entscheidung wie das Gerüst des
    // Screens dahinter – hier aus dem Bildschirm gerechnet
    // (`istSpielGeruestKompaktAuf`), weil die Feier als Overlay *oberhalb* des
    // Gerüsts hängt und dessen Scope nicht sieht.
    final kompakt = istSpielGeruestKompaktAuf(context);
    // Die Feier füllt den Screen (Positioned.fill) und liegt damit über der
    // Safe Area: Die Unterkante der Kopfzeile nennt der Screen dahinter
    // (sonst der obere Safe-Area-Rand), das untere Inset melden die
    // Systemleisten.
    final media = MediaQuery.of(context);
    final kopfzeileUnten = widget.kopfzeileUnten ?? media.padding.top;
    return Positioned.fill(
      key: const Key('levelup_feier'),
      // Der Abdunkler füllt das ganze Bild; die Trefferfläche „Überall
      // antippbar“ ist die Safe Area darüber, damit die Systemleisten frei
      // bleiben (Konvention). Ein Tipp auf die Feier schließt sie wie
      // „Weiter!“ (der Knopf darin fängt seinen Tipp selbst ab). Die
      // Platzierung rechnet in Koordinaten der Safe Area: oben vom Rand der
      // Kopfzeile bis zum unteren Rand des Bildes, genau wie vorher.
      child: ColoredBox(
        color: AppColors.scrim,
        child: SafeArea(
          child: GestureDetector(
            onTap: _weiter,
            behavior: HitTestBehavior.opaque,
            child: kompakt
                ? _kompakt()
                : CustomSingleChildLayout(
                    delegate: _FeierPlatzierung(
                      kopfzeileUnten: math.max(
                        0.0,
                        kopfzeileUnten - media.padding.top,
                      ),
                      untenInset: 0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Kosmo freut sich mit über der Rakete.
                        RepaintBoundary(
                          child: SizedBox(
                            key: const Key('levelup_kosmo'),
                            width: FeierLayout.kosmoGroesse,
                            height: FeierLayout.kosmoGroesse,
                            child: Image.asset(
                              'assets/images/kosmo.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: FeierLayout.luftZurKarte),
                        _karte(),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  /// Kompaktes Layout (Phone-Quer): die Karte allein, in der Safe Area
  /// (sie umschließt hier die Trefferfläche) zentriert und als Ganzes
  /// herunter skaliert, wo sie nicht hinpasst – derselbe Aufbau wie die
  /// Feier zum Abschluss einer Welt. Über der Karte bleibt der Raum für den
  /// halben Raketen-Überstand und den Korridor ihrer Start-Animation frei,
  /// damit die Rakete nicht abgeschnitten wird; das separate Kosmo-Bild
  /// entfällt (die „zweite Rakete“ aus dem Issue).
  Widget _kompakt() {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                height:
                    FeierLayout.raketeUeberstand + FeierLayout.raketeKorridor,
              ),
              _karte(),
            ],
          ),
        ),
      ),
    );
  }

  /// Die Karte mit der Rakete als Halbbadge auf ihrer Oberkante.
  Widget _karte() {
    return DialogKarte(
      key: const Key('levelup_karte'),
      // Die Belohnungs-Karte wie im Belohnungs-Overlay (AP5): Karten-Ecken,
      // Schatten-Ebene E2 – freundlich-flach ohne Kontur, mit deckender
      // Unterlage (DialogKarte, AP4 der UI-Überholung 2, Teil 2).
      child: Stack(
        // Die halbe Rakete ragt über die Kartenoberkante: kein Abschneiden.
        clipBehavior: Clip.none,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: FeierLayout.kartenMaxBreite,
            ),
            child: Padding(
              // Oben 72 dp: Platz für die halbe Rakete auf der Karte plus
              // 17 dp Luft zum ersten Text.
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s32,
                FeierLayout.kartenInnenOben,
                AppSpacing.s32,
                AppSpacing.s32,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    key: const Key('levelup_titel'),
                    'Level ${widget.level}!',
                    style: AppText.display.copyWith(
                      color: AppColors.primaerHell,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  const Text('Du bist größer geworden!', style: AppText.karte),
                  const SizedBox(height: AppSpacing.s8),
                  // Sterne auf dem Gold-Chip des Bereichs „Belohnungen“ (wie
                  // im Belohnungs-Overlay, AP5).
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.12),
                      borderRadius: const BorderRadius.all(
                        Radius.circular(AppRadius.chip),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SymbolBild(Symbol.stern, groesse: 44),
                        SymbolBild(Symbol.stern, groesse: 60),
                        SymbolBild(Symbol.stern, groesse: 44),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  ElevatedButton.icon(
                    key: const Key('levelup_weiter'),
                    onPressed: _weiter,
                    icon: const SymbolBild(Symbol.rakete, groesse: 36),
                    label: const Text('Weiter!'),
                  ),
                ],
              ),
            ),
          ),
          // Die Rakete als Halbbadge: mittig auf der Kartenoberkante, der
          // Anker 55 dp über dem Rand. Sie startet 10 dp tiefer und gleitet
          // zum Anker; gezeichnet über der Karte, damit ihre untere Hälfte
          // auf der Karte sichtbar bleibt (das RepaintBoundary hält die
          // Bewegung in der eigenen Ebene).
          AnimatedBuilder(
            animation: _flug,
            builder: (context, kind) {
              final t = Curves.easeInCubic.transform(_flug.value);
              return Positioned(
                top:
                    -FeierLayout.raketeUeberstand +
                    FeierLayout.raketeKorridor * (1 - t),
                left: 0,
                right: 0,
                child: Center(child: kind),
              );
            },
            child: const RepaintBoundary(
              child: Rakete(
                key: Key('levelup_rakete'),
                size: FeierLayout.raketeGroesse,
                grad: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
