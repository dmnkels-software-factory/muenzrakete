import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../../core/state/game_state.dart';
import '../theme.dart';
import 'coin_chip.dart';
import 'symbol_bild.dart';

/// HUD der Spielwelt (AP8, AK27): Sterne, Level, XP-Fortschritt und
/// Taschengeld sind **jederzeit** in der Spielwelt ablesbar.
///
/// Das Widget liest den [GameState] selbst über den [ZustandScope] und baut
/// mit jedem Fortschritt neu auf (InheritedNotifier). Alles ist Piktogramm
/// plus Zahl – Stern, Level-Kreis, Balken, Münze – damit Kinder ohne
/// Lesekenntnisse ihren Fortschritt sehen. Gestaltung ausschließlich aus dem
/// zentralen Design-System ([AppColors], [AppText], …).
///
/// Aufbau des Fortschritts-Chips (UI-Überholung 2, Teil 2 – AP8, Entwurf
/// `02_welt_*`): Level-Kreis mit der Level-Zahl, rechts daneben eine Spalte
/// aus Textzeile („Level 2 · 20/100 XP“) und Balken – lesbar nebeneinander
/// statt gequetscht. Alle HUD-Texte haben dieselbe Schrift ([AppText.fliessFett]).
///
/// Die drei Chips (Sterne, Fortschritt, Geld) sind getrennte Blöcke mit einem
/// festen Zwischenraum von [AppSpacing.s12] (Kriterium 5) – auch mit breiten
/// Werten („Level 13 · 95/100 XP“, „456“, „123,45 €“). Wird der Platz in der
/// Kopfzeile knapp, bricht die Leiste in eine zweite Zeile um ([Wrap]); der
/// Zwischenraum und die 18-dp-Schrift bleiben dabei unverändert – nichts wird
/// wie früher über eine `FittedBox` pauschal verkleinert.
class HudBar extends StatelessWidget {
  const HudBar({super.key, this.kompakt = false});

  /// Kompakte einzeilige Darstellung für die 56-dp-Kopfzeile im
  /// Phone-Querformat (UI-Überholung 2, Teil 3 – AP3); `false` behält die
  /// Tablet-Darstellung unverändert bei.
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    final sterne = stand?.sterne ?? 0;
    final level = stand?.level ?? 1;
    final taschengeld = stand?.taschengeldCent ?? 0;
    final xpImLevel = (stand?.xp ?? 0) % GameState.xpJeLevel;
    final textStil = kompakt
        ? AppText.hinweis.copyWith(fontWeight: FontWeight.w700)
        : AppText.fliessFett;
    final chipPadding = kompakt
        ? const EdgeInsets.symmetric(
            horizontal: AppSpacing.s8,
            vertical: AppSpacing.s4 / 2,
          )
        : const EdgeInsets.symmetric(
            horizontal: AppSpacing.s8,
            vertical: AppSpacing.s4,
          );
    final luecke = kompakt ? AppSpacing.s8 : AppSpacing.s12;

    return DecoratedBox(
      key: const Key('hud'),
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.button)),
        border: Border.all(color: AppColors.glassRand),
      ),
      child: Padding(
        padding: kompakt
            ? const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8,
                vertical: AppSpacing.s4,
              )
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s8,
              ),
        child: ConstrainedBox(
          // Hält das HUD kompakt, damit es in der Kopfzeile neben
          // Zurück-Button und Charakter-Mini Platz findet.
          constraints: const BoxConstraints(maxWidth: 640),
          // Fester Zwischenraum zwischen den drei Chips (12 dp, Kriterium 5);
          // `spacing` skaliert nie mit. Reicht die Breite nicht, legt `Wrap`
          // den Geld-Chip unter die anderen, statt Zwischenraum oder Schrift
          // zu schrumpfen. Das `Wrap` ist bei lockerem Platz so breit wie
          // seine Inhalte in einer Zeile.
          child: Wrap(
            spacing: luecke,
            // Auch der Zeilenabstand nach einem Umbruch hält die 12-dp-Regel.
            runSpacing: luecke,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip(
                key: 'hud_sterne',
                icon: SymbolBild(Symbol.stern, groesse: kompakt ? 20 : 30),
                text: '$sterne',
                textKey: 'hud_sterne_zahl',
                textStil: textStil,
                padding: chipPadding,
              ),
              _fortschrittsChip(
                level: level,
                xpImLevel: xpImLevel,
                textStil: textStil,
                padding: chipPadding,
              ),
              Container(
                key: const Key('hud_geld'),
                padding: chipPadding,
                decoration: const BoxDecoration(
                  color: AppColors.karte,
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.chip),
                  ),
                ),
                child: CoinChip(
                  betrag: Geld.anzeigen(taschengeld),
                  schluessel: const Key('hud_geld_text'),
                  // Einheitliche HUD-Schrift für alle Texte (AP8): auch
                  // der Betrag steht in [AppText.fliessFett] (bzw. 14 sp
                  // im kompakten Phone-Querformat).
                  groesse: textStil.fontSize!,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ein Ablese-Chip: Piktogramm daneben die Zahl/der Betrag.
  Widget _chip({
    required String key,
    required Widget icon,
    required String text,
    required String textKey,
    required TextStyle textStil,
    required EdgeInsetsGeometry padding,
  }) {
    return Container(
      key: Key(key),
      padding: padding,
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: AppSpacing.s4),
          Text(key: Key(textKey), text, style: textStil),
        ],
      ),
    );
  }

  /// Fortschritts-Chip: Level-Kreis, rechts daneben Textzeile und Balken
  /// (Entwurf `02_welt_*`). Der Balken ist ohne Lesen als wachsender
  /// Fortschritt verstehbar; die Texte tragen dieselbe Schrift wie die
  /// übrigen HUD-Texte. Der Balken füllt exakt die Breite der Textzeile.
  Widget _fortschrittsChip({
    required int level,
    required int xpImLevel,
    required TextStyle textStil,
    required EdgeInsetsGeometry padding,
  }) {
    final fortschritt = xpImLevel / GameState.xpJeLevel;
    final balkenHoehe = kompakt ? 8.0 : _balkenHoehe;
    final balkenAbstand = kompakt ? 2.0 : AppSpacing.s4;
    return Container(
      key: const Key('hud_xp'),
      padding: padding,
      decoration: const BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LevelKreis(level: level, kompakt: kompakt),
          SizedBox(width: kompakt ? AppSpacing.s4 : AppSpacing.s8),
          // Textzeile und Balken: Die Textzeile gibt die Breite vor, der
          // Balken liegt als positioniertes Kind unten im Stapel und füllt
          // genau diese Breite (kein IntrinsicWidth – das HUD liegt in einem
          // FittedBox mit unbeschränkter Breite, dort wäre die intrinsische
          // Breite des Balkens unendlich).
          Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        key: const Key('hud_level_zahl'),
                        'Level $level',
                        style: textStil,
                      ),
                      const SizedBox(width: AppSpacing.s4),
                      Text(
                        '·',
                        key: const Key('hud_xp_trenner'),
                        style: textStil,
                      ),
                      const SizedBox(width: AppSpacing.s4),
                      Text(
                        key: const Key('hud_xp_text'),
                        '$xpImLevel/${GameState.xpJeLevel} XP',
                        style: textStil,
                      ),
                    ],
                  ),
                  SizedBox(height: balkenAbstand + balkenHoehe),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: balkenHoehe,
                child: ClipRRect(
                  key: const Key('hud_xp_balken'),
                  borderRadius: BorderRadius.circular(AppRadius.balken),
                  child: Stack(
                    children: [
                      Container(color: AppColors.bahn),
                      FractionallySizedBox(
                        widthFactor: fortschritt,
                        child: Container(color: AppColors.primaerHell),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Höhe des XP-Balkens in dp.
  static const double _balkenHoehe = 12;
}

/// Der Level-Kreis des Fortschritts-Chips: runde Fläche in [AppColors.primaerHell]
/// mit der Level-Zahl darin (Entwurf `02_welt_*`) – das Piktogramm zum Level,
/// damit Kinder die Zahl auch ohne das Wort „Level“ zuordnen.
class _LevelKreis extends StatelessWidget {
  const _LevelKreis({required this.level, this.kompakt = false});

  final int level;
  final bool kompakt;

  /// Durchmesser in dp: so hoch wie die Spalte aus Textzeile und Balken.
  static const double durchmesser = 40;

  @override
  Widget build(BuildContext context) {
    final groesse = kompakt ? 28.0 : durchmesser;
    return Container(
      key: const Key('hud_level_kreis'),
      width: groesse,
      height: groesse,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primaerHell,
        shape: BoxShape.circle,
      ),
      child: Text(
        key: const Key('hud_level_kreis_zahl'),
        '$level',
        style: (kompakt
                ? AppText.hinweis.copyWith(fontWeight: FontWeight.w700)
                : AppText.fliessFett)
            .copyWith(color: AppColors.primaerTextDunkel),
      ),
    );
  }
}
