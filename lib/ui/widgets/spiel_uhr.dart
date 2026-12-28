import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Uhr eines Minispiels: der Zeitdruck nach Alter (Issue „Sechs neue Welten
/// …“, R7, AP7; Annahme A2). Ab 8 Jahren zeigt sie, wie viel Zeit für den
/// laufenden Zug bleibt – als große Zahl und als Balken, der sich leert;
/// mit 6–7 Jahren steht sie nicht da (`zeitLimitFuer` liefert `null`).
///
/// Die Uhr misst in ganzen Sekunden mit einem einmal je Sekunde tickenden
/// Timer – bewusst **ohne** Dauer-Animation: Sie plant genau einen Rahmen
/// je Sekunde ein, `pumpAndSettle` in Widget-Tests kommt damit zur Ruhe, und
/// das Spielfeld wird nicht andauernd neu gebaut (die Uhr baut nur sich
/// selbst neu auf).
///
/// Auf dem Tablet steht die Zahl links und der Balken rechts daneben. In der
/// 64-dp-Fußzeile im Phone-Querformat ([kompakt]) stapelt sich beides in einem
/// 64 dp schmalen Feld: Die Zahl oben, der Balken darunter. So lässt die Uhr
/// Kosmos Hinweis-Leiste breit genug für den längsten Tipp der App, auch auf
/// dem schmalsten Prüfformat mit Safe-Area-Rändern (736×414 dp).
///
/// Jede Änderung von [zug] startet die Uhr neu (ein „Zug“ ist eine richtige
/// Handlung des Kindes); läuft sie ab, ruft sie einmal [beiAbgelaufen] auf
/// und steht dann bei null, bis der nächste Zug sie neu startet. Läuft die
/// Uhr ab, während das Spiel schon fertig ist, passiert nichts – sie wird
/// dann nicht mehr gezeigt.
class SpielUhr extends StatefulWidget {
  const SpielUhr({
    super.key,
    required this.limit,
    required this.zug,
    this.beiAbgelaufen,
    this.kompakt = false,
  });

  /// Schlüssel der Uhr (Tests finden sie darüber in jedem Minispiel).
  static const Key schluessel = Key('spiel_uhr');

  /// Zeit je Zug in Sekunden (angezeigt und gezählt).
  final Duration limit;

  /// Nummer des laufenden Zugs: jede Änderung startet die Uhr neu.
  final int zug;

  /// Wird einmal aufgerufen, wenn die Uhr null erreicht.
  final VoidCallback? beiAbgelaufen;

  /// Kompakte Darstellung für die 64-dp-Fußzeile im Phone-Querformat.
  final bool kompakt;

  @override
  State<SpielUhr> createState() => _SpielUhrState();
}

/// Phasen-Anzeige eines Minispiels mit Uhr: der Phasen-Chip [phase] und –
/// hat das Spiel für die Altersstufe ein [zeitLimit] (AP7) – rechts daneben
/// die [SpielUhr]. Ohne Zeitlimit (6–7 Jahre) kommt [phase] unverändert
/// zurück; nach Spielende ([fertig] `true`) steht keine Uhr mehr.
Widget phaseMitUhr({
  required Widget phase,
  required Duration? zeitLimit,
  required int zug,
  required VoidCallback? beiAbgelaufen,
  required bool kompakt,
  bool fertig = false,
}) {
  if (zeitLimit == null || fertig) return phase;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      phase,
      const SizedBox(width: AppSpacing.s8),
      SpielUhr(
        limit: zeitLimit,
        zug: zug,
        beiAbgelaufen: beiAbgelaufen,
        kompakt: kompakt,
      ),
    ],
  );
}

class _SpielUhrState extends State<SpielUhr> {
  Timer? _timer;
  late int _sekundenRest;

  @override
  void initState() {
    super.initState();
    _starten();
  }

  @override
  void didUpdateWidget(SpielUhr alt) {
    super.didUpdateWidget(alt);
    if (alt.zug != widget.zug || alt.limit != widget.limit) _starten();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _starten() {
    _timer?.cancel();
    _sekundenRest = widget.limit.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_sekundenRest > 1) {
        setState(() => _sekundenRest--);
        return;
      }
      _timer?.cancel();
      _timer = null;
      setState(() => _sekundenRest = 0);
      widget.beiAbgelaufen?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final anteil = (_sekundenRest / widget.limit.inSeconds).clamp(0.0, 1.0);
    // Grün (Anzeige-Text), ab der Hälfte gold, im letzten Viertel rot –
    // ohne Worte ablesbar, dass es knapp wird.
    final farbe = anteil > 0.5
        ? AppColors.anzeigeText
        : anteil > 0.25
        ? AppColors.gold
        : AppColors.fehler;
    final zahl = Text(
      '$_sekundenRest',
      key: const Key('spiel_uhr_sekunden'),
      style: (widget.kompakt
              ? AppText.hinweisLeiste.copyWith(fontWeight: FontWeight.w800)
              : AppText.karte)
          .copyWith(color: AppColors.anzeigeText),
    );
    final balken = SizedBox(
      key: const Key('spiel_uhr_balken'),
      width: widget.kompakt ? AppSpacing.s48 : AppSpacing.s32 * 2,
      height: AppSpacing.s8,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.chip)),
        child: Stack(
          children: [
            Container(color: AppColors.bahn),
            FractionallySizedBox(
              widthFactor: anteil,
              child: Container(
                key: const Key('spiel_uhr_balken_fuellung'),
                color: farbe,
              ),
            ),
          ],
        ),
      ),
    );
    return RepaintBoundary(
      child: Semantics(
        label: 'Noch $_sekundenRest Sekunden',
        child: Container(
          key: SpielUhr.schluessel,
          height: widget.kompakt ? AppTouch.min : AppTouch.comfort,
          padding: EdgeInsets.symmetric(
            horizontal: widget.kompakt ? AppSpacing.s8 : AppSpacing.s12,
          ),
          decoration: const BoxDecoration(
            color: AppColors.anzeigeFlaeche,
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.pille)),
          ),
          child: widget.kompakt
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [zahl, const SizedBox(height: AppSpacing.s4), balken],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [zahl, const SizedBox(width: AppSpacing.s8), balken],
                ),
        ),
      ),
    );
  }
}
