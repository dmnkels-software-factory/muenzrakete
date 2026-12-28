import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../theme.dart';
import 'coin.dart';

/// IDs der Waren im Einkaufsladen (AP6).
///
/// Die IDs verbinden Ort, Minispiel und Test-Keys (`ware_<id>`); die Preise
/// (`LadenWare` im Minispiel) und die Zeichnungen ([WareBild]) gehören
/// zusammen, damit das Kind die Waren überall wiedererkennt.
class WarenIds {
  WarenIds._();

  static const String apfel = 'apfel';
  static const String malbuch = 'malbuch';
  static const String ball = 'ball';

  /// Pokal – ab Alter 10 die vierte Ware im Regal (Issue „Sechs neue Welten
  /// …“, AP7: vier Auswahlmöglichkeiten).
  static const String pokal = 'pokal';
}

/// Bild einer Laden-Ware (Apfel, Malbuch, Ball) – dieselbe Grafik im
/// Laden-Ort und im Minispiel (`assets/images/apfel|buch|ball.png`).
class WareBild extends StatelessWidget {
  const WareBild({super.key, required this.ware, this.groesse = 120});

  /// Waren-ID aus [WarenIds].
  final String ware;

  /// Kantenlänge in Pixeln.
  final double groesse;

  @override
  Widget build(BuildContext context) {
    final datei = switch (ware) {
      WarenIds.apfel => 'apfel',
      WarenIds.malbuch => 'buch',
      WarenIds.pokal => 'pokal',
      _ => 'ball',
    };
    return SizedBox.square(
      dimension: groesse,
      child: Image.asset(
        'assets/images/$datei.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// Preisschild mit Münz-Piktogramm und Preis (AP6, Entwurf Abschnitt 4:
/// „Regal mit Waren + Preisschildern (Münz-Piktogramm)“).
///
/// Der Preis erscheint doppelt – als Münz-Reihe ([Geld.stueckeln], damit auch
/// ohne Lesekenntnisse klar ist, welche Münzen der Preis wert ist) und als
/// Zahl. Warentyp: [WareBild] daneben zeigt, wozu der Preis gehört.
class PreisSchild extends StatelessWidget {
  const PreisSchild({
    super.key,
    required this.preisCent,
    this.muenzGroesse = 30,
    this.textGroesse = 26,
  });

  /// Preis in Cent.
  final int preisCent;

  /// Größe der Münzen der Münz-Reihe.
  final double muenzGroesse;

  /// Schriftgröße der Preiszahl.
  final double textGroesse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: MRColors.papier,
        borderRadius: BorderRadius.circular(MRFormen.klein),
        border: Border.all(color: MRColors.tinte, width: MRFormen.kontur),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final cent in Geld.stueckeln(preisCent))
            Padding(
              padding: const EdgeInsets.only(right: 3),
              child: GeldStueckWidget(cent: cent, groesse: muenzGroesse),
            ),
          const SizedBox(width: 6),
          Text(
            Geld.anzeigen(preisCent),
            style: TextStyle(
              fontSize: textGroesse,
              fontWeight: FontWeight.w800,
              color: MRColors.tinte,
            ),
          ),
        ],
      ),
    );
  }
}
