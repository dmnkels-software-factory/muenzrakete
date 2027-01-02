import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import 'fleiss_uhr_screen.dart';
import 'jobs_screen.dart';
import 'limonadenstand_screen.dart';

/// Ort „Jobs“ auf dem Fleißstern (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP10): Die Kachel öffnet direkt die drei Jobs – Blumen
/// gießen, Roboter putzen, Pakete sortieren –, ein Ort, drei Spiele, kein
/// Zwischenschritt ([JobsScreen]).
class JobsOrt extends Place {
  const JobsOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`jobs`), im Spielstand
  /// (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_jobs`).
  static const String idWert = 'jobs';

  /// Bild-Dateien (tools/gen_welt5_bilder.dart): Gießkanne, Roboter und
  /// Paket der Kachel.
  static const String giesskanneBild = 'assets/images/giesskanne.png';
  static const String roboterBild = 'assets/images/roboter.png';
  static const String paketBild = 'assets/images/paket.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Jobs';

  @override
  String get unterzeile => 'Arbeiten bringen Lohn';

  /// Die drei Jobs als Bilder nebeneinander – ohne Lesen erkennbar, um was es
  /// geht („Gießen, putzen, sortieren“).
  @override
  Widget get pictogram => const Row(
    key: Key('jobs_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(JobsOrt.giesskanneBild, key: Key('jobs_giesskanne'), groesse: 88),
      SizedBox(width: AppSpacing.s8),
      _Bild(JobsOrt.roboterBild, key: Key('jobs_roboter'), groesse: 80),
      SizedBox(width: AppSpacing.s8),
      _Bild(JobsOrt.paketBild, key: Key('jobs_paket'), groesse: 64),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const JobsScreen();
}

/// Ort „Fleiß-Uhr“ auf dem Fleißstern (AP11 „Mehr Arbeit, mehr Lohn, einfache
/// Uhr“): Die Kachel öffnet direkt das Minispiel – Aufgabenkarten erledigen,
/// während die einfache Uhr läuft ([FleissUhrScreen]).
class FleissUhrOrt extends Place {
  const FleissUhrOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`fleissUhr`), im Spielstand
  /// (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_fleissUhr`).
  static const String idWert = 'fleissUhr';

  /// Bild-Datei der Kachel und der Uhr im Spiel (tools/gen_welt5_bilder.dart).
  static const String uhrBild = 'assets/images/uhr.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Fleiß-Uhr';

  @override
  String get unterzeile => 'Mehr Arbeit, mehr Lohn';

  /// Die Uhr neben einer Münze – ohne Lesen erkennbar: „Hier kostet Arbeit
  /// Zeit und bringt Lohn“.
  @override
  Widget get pictogram => const Row(
    key: Key('fleissUhr_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(FleissUhrOrt.uhrBild, key: Key('fleissUhr_uhr'), groesse: 96),
      SizedBox(width: AppSpacing.s8),
      GeldStueckWidget(key: Key('fleissUhr_muenze'), cent: 100, groesse: 56),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const FleissUhrScreen();
}

/// Ort „Limonadenstand“ auf dem Fleißstern (AP12 „Limonadenstand“): Die Kachel
/// öffnet direkt das Minispiel – Krüge kaufen, Preis festlegen, verkaufen
/// ([LimonadenstandScreen]). Bis AP11 war die Kachel noch zu (Schloss).
class LimonadenstandOrt extends Place {
  const LimonadenstandOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`limonadenstand`), im
  /// Spielstand (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_limonadenstand`).
  static const String idWert = 'limonadenstand';

  /// Bild-Dateien (tools/gen_welt5_bilder.dart): Krug und Becher der Kachel.
  static const String krugBild = 'assets/images/krug.png';
  static const String becherBild = 'assets/images/becher.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Limonadenstand';

  @override
  String get unterzeile => 'Limonade verkaufen';

  /// Krug und Becher – ohne Lesen erkennbar: „Hier gibt es Limonade zu
  /// verkaufen“ (die Bilder unterscheiden die Kachel von Jobs und Fleiß-Uhr,
  /// die ebenfalls eine Münze zeigt).
  @override
  Widget get pictogram => const Row(
    key: Key('limonadenstand_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(LimonadenstandOrt.krugBild, key: Key('limonadenstand_krug'), groesse: 96),
      SizedBox(width: AppSpacing.s8),
      _Bild(LimonadenstandOrt.becherBild, key: Key('limonadenstand_becher'), groesse: 72),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const LimonadenstandScreen();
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

/// Die drei Orte des Fleißsterns (Welt 5) in der Reihenfolge des
/// Welt-Katalogs: Jobs (AP10), Fleiß-Uhr (AP11) und Limonadenstand (AP12)
/// sind spielbar. Die Liste liegt in einer eigenen Datei, damit die Registry
/// sie ohne Kreis zwischen den Spiel-Dateien importiert
/// (`place_registry.dart`).
const List<Place> fleissSternOrte = [
  JobsOrt(),
  FleissUhrOrt(),
  LimonadenstandOrt(),
];
