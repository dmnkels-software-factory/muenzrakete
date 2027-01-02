import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../theme.dart';
import '../../../widgets/coin.dart';
import '../../../widgets/sparschwein.dart';
import '../../../widgets/symbol_bild.dart';
import 'baeumchen_bank_screen.dart';
import 'leihen_screen.dart';

/// Ort „Bäumchen-Bank“ auf der Zinsinsel (Issue „Sechs neue Welten mit 18
/// Minispielen“, AP13): Die Kachel öffnet direkt das Minispiel – Geld in die
/// Erde legen, Tage vergehen lassen, Früchte als Zinsen ernten
/// ([BaeumchenBankScreen]).
class BaeumchenBankOrt extends Place {
  const BaeumchenBankOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`baeumchenBank`), im
  /// Spielstand (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_baeumchenBank`).
  static const String idWert = 'baeumchenBank';

  @override
  String get id => idWert;

  @override
  String get name => 'Bäumchen-Bank';

  @override
  String get unterzeile => 'Geld wachsen lassen';

  /// Das Bäumchen mit goldenen Früchten neben einer Münze – ohne Lesen
  /// erkennbar: „Hier bringt Geld Früchte“.
  @override
  Widget get pictogram => const Row(
    key: Key('baeumchenBank_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(
        BaeumchenBankScreen.baeumchenReifBild,
        key: Key('baeumchenBank_baum'),
        groesse: 120,
      ),
      SizedBox(width: AppSpacing.s8),
      GeldStueckWidget(
        key: Key('baeumchenBank_muenze'),
        cent: 100,
        groesse: 56,
      ),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const BaeumchenBankScreen();
}

/// Ort „Leihen kostet etwas“ auf der Zinsinsel (Issue „Sechs neue Welten mit
/// 18 Minispielen“, AP14): Die Kachel öffnet direkt das Minispiel – Kosmo
/// leiht Geld, das Kind gibt die Stücke und die rote Münze aus seinem
/// eigenen Beutel zurück ([LeihenScreen]). Die Hand mit den goldenen und der
/// roten Münze sagt ohne Lesen: „Hier bekommt und gibst du Geld – eine Münze
/// mehr“.
class LeihenOrt extends Place {
  const LeihenOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`leihen`), im Spielstand
  /// (`fortschritt`), in der Ort-Registry und in den Test-Keys
  /// (`ort_karte_leihen`).
  static const String idWert = 'leihen';

  /// Bild-Datei der Kachel (tools/gen_welt6_bilder.dart): die Hand mit dem
  /// Geld.
  static const String leihenBild = 'assets/images/leihen_hand.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Leihen kostet etwas';

  @override
  String get unterzeile => 'Geliehenes kommt teurer zurück';

  @override
  Widget get pictogram => const _Bild(
    LeihenOrt.leihenBild,
    key: Key('leihen_piktogramm'),
    groesse: 120,
  );

  @override
  Widget buildScreen(BuildContext context) => const LeihenScreen();
}

/// Ort „Erst sparen oder gleich leihen“ auf der Zinsinsel (AP15): bis das
/// Spiel kommt ist die Kachel noch zu (Schloss) – Sparschwein oder Münze mit
/// Kreispfeil, die Fragezeichen dazwischen sagen ohne Lesen: „Hier wirst du
/// wählen“.
class SparenOderLeihenOrt extends Place {
  const SparenOderLeihenOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`sparenOderLeihen`) und im
  /// Spielstand (`fortschritt`).
  static const String idWert = 'sparenOderLeihen';

  @override
  String get id => idWert;

  @override
  String get name => 'Erst sparen oder gleich leihen';

  @override
  String get unterzeile => 'Sparen oder leihen?';

  @override
  bool get nochZu => true;

  /// Bild-Datei der Kachel (tools/gen_welt6_bilder.dart): die Münze mit dem
  /// Kreispfeil – Geld geht weg und kommt zurück.
  static const String leihenBild = 'assets/images/leihen.png';

  @override
  Widget get pictogram => const Row(
    key: Key('sparenOderLeihen_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      Sparschwein(
        key: Key('sparenOderLeihen_schwein'),
        size: 72,
        mitMuenze: false,
      ),
      SizedBox(width: AppSpacing.s8),
      SymbolBild(Symbol.frage, key: Key('sparenOderLeihen_frage'), groesse: 48),
      SizedBox(width: AppSpacing.s8),
      _Bild(
        SparenOderLeihenOrt.leihenBild,
        key: Key('sparenOderLeihen_leihen'),
        groesse: 80,
      ),
    ],
  );

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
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

/// Die drei Orte der Zinsinsel (Welt 6) in der Reihenfolge des Welt-Katalogs:
/// Bäumchen-Bank (AP13) und Leihen kostet etwas (AP14) sind spielbar; Erst
/// sparen oder gleich leihen (AP15) ist noch zu. Die Liste liegt in einer
/// eigenen Datei, damit die Registry sie ohne Kreis zwischen den Spiel-Dateien
/// importiert (`place_registry.dart`).
const List<Place> zinsinselOrte = [
  BaeumchenBankOrt(),
  LeihenOrt(),
  SparenOderLeihenOrt(),
];
