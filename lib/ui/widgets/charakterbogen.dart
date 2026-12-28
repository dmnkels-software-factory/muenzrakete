import 'package:material_ui/material_ui.dart';

import '../../core/state/character.dart';
import '../../core/state/game_state.dart';
import '../../core/state/outfit.dart';
import '../theme.dart';
import 'alters_dialog.dart';
import 'character_view.dart';
import 'companion.dart';

/// Öffnet den [Charakterbogen] modal über der Spielwelt (Issue „Sechs neue
/// Welten …“, AP3, R6; Entwurf Abschnitt 4: „Rechts oben ein Kosmo-Knopf
/// öffnet den Charakterbogen mit dem Alter“).
///
/// Der Bogen ist der bekannte [AltersDialog] im Änder-Modus: Kosmo sagt
/// „Tippe dein neues Alter an.“ ([KosmoTexte.alterAendern], Text und
/// Sprachausgabe), das bisherige Alter ist hervorgehoben, und ein Kopf zeigt
/// die Figur des Kindes mit dem Alter als große Zahl. Die getippte Zahl
/// speichert [GameState.alterSetzen] sofort (lokal, überlebt den Neustart);
/// „Los geht's!“ schließt den Bogen und die Spielwelt ist wieder bedienbar.
///
/// Anders als die Pflichtabfrage ohne gespeichertes Alter lässt sich der
/// Bogen ohne Wahl schließen (Issue „Alters-Dialog: ohne Auswahl nicht
/// schließbar“): über den Schließen-Knopf der Karte
/// ([AltersDialog.schliessKnopf]), die Zurück-Geste oder einen Tipp neben die
/// Karte – das Alter bleibt dabei unverändert. Ein Kind, das den Knopf oben
/// rechts versehentlich antippt, muss so kein Alter wählen.
void zeigeCharakterbogen(BuildContext context, GameState stand) {
  showGeneralDialog<void>(
    context: context,
    // Ein Tipp neben die Karte schließt den Bogen – gefahrlos, weil das Alter
    // nur durch das Antippen einer Zahl geändert wird, nie durch Schließen.
    barrierDismissible: true,
    barrierColor: AppColors.scrim,
    barrierLabel: 'Dein Alter',
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondary) => Charakterbogen(stand: stand),
    transitionBuilder: (context, animation, secondary, child) {
      final weich = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(opacity: weich, child: child);
    },
  );
}

/// Charakterbogen (AP3): der [AltersDialog] im Änder-Modus über dem Kopf
/// aus Figur und Alter ([CharakterKopf]) – als abbrechbarer Dialog
/// (`abbrechbar: true`): Schließen-Knopf, Zurück-Geste und Tipp daneben
/// beenden ihn, ohne das Alter zu ändern.
class Charakterbogen extends StatelessWidget {
  const Charakterbogen({super.key, required this.stand});

  /// Vorsatz der Testschlüssel des Entwurfs im Charakterbogen (`cb_…`).
  static const String schluesselPraefix = 'cb_';

  /// Der Spielstand, dessen Alter geändert wird; [GameState.alterSetzen]
  /// speichert jeden Tipp sofort.
  final GameState stand;

  @override
  Widget build(BuildContext context) {
    final alter = stand.alter;
    return AltersDialog(
      // Ohne bisheriges Alter (regulär fragt es der Start ab) ist es die
      // bekannte Frage statt des Aufrufs zum Ändern.
      frage: alter == null ? KosmoTexte.alterFragen : KosmoTexte.alterAendern,
      gewaehlt: alter,
      onGewaehlt: stand.alterSetzen,
      // Testschlüssel des Entwurfs mit Vorsatz `cb_` (Issue „Alters-Dialog im
      // Querformat“, AP1): `cb_alters_karte`, `cb_kosmo_text`,
      // `cb_alters_knopf_6` …
      schluesselPraefix: schluesselPraefix,
      // Der Bogen ist die optionale Abfrage: schließbar ohne Wahl.
      abbrechbar: true,
      kopf: (wahl) => CharakterKopf(
        character: stand.character,
        outfits: stand.angezogeneOutfits,
        alter: wahl ?? stand.alter,
      ),
    );
  }
}

/// Kopf des Charakterbogens: die eigene Figur (mit angezogenen Outfits) und
/// daneben das Alter als große Zahl – das Kind sieht sich selbst und „seine“
/// Zahl, ohne lesen zu müssen. Die Zahl folgt jedem Tipp ([alter] ist die
/// gerade gewählte Zahl).
class CharakterKopf extends StatelessWidget {
  const CharakterKopf({
    super.key,
    required this.character,
    required this.outfits,
    required this.alter,
  });

  /// Der Charakter des Kindes; `null` → ohne Figur (nur die Zahl).
  final Character? character;

  /// Angezogene Outfit-Teile der Figur.
  final Set<OutfitTeil> outfits;

  /// Das gezeigte Alter (die gerade gewählte Zahl) oder `null`.
  final int? alter;

  /// Kantenlänge der Figur in dp.
  static const double figurGroesse = 96;

  /// Testschlüssel der großen Alters-Zahl.
  static const Key alterZahl = Key('charakterbogen_alter');

  /// Testschlüssel der Hülle der großen Alters-Zahl (Entwurf „Alters-Dialog
  /// im Querformat“, AP1: `alters_grosse_zahl` mit Vorsatz des Bogens).
  static const Key grosseZahlHuelle = Key(
    '${Charakterbogen.schluesselPraefix}alters_grosse_zahl',
  );

  @override
  Widget build(BuildContext context) {
    final character = this.character;
    // Die Karte liegt in einer modalen Route ohne Scaffold: Die transparente
    // Material-Fläche gibt den Texten ihren Vorfahren, sonst zeigte Flutter
    // den Fehlerstil (gelbe doppelte Unterstreichung).
    return Material(
      key: const Key('charakterbogen_kopf'),
      type: MaterialType.transparency,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (character != null)
            RepaintBoundary(
              child: CharacterView(
                key: const Key('charakterbogen_figur'),
                character: character,
                outfits: outfits,
                size: figurGroesse,
              ),
            ),
          if (character != null) const SizedBox(width: AppSpacing.s16),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dein Alter',
                style: AppText.hinweis.copyWith(color: AppColors.textGedaempft),
              ),
              KeyedSubtree(
                key: grosseZahlHuelle,
                child: Text(
                  alter == null ? '–' : '$alter',
                  key: alterZahl,
                  style: AppText.display,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
