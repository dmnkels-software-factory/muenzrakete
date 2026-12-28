import 'package:material_ui/material_ui.dart';

import '../../../core/registry/modules.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/back_circle_button.dart';
import '../../widgets/companion_flaeche.dart';
import '../../widgets/spiel_geruest.dart';
import '../../widgets/symbol_bild.dart';

/// Gemeinsamer Rahmen aller Ort-Screens (AP3; erweitert in UI-Überholung 2,
/// Teil 3 – AP3 um [SpielGeruest] für Phone-Quer-Höhen).
///
/// Alles im regulären Flex-Fluss über [SpielGeruest], kein `Stack`-Overlay:
///
/// - **Tablet (verfügbare Höhe ≥ 480 dp):** unverändertes Tablet-Layout –
///   96×96-dp-Haus-Button oben, darunter `Flex` mit Inhaltsbereich (`ort_inhalt`,
///   Szene + Aktionskarte) und reservierter Kosmo-Fläche (`companion_flaeche`,
///   Seitenpalte quer / Fußzeile hoch).
/// - **Phone-Quer (verfügbare Höhe < 480 dp):** `SafeArea → Column[spiel-kopf
///   (56 dp, Zurück-Kreis + Ortsname), Expanded(ort_inhalt: Szene links,
///   Startkarte rechts), fusszeile (64 dp: Rakete + Hinweis-Leiste)]` – ohne
///   Überlappung, ohne Abschneiden und ohne Scrollen.
class OrtRahmen extends StatelessWidget {
  const OrtRahmen({
    super.key,
    required this.ort,
    required this.szene,
    this.kosmoText = 'Schau dich ruhig um!',
    this.aktion,
  });

  final Place ort;
  final Widget szene;

  /// Kosmos Hinweis beim Betreten des Orts.
  final String kosmoText;

  /// optionale Aktion unter bzw. neben der Szene – z. B. die Startkarte des
  /// Minispiels des Orts (AP5 ff.).
  final Widget? aktion;

  Future<void> _zurueckZurUebersicht(BuildContext context) async {
    final nav = Navigator.of(context);
    if (!await nav.maybePop()) {
      await nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpielGeruest(
      key: Key('ort_screen_${ort.id}'),
      kopf: _OrtKopf(
        name: ort.name,
        zurueck: () => _zurueckZurUebersicht(context),
      ),
      inhalt: Center(
        key: const Key('ort_inhalt'),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(fit: BoxFit.scaleDown, child: szene),
            ),
            if (aktion != null) ...[
              const SizedBox(width: AppSpacing.s16),
              aktion!,
            ],
          ],
        ),
      ),
      fusszeile: SpielGeruestFusszeile(kosmoText: kosmoText),
      tabletMittelteil: (context, mass) {
        // Die Variante folgt aus den Maßen des Bereichs unter der Kopfzeile –
        // wie im Widget-Test (deterministisch).
        final layout = companionLayoutFuer(
          breite: mass.maxWidth,
          hoehe: mass.maxHeight,
        );
        final seitenpalte = layout == CompanionLayout.seitenpalte;
        final inhalt = Expanded(
          key: const Key('ort_inhalt'),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: szene),
                ),
                if (aktion != null) ...[
                  const SizedBox(height: AppSpacing.s12),
                  aktion!,
                ],
              ],
            ),
          ),
        );
        // Kosmo bekommt seine Fläche vom Rahmen: Breite in der Palte, Höhe in
        // der Fußzeile – fest, unabhängig vom Text. Der Elternknoten bleibt ein
        // Flex mit festen Keys, damit ein Drehen des Tablets nichts neu ordnet.
        final kosmo = SizedBox(
          key: const Key('companion_flaeche'),
          width: seitenpalte ? companionPaltenBreite : null,
          height: seitenpalte ? null : companionFusszeilenHoehe(layout),
          child: CompanionFlaeche(text: kosmoText, layout: layout),
        );
        const abstand = SizedBox(
          key: Key('companion_abstand'),
          width: AppSpacing.s12,
          height: AppSpacing.s12,
        );
        return Flex(
          direction: seitenpalte ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: seitenpalte
              ? [kosmo, abstand, inhalt]
              : [inhalt, abstand, kosmo],
        );
      },
    );
  }
}

/// Kopfzeile des Orts: auf Tablets der bisherige 96×96-dp-Haus-Button (pixel-
/// gleich zu den Tablet-Goldens), im kompakten Phone-Querformat eine 56-dp-
/// Kopfzeile (`spiel-kopf`) mit Zurück-Kreis und Ortsname.
class _OrtKopf extends StatelessWidget {
  const _OrtKopf({required this.name, required this.zurueck});

  final String name;
  final VoidCallback zurueck;

  @override
  Widget build(BuildContext context) {
    if (SpielGeruest.istKompakt(context)) {
      return ConstrainedBox(
        key: const Key('spiel-kopf'),
        constraints: const BoxConstraints(minHeight: spielGeruestKopfHoehe),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            BackCircleButton(
              key: const Key('ort_zurueck_button'),
              symbol: Symbol.haus,
              semantischesLabel: 'Zurück zur Spielwelt',
              onTap: zurueck,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                name,
                style: AppText.kopfTitelKompakt,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Zurück zur Spielwelt',
          child: IconButton(
            key: const Key('ort_zurueck_button'),
            onPressed: zurueck,
            icon: const SymbolBild(Symbol.haus, groesse: 46),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.karte,
              foregroundColor: Colors.white,
              side: const BorderSide(color: AppColors.glassRand),
              minimumSize: MRFormen.buttonGroesse,
              fixedSize: MRFormen.buttonGroesse,
            ),
          ),
        ),
      ],
    );
  }
}
