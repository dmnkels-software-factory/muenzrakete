import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../theme.dart';

/// Der Ort des Schnäppchen-Sterns, dessen Minispiel erst mit einem späteren
/// Paket kommt (Issue „Sechs neue Welten mit 18 Minispielen“: „Angebots-
/// Detektiv“ mit AP9 – „Große oder kleine Packung“ ist seit AP8 spielbar,
/// `PackungOrt` in `packung_screen.dart`): Die Kachel ist sichtbar – mit
/// einem eigenen Bild, damit das Kind die drei Orte ohne Lesen unterscheidet
/// –, aber geschlossen ([Place.nochZu]): Schloss und Abdunkelung, und Kosmo
/// sagt beim Antippen, dass hier noch zu ist. Mit ihrem Paket löst das
/// spielbare Minispiel den Platzhalter ab (gleiche ID,
/// `placeRegistry.weltenOrtRegistrieren` ersetzt den Eintrag).
class AngebotsDetektivNochZuOrt extends Place {
  const AngebotsDetektivNochZuOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`angebotsDetektiv`).
  static const String idWert = 'angebotsDetektiv';

  /// Bild-Dateien der Kachel (tools/gen_welt4_bilder.dart).
  static const String lupeBild = 'assets/images/lupe.png';
  static const String prozentBild = 'assets/images/prozent.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Angebots-Detektiv';

  @override
  String get unterzeile => 'Ist das wirklich billiger?';

  /// Die Lupe über dem Prozent-Symbol – ohne Lesen erkennbar, um was es
  /// geht („Untersuche das Angebot!“).
  @override
  Widget get pictogram => const Row(
    key: Key('angebotsDetektiv_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(AngebotsDetektivNochZuOrt.lupeBild, key: Key('angebotsDetektiv_lupe'), groesse: 88),
      SizedBox(width: AppSpacing.s4),
      _Bild(AngebotsDetektivNochZuOrt.prozentBild, key: Key('angebotsDetektiv_prozent'), groesse: 64),
    ],
  );

  @override
  bool get nochZu => true;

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
