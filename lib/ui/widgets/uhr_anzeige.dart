import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Einfache Uhr eines Minispiels – die **vergangene** Zeit als Kreisbogen
/// (Issue „Sechs neue Welten mit 18 Minispielen“, AP11 „Mehr Arbeit, mehr
/// Lohn, einfache Uhr“; Entwurf Abschnitt 2 – Baustein `UhrAnzeige`: „Kreisbogen
/// für vergangene Zeit“).
///
/// Anders als die [SpielUhr] (Restzeit als Zahl und Balken) füllt sich hier
/// der Ring von oben im Uhrzeigersinn, je Sekunde ein Stück, bis er nach
/// [limit] geschlossen ist – ohne Lesen ablesbar, wie viel Zeit vergangen
/// ist. In der Mitte steht [kind] (das Uhr-Bild). Die Farbe zeigt ohne Worte,
/// dass es knapp wird: Ist mehr als die Hälfte der Zeit übrig, mint; bis zu
/// einem Viertel gold; im letzten Viertel rot – dieselben Marken wie bei der
/// Spiel-Uhr. Mit [mitZiffer] steht rechts daneben die Zahl der vergangenen
/// Sekunden (ab Altersstufe 3, `uhr_anzeige_ziffer`).
///
/// Reine Anzeige ohne eigenen Timer: Der Screen meldet den Stand über
/// [vergangen] (ein Frame je Sekunde, wie die Spiel-Uhr); der Bogen weicht
/// in [AppMotion.normal] auf den neuen Wert aus (endlich, `pumpAndSettle`
/// kommt zur Ruhe). Der Ring ist ein `CircularProgressIndicator` – nichts
/// wird im Code gezeichnet (Abnahme „keine Zeichnungen im Code“).
class UhrAnzeige extends StatelessWidget {
  const UhrAnzeige({
    super.key,
    required this.limit,
    required this.vergangene,
    required this.kind,
    this.groesse = 96,
    this.ringBreite = 10,
    this.mitZiffer = false,
  });

  /// Schlüssel der Uhr (Tests finden sie darüber in jedem Minispiel).
  static const Key schluessel = Key('uhr_anzeige');

  /// Schlüssel des Kreisbogens.
  static const Key bogenSchluessel = Key('uhr_anzeige_bogen');

  /// Schlüssel der Sekunden-Ziffer.
  static const Key zifferSchluessel = Key('uhr_anzeige_ziffer');

  /// Zeitlimit der Runde (der Ring ist voll, wenn [vergangen] es erreicht).
  final Duration limit;

  /// Vergangene Sekunden (0 … `limit.inSeconds`, darüber hinaus begrenzt).
  final int vergangene;

  /// Bild in der Mitte des Rings (die einfache Uhr).
  final Widget kind;

  /// Außerer Durchmesser des Rings in dp.
  final double groesse;

  /// Breite des Rings in dp.
  final double ringBreite;

  /// Zeigt die vergangenen Sekunden als Ziffer rechts neben dem Ring.
  final bool mitZiffer;

  /// Anteil der vergangenen Zeit (0–1).
  double get anteil =>
      (vergangene / limit.inSeconds).clamp(0.0, 1.0);

  /// Farbe des Bogens nach der übrig behaltenen Zeit (wie die Spiel-Uhr):
  /// mehr als die Hälfte übrig → mint, bis einem Viertel gold, sonst rot.
  Color get farbe {
    final rest = 1 - anteil;
    if (rest > 0.5) return AppColors.anzeigeText;
    if (rest > 0.25) return AppColors.gold;
    return AppColors.fehler;
  }

  @override
  Widget build(BuildContext context) {
    final ring = SizedBox(
      key: schluessel,
      width: groesse,
      height: groesse,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: anteil),
        duration: AppMotion.normal,
        curve: AppMotion.kurve,
        builder: (context, wert, mitte) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: Semantics(
                label:
                    '$vergangene von ${limit.inSeconds} Sekunden vergangen',
                child: CircularProgressIndicator(
                  key: bogenSchluessel,
                  value: wert,
                  strokeWidth: ringBreite,
                  color: farbe,
                  backgroundColor: AppColors.ringLeer,
                  strokeCap: StrokeCap.round,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(ringBreite + AppSpacing.s4),
              child: mitte,
            ),
          ],
        ),
        child: kind,
      ),
    );
    if (!mitZiffer) {
      return RepaintBoundary(child: ring);
    }
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ring,
          const SizedBox(width: AppSpacing.s8),
          Text(
            '$vergangene',
            key: zifferSchluessel,
            style: AppText.zahl,
          ),
        ],
      ),
    );
  }
}
