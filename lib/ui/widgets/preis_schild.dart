import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'muenz_reihe.dart';

/// Preis-Schild (Issue „Sechs neue Welten mit 18 Minispielen“, AP1; Entwurf
/// Abschnitt 2 – Baustein `PreisSchild`): Eine Glas-Karte mit einem Bild
/// (Piktogramm der Ware oder des Wunschs) und darunter dem Preis als
/// [MuenzReihe] – ohne Lesen und ohne Rechnen ablesbar; ab Altersstufe 3 steht
/// daneben zusätzlich die Ziffer ([mitZiffer]), in den Stufen 1–2 ist jeder
/// ganze Euro ein eigenes 1-€-Stück ([einEuroStuecke]). Ohne [preis] (oder mit
/// 0) steht unten der Platzhalter „noch nichts“ (leerer Stern), damit die
/// Karte dieselbe Höhe behält wie ihre Nachbarn – so ist z. B. der noch
/// verborgene große Wunsch in der Eisdiele als Platzhalter erkennbar, ohne zu
/// verraten, was er ist.
///
/// Reine Anzeige, kein Touch-Ziel. Die Karte füllt die Breite ihres Eltern
/// (in einer Reihe: [Expanded]); ihr Bild steht mit [Flexible] in der Mitte,
/// die Höhe folgt dem Inhalt – in einer mittig ausgerichteten Reihe wie der
/// Theke der Eisdiele – oder dem Eltern, das eine feste Höhe vorgibt. Bislang
/// aus der Eisdiele herausgelöst (`_Karte`); die nächsten Spiele stellen ihre
/// Waren und Wünsche genauso dar (Wunschliste, zwei Läden, Packungen,
/// Geschenke).
class PreisSchild extends StatelessWidget {
  const PreisSchild({
    super.key,
    required this.kind,
    this.preis,
    this.mitZiffer = false,
    this.zifferStil,
    this.einEuroStuecke = false,
  });

  /// Bild oder Piktogramm (flexibel in der Höhe, vollständig eingesetzt).
  final Widget kind;

  /// Preis in Cent; `null` oder 0 → Platzhalter „noch nichts“.
  final int? preis;

  /// Zeigt den Preis zusätzlich als Ziffer (ab Altersstufe 3).
  final bool mitZiffer;

  /// Textstil der Ziffer (Entwurf Abschnitt 5: Zahlen ab Stufe 3 in 40–56 sp,
  /// also [AppText.zahl]); `null` → [AppText.titel] wie bisher – durchgereicht
  /// an [MuenzReihe.zifferStil], damit die Ziffer eines Schilds genauso groß
  /// ist wie die benachbter Reihen (AP13, Zins-Karte der Bäumchen-Bank).
  final TextStyle? zifferStil;

  /// Stückelung der Stufen 1–2 (Tabelle 1; `tabellenStufe < 3`): jeder ganze
  /// Euro als eigenes 1-€-Stück, damit das Kind den Preis zählen kann –
  /// durchgereicht an [MuenzReihe.einEuroStuecke].
  final bool einEuroStuecke;

  /// Schlüssel der Münz-Reihe des Preises (für Tests und Layout-Prüfungen).
  static const Key muenzReihe = Key('preis_schild_muenzen');

  static const BoxDecoration _deckel = BoxDecoration(
    color: AppColors.karte,
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.karte)),
    border: Border.fromBorderSide(BorderSide(color: AppColors.glassRand)),
    boxShadow: AppShadows.karte,
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _deckel,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: kind),
            const SizedBox(height: AppSpacing.s8),
            MuenzReihe(
              key: muenzReihe,
              cent: preis ?? 0,
              mitZiffer: mitZiffer,
              zifferStil: zifferStil,
              einEuroStuecke: einEuroStuecke,
            ),
          ],
        ),
      ),
    );
  }
}
