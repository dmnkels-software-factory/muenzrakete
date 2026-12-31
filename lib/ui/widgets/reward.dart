import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../../core/services/service_scope.dart';
import '../../core/services/sound.dart';
import '../routes.dart';
import '../theme.dart';
import 'companion.dart';
import 'dialog_karte.dart';
import 'konfetti_regen.dart';
import 'symbol_bild.dart';

/// Höhenschwelle (verfügbare Höhe nach Safe Area in dp), ab der der
/// Ergebnis-Dialog ([BelohnungsOverlay]) im aufrechten Tablet-Aufbau statt im
/// kompakten Phone-Quer-Zweispalter steht (UI-Überholung 2, Teil 3 – AP2,
/// Entwurf Abschnitt 3 und 4).
const double ergebnisDialogKompaktSchwelle = 520.0;

/// Maximale Breite der kompakten Ergebnis-Dialog-Karte im Phone-Querformat
/// (dp, Entwurf Abschnitt 4).
const double ergebnisDialogKompaktMaxBreite = 560.0;

/// Layoutvariante des Ergebnis-Dialogs ([BelohnungsOverlay], Entwurf
/// Abschnitt 3 und 4):
/// - [aufrecht]: ab [ergebnisDialogKompaktSchwelle] (520 dp, alle Tablets).
/// - [kompakt]: darunter (alle Phone-Quer-Größen, Zweispalter mit Rakete links).
enum ErgebnisDialogVariante { aufrecht, kompakt }

/// Wählt die Layoutvariante des Ergebnis-Dialogs aus der verfügbaren Höhe nach
/// Safe Area (reine Funktion, Entwurf Abschnitt 3 und 7).
ErgebnisDialogVariante waehleDialogVariante(double verfuegbareHoehe) =>
    verfuegbareHoehe < ergebnisDialogKompaktSchwelle
    ? ErgebnisDialogVariante.kompakt
    : ErgebnisDialogVariante.aufrecht;

/// Belohnungs-Overlay nach einem abgeschlossenen Minispiel (AK16, AP5;
/// Phone-Quer-Erweiterung UI-Überholung 2, Teil 3 – AP2).
///
/// Deckt den Minispiel-Screen ab und feiert sofort: Sterne fliegen nacheinander
/// ein, XP- und Geldzähler zählen hoch, Konfetti regnet (≤ 60 Partikel
/// als Asset-Teilchen), der Erfolgs-Jingle spielt und Kosmo spricht das Lob –
/// Text, Ton und Animation zusammen, damit Kinder den Erfolg ohne
/// Lesekenntnisse erleben (Anforderung 10).
///
/// Gestalt nach der UI-Überholung AP5 (Entwurf „Belohnungen“): deckende
/// [DialogKarte] (E2-Dialog-Schatten, keine dunkle Kontur) auf dem Scrim,
/// Sterne in der Bereichsfarbe Gold auf getöntem Chip, Zähler als Chips der
/// Skala – alle Werte ausschließlich aus `lib/ui/theme.dart`.
///
/// UI-Überholung 2, Teil 3 – AP2 (Akzeptanzkriterien 5–7):
///
/// - Respektiert die [SafeArea] (Statusleiste, Home-Balken, seitliche Cutouts)
///   mit zusätzlich `AppSpacing.s8` Außenrand – ohne `Scrollable` (kein
///   Scrollzwang).
/// - Wählt über [waehleDialogVariante] (Schwelle 520 dp verfügbare Höhe):
///   - `aufrecht` (≥ 520 dp, alle Tablets): bisheriger Aufbau mit Kosmo 12 dp
///     über der [DialogKarte]; zusammen als `ergebnis-dialog` innerhalb der
///     Safe Area.
///   - `kompakt` (< 520 dp, alle Phone-Quer-Größen 844×390, 926×428,
///     736×414 dp): zentrierte [DialogKarte] (max. 560 dp breit, Padding 16 dp)
///     als Zweispalter `Row[Rakete (108×144, FittedBox, vollständig auf der
///     Karte) | Expanded(Titel 24 sp, Sterne, XP-/Geld-Chips, Nochmal/Weiter
///     je Expanded, 56 dp hoch)]`.
///
/// Alle Animationen sind **endlich** (kein repeat), damit `pumpAndSettle` in
/// Tests endet. Der große Weiter-Button führt zurück zum Ort.
class BelohnungsOverlay extends StatefulWidget {
  const BelohnungsOverlay({
    super.key,
    required this.sterne,
    required this.xpGewinn,
    required this.centGewinn,
    this.beimWeiter,
    this.beimNochmal,
    this.titel = 'Geschafft!',
    this.spruch = KosmoTexte.belohnung,
    this.abzeichen,
  });

  /// Erspielte Sterne (1–3, nie 0 – Anforderung 14).
  final int sterne;

  /// Gewonnene XP (Entwurf: Balancing, z. B. 40 für die Geldstadt).
  final int xpGewinn;

  /// Gewonnenes Taschengeld in Cent (z. B. 50 für 0,50 €).
  final int centGewinn;

  /// Hook nach dem Weiter-Button (vor dem Zurücknavigieren).
  final VoidCallback? beimWeiter;

  /// Zeigt, wenn gesetzt, einen zusätzlichen „Nochmal“-Button (Entwurf
  /// Abschnitt 4, Ergebnis-Screen: „Nochmal“/„Weiter“ je 56 dp hoch), der
  /// das Minispiel von vorn startet.
  final VoidCallback? beimNochmal;

  /// Überschrift der Karte; das Sparabenteuer feiert hier sein Sparziel
  /// (AK23: „Sparziel erreicht!“).
  final String titel;

  /// Was Kosmo beim Erscheinen vorliest (Standard: das Lob). `null` → das
  /// Overlay selbst spricht nichts: Dann hat der Screen den Erfolgssatz
  /// schon über seine Kosmo-Leiste angesagt (genau ein Satz, Blase und
  /// Sprachausgabe im Einklang – wie das Sparschwein-Rennen, AP2).
  final String? spruch;

  /// Optionales Abzeichen über dem Titel – z. B. das Geschenk des
  /// Sparabenteuers (AK23).
  final Widget? abzeichen;

  @override
  State<BelohnungsOverlay> createState() => _BelohnungsOverlayState();
}

class _BelohnungsOverlayState extends State<BelohnungsOverlay>
    with TickerProviderStateMixin {
  /// Steuert Sternchen-Flug und Zähler (staffelweise Intervalle).
  late final AnimationController _aufbau = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  );

  /// Konfetti-Regen, läuft einmal durch.
  late final AnimationController _konfetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  /// Konfetti-Partikel: fest bestimmt (seedierter Zufall), damit das Bild
  /// deterministisch und Tests stabil bleiben.
  late final List<KonfettiTeil> _teile = List.generate(56, KonfettiTeil.neu);

  bool _gefeiert = false;

  @override
  void initState() {
    super.initState();
    _aufbau.forward();
    _konfetti.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gefeiert) return;
    _gefeiert = true;
    // Erfolgsmoment mit Jingle und Stimme (AK16) – einmalig beim Erscheinen.
    final dienste = ServiceScope.maybeOf(context);
    dienste?.sound.play(SoundEffekt.erfolg);
    final spruch = widget.spruch;
    if (spruch != null) dienste?.sprache.speak(spruch);
  }

  @override
  void dispose() {
    _aufbau.dispose();
    _konfetti.dispose();
    super.dispose();
  }

  void _weiter() {
    ServiceScope.maybeOf(context)?.sound.play(SoundEffekt.klick);
    widget.beimWeiter?.call();
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      key: const Key('belohnung'),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Konfetti-Regen hinter dem Scrim (wie bisher als Malgrund).
          KonfettiRegen(animation: _konfetti, teile: _teile),
          ColoredBox(
            // Scrim über dem Minispiel-Screen (zentraler Token, AP4).
            // Deckt flächig ab und fängt Taps außerhalb des Dialogs ab.
            color: AppColors.scrim,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, mass) {
                  final variante = waehleDialogVariante(mass.maxHeight);
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.s8),
                    child: Center(
                      child: variante == ErgebnisDialogVariante.kompakt
                          ? _dialogKompakt()
                          : _dialogAufrecht(mass.maxHeight),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Aufrechte Variante ab [ergebnisDialogKompaktSchwelle] (520 dp, alle
  /// Tablet-Größen): Kosmo 12 dp über der [DialogKarte], zusammen als
  /// `ergebnis-dialog` vollständig innerhalb der Safe Area.
  Widget _dialogAufrecht(double verfuegbareHoehe) {
    // Nur im schmalen Grenzbereich 520–599 dp leicht komprimiert, damit auch
    // mit Abzeichen am exakten Breakpoint 520 dp kein Overflow entsteht. Auf
    // allen Tablet-Größen (≥ 720 dp nach Insets) bleiben die Maße unverändert.
    final knapp = verfuegbareHoehe < 600;
    final kosmoGroesse = knapp ? 92.0 : 110.0;
    return KeyedSubtree(
      key: const Key('ergebnis-dialog'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Kosmo freut sich mit – 12 dp über der Karte, mittig (wie in der
          // Level-Feier); reine Deko, nicht interaktiv.
          SizedBox(
            key: const Key('dialog-rakete'),
            width: kosmoGroesse,
            height: kosmoGroesse,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                key: const Key('belohnung_kosmo'),
                width: kosmoGroesse,
                height: kosmoGroesse,
                child: Image.asset(
                  'assets/images/kosmo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          // RepaintBoundary um die Karte (Entwurf Abschnitt 6): Die Stern- und
          // Zähler-Animation bleibt so in der eigenen Ebene – der Konfetti-
          // Regen muss die Karte nicht mit neu zeichnen.
          RepaintBoundary(child: _karteAufrecht(knapp: knapp)),
        ],
      ),
    );
  }

  /// Kompakte Phone-Quer-Variante unter [ergebnisDialogKompaktSchwelle]
  /// (< 520 dp, alle drei Phone-Quer-Größen): zentrierte [DialogKarte]
  /// (max. 560 dp breit, Padding 16 dp) als Zweispalter mit der Rakete links
  /// vollständig innerhalb der Karte und Titel, Sternen, Chips und Knöpfen
  /// rechts – ohne Scrollable und ohne Overflow.
  Widget _dialogKompakt() {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ergebnisDialogKompaktMaxBreite,
      ),
      child: RepaintBoundary(
        child: KeyedSubtree(
          key: const Key('ergebnis-dialog'),
          child: DialogKarte(
            key: const Key('belohnung_karte'),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Statische Rakete vollständig auf der Dialog-Karte (Slot
                  // 108×144 dp im 3:4-Format von kosmo.png, Entwurf: 96–120 dp
                  // breit mit FittedBox).
                  SizedBox(
                    key: const Key('dialog-rakete'),
                    width: 108,
                    height: 144,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        key: const Key('belohnung_kosmo'),
                        width: 108,
                        height: 144,
                        child: Image.asset(
                          'assets/images/kosmo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _titelKompakt(),
                        const SizedBox(height: AppSpacing.s8),
                        _sterne(groesse: 48, kompakt: true),
                        const SizedBox(height: AppSpacing.s8),
                        _zaehlerReihe(kompakt: true),
                        const SizedBox(height: AppSpacing.s12),
                        _knopfReiheKompakt(),
                      ],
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

  Widget _titelKompakt() {
    final titel = Text(
      key: const Key('belohnung_titel'),
      widget.titel,
      style: AppText.dialogTitelKompakt,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
    );
    if (widget.abzeichen == null) {
      return FittedBox(fit: BoxFit.scaleDown, child: titel);
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: FittedBox(fit: BoxFit.contain, child: widget.abzeichen!),
          ),
          const SizedBox(width: AppSpacing.s8),
          titel,
        ],
      ),
    );
  }

  Widget _karteAufrecht({required bool knapp}) {
    final innenPadding = knapp
        ? const EdgeInsets.symmetric(
            horizontal: AppSpacing.s24,
            vertical: AppSpacing.s16,
          )
        : const EdgeInsets.fromLTRB(
            AppSpacing.s32,
            AppSpacing.s32,
            AppSpacing.s32,
            AppSpacing.s24,
          );
    return DialogKarte(
      key: const Key('belohnung_karte'),
      // Freundlich-flach (Entwurf Abschnitt 5): weiße Karte, Ecken wie Karten,
      // Schatten-Ebene E2 (Dialog) – ohne dunkle Kontur des alten Designs.
      // Die DialogKarte bringt die deckende Unterlage unter dem Glas-Verlauf
      // mit (UI-Überholung 2, Teil 2 – AP5): Ecken, Rand, Schatten und
      // Verlauf sind gegenüber vorher unverändert.
      child: Padding(
        padding: innenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.abzeichen != null) ...[
              if (knapp)
                SizedBox(
                  width: 48,
                  height: 48,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: widget.abzeichen!,
                  ),
                )
              else
                widget.abzeichen!,
              const SizedBox(height: AppSpacing.s8),
            ],
            Text(
              key: const Key('belohnung_titel'),
              widget.titel,
              style: AppText.display,
            ),
            const SizedBox(height: AppSpacing.s12),
            _sterne(groesse: knapp ? 64 : 80, kompakt: false),
            SizedBox(height: knapp ? AppSpacing.s12 : AppSpacing.s16),
            _zaehlerReihe(kompakt: false),
            SizedBox(height: knapp ? AppSpacing.s16 : AppSpacing.s24),
            _knopfReiheAufrecht(),
          ],
        ),
      ),
    );
  }

  Widget _zaehlerReihe({required bool kompakt}) {
    final reihe = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _zaehler(
          key: const Key('belohnung_xp'),
          icon: SymbolBild(Symbol.rakete, groesse: kompakt ? 28 : 40),
          text: AnimatedBuilder(
            animation: _aufbau,
            builder: (context, _) {
              final anteil = Curves.easeOut.transform(
                _intervalWert(0.30, 0.95, _aufbau.value),
              );
              return Text(
                '+${(widget.xpGewinn * anteil).round()} XP',
                style: kompakt ? AppText.karte : AppText.titel,
              );
            },
          ),
          kompakt: kompakt,
        ),
        SizedBox(width: kompakt ? AppSpacing.s12 : AppSpacing.s24),
        _zaehler(
          key: const Key('belohnung_geld'),
          // Münze wie in der Geld-Anzeige des HUD (Issue „Belohnungsgeld zeigt
          // ein Sparschwein, landet aber im Geldbeutel“): Der Geldgewinn wird
          // als Taschengeld gebucht (GameState.gibBelohnung), nie ins
          // Sparschwein – das Kind erkennt die Münze aus der Kopfzeile wieder.
          icon: _MuenzBild(groesse: kompakt ? 28 : 40),
          text: AnimatedBuilder(
            animation: _aufbau,
            builder: (context, _) {
              final anteil = Curves.easeOut.transform(
                _intervalWert(0.40, 1.0, _aufbau.value),
              );
              return Text(
                '+${Geld.anzeigen((widget.centGewinn * anteil).round())}',
                style: kompakt ? AppText.karte : AppText.titel,
              );
            },
          ),
          kompakt: kompakt,
        ),
      ],
    );
    if (!kompakt) return reihe;
    return FittedBox(fit: BoxFit.scaleDown, child: reihe);
  }

  Widget _knopfReiheAufrecht() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.beimNochmal != null) ...[
          KeyedSubtree(
            key: const Key('dialog-nochmal'),
            child: OutlinedButton.icon(
              key: const Key('belohnung_nochmal_button'),
              onPressed: widget.beimNochmal,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, AppTouch.comfort),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
                side: const BorderSide(color: Colors.white, width: 2),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.button),
                  ),
                ),
                textStyle: AppText.fliessFett,
                foregroundColor: Colors.white,
              ),
              icon: const SymbolBild(Symbol.nochmal, groesse: 32),
              label: const Text('Nochmal'),
            ),
          ),
          const SizedBox(width: AppSpacing.s16),
        ],
        KeyedSubtree(
          key: const Key('dialog-weiter'),
          child: ElevatedButton.icon(
            key: const Key('belohnung_weiter_button'),
            onPressed: _weiter,
            icon: const SymbolBild(Symbol.pfeilRechts, groesse: 40),
            label: const Text('Weiter!'),
          ),
        ),
      ],
    );
  }

  Widget _knopfReiheKompakt() {
    return Row(
      children: [
        if (widget.beimNochmal != null) ...[
          Expanded(
            child: KeyedSubtree(
              key: const Key('dialog-nochmal'),
              child: OutlinedButton.icon(
                key: const Key('belohnung_nochmal_button'),
                onPressed: widget.beimNochmal,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(AppTouch.min, AppTouch.comfort),
                  fixedSize: const Size.fromHeight(AppTouch.comfort),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                  ),
                  side: const BorderSide(color: Colors.white, width: 2),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.button),
                    ),
                  ),
                  textStyle: AppText.fliessFett,
                  foregroundColor: Colors.white,
                ),
                icon: const SymbolBild(Symbol.nochmal, groesse: 26),
                label: const Text('Nochmal', maxLines: 1, softWrap: false),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
        ],
        Expanded(
          child: KeyedSubtree(
            key: const Key('dialog-weiter'),
            child: ElevatedButton.icon(
              key: const Key('belohnung_weiter_button'),
              onPressed: _weiter,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(AppTouch.min, AppTouch.comfort),
                fixedSize: const Size.fromHeight(AppTouch.comfort),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              ),
              icon: const SymbolBild(Symbol.pfeilRechts, groesse: 30),
              label: const Text('Weiter!', maxLines: 1, softWrap: false),
            ),
          ),
        ),
      ],
    );
  }

  Widget _zaehler({
    required Key key,
    required Widget icon,
    required Widget text,
    required bool kompakt,
  }) {
    return Container(
      key: key,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: kompakt ? AppSpacing.s4 : AppSpacing.s8,
      ),
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: AppSpacing.s8),
          text,
        ],
      ),
    );
  }

  /// Drei Sternplätze: erspielte Sterne fliegen nacheinander herein
  /// (easeOutBack-Bounce), die restlichen bleiben als helle Umrisse sichtbar.
  /// Der Chip in der Bereichsfarbe Gold (12 % wie die Phasen-Chips) ordnet die
  /// Feier dem Bereich „Belohnungen“ zu.
  Widget _sterne({required double groesse, required bool kompakt}) {
    return AnimatedBuilder(
      animation: _aufbau,
      builder: (context, _) {
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: kompakt ? AppSpacing.s12 : AppSpacing.s16,
            vertical: kompakt ? AppSpacing.s4 : AppSpacing.s8,
          ),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.12),
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadius.chip),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Transform.scale(
                  scale: _sternSkalierung(i),
                  child: SymbolBild(
                    i < widget.sterne ? Symbol.stern : Symbol.sternLeer,
                    key: Key('belohnung_stern_$i'),
                    groesse: groesse,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Skalierung des [i]-ten Sterns: erspielte Sterne wachsen staffelweise mit
  /// Bounce, leere Plätze bleiben einfach sichtbar.
  double _sternSkalierung(int i) {
    if (i >= widget.sterne) return 1.0;
    final t = Curves.easeOutBack.transform(
      _intervalWert(0.05 + i * 0.16, 0.45 + i * 0.16, _aufbau.value),
    );
    return 0.2 + 0.8 * t;
  }

  /// Wert eines Teilintervalls von [anfang] bis [ende] aus dem Controller-Wert.
  double _intervalWert(double anfang, double ende, double wert) {
    if (wert <= anfang) return 0;
    if (wert >= ende) return 1;
    return (wert - anfang) / (ende - anfang);
  }
}

/// Das Münz-Bild der Geld-Anzeige für den Geld-Chip der Belohnung
/// ([Key('belohnung_geld')]): dieselbe Bildquelle und Darstellung wie im
/// `CoinChip` des HUD (`hud_geld`) – gespiegelt, weil die Referenz dort inline
/// ist und `coin_chip.dart` für diesen Tausch unverändert bleibt. Quadratisch
/// in [groesse] (28 dp kompakt, 40 dp aufrecht – wie bisher das Symbol);
/// dekorativ ohne Semantik, genau wie zuvor das [SymbolBild].
class _MuenzBild extends StatelessWidget {
  const _MuenzBild({required this.groesse});

  /// Kantenlänge in dp.
  final double groesse;

  /// Bildquelle der Münze – identisch zum `CoinChip` des HUD.
  static const String asset = 'assets/images/muenze_symbol.png';

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: groesse,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}
