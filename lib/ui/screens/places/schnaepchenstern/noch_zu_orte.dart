import 'package:material_ui/material_ui.dart';

import '../../../../core/registry/modules.dart';
import '../../../theme.dart';

/// Die beiden Orte des Schnäppchen-Sterns, deren Minispiele erst mit einem
/// späteren Paket kommen (Issue „Sechs neue Welten mit 18 Minispielen“:
/// „Große oder kleine Packung“ mit AP8, „Angebots-Detektiv“ mit AP9): Die
/// Kachel ist sichtbar – mit einem eigenen Bild, damit das Kind die drei
/// Orte ohne Lesen unterscheidet –, aber geschlossen ([Place.nochZu]):
/// Schloss und Abdunkelung, und Kosmo sagt beim Antippen, dass hier noch zu
/// ist. Mit ihrem Paket löst das spielbare Minispiel den Platzhalter ab
/// (gleiche ID, `placeRegistry.weltenOrtRegistrieren` ersetzt den Eintrag).
class PackungNochZuOrt extends Place {
  const PackungNochZuOrt();

  /// Stabile Orts-ID – Schlüssel im Welt-Katalog (`packung`).
  static const String idWert = 'packung';

  /// Bild-Dateien der Packungen (tools/gen_welt4_bilder.dart).
  static const String packungGrossBild = 'assets/images/packung_gross.png';
  static const String packungKleinBild = 'assets/images/packung_klein.png';

  @override
  String get id => idWert;

  @override
  String get name => 'Große oder kleine Packung';

  @override
  String get unterzeile => 'Wo bekommst du mehr?';

  /// Die große und die kleine Packung – ohne Lesen erkennbar, um was es
  /// geht („Welche Packung ist besser?“).
  @override
  Widget get pictogram => const Row(
    key: Key('packung_piktogramm'),
    mainAxisSize: MainAxisSize.min,
    children: [
      _Bild(PackungNochZuOrt.packungGrossBild, key: Key('packung_gross'), groesse: 96),
      SizedBox(width: AppSpacing.s4),
      _Bild(PackungNochZuOrt.packungKleinBild, key: Key('packung_klein'), groesse: 64),
    ],
  );

  @override
  bool get nochZu => true;

  @override
  Widget buildScreen(BuildContext context) => const SizedBox.shrink();
}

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
