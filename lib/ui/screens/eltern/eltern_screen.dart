import 'package:material_ui/material_ui.dart';

import '../../../core/services/service_scope.dart';
import '../../../core/services/sound.dart';
import '../../../core/services/speech.dart';
import '../../../core/state/game_state.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/alters_picker.dart';
import '../../widgets/scene_background.dart';

/// Eltern-Bereich (Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter
/// und Alter fehlt“, AP1 und AP2; Entwurf Abschnitt 4): die Seite hinter der
/// Erwachsenen-Sperre. Kopfzeile mit „Zurück“ (Textknopf, kehrt zur
/// Spielwelt zurück) und Titel „Für Eltern“; darunter eine zentrierte Karte
/// mit drei Zeilen: die Schalter „Töne“ und „Sprachausgabe“ (AP2) und die
/// Zeile „Alter des Kindes“ mit dem Alters-Picker – dieselben Alterswerte
/// wie die Pflichtabfrage ([AltersPicker], 6–10), das gespeicherte Alter
/// voreingestellt.
///
/// Alles wirkt sofort und wird beim Ändern gespeichert
/// ([GameState.setSoundAn], [GameState.setSpracheAn],
/// [GameState.alterSetzen]) – es gibt keinen Speichern-Knopf. Die Schalter
/// zeigen den Spielstand; ob ein Ton oder eine Ansage tatsächlich ausgegeben
/// wird, entscheidet der Schalter-Wrapper des Dienstes (`schaltbar.dart`),
/// nicht diese Seite – er gilt damit für jeden Aufruf in der App.
///
/// Das Alter lässt sich nur hier ändern – von der Spielwelt aus führt der
/// Knopf „Für Eltern“ über die Sperre auf diese Seite; der frühere
/// Charakterbogen des Kindes ist nicht mehr erreichbar.
///
/// Layout: Ab [hoeheKomfortabel] Höhe (Tablets) stehen die beiden
/// Schalterzeilen untereinander (56 dp je Zeile) mit Außen- und
/// Kartenabstand 16/24 dp. Auf dem flachen Phone im Querformat (Pixel 7 Pro
/// des Owners, 844×390 dp) reicht die Höhe dafür nicht – dort stehen die
/// beiden Schalterzeilen nebeneinander (48 dp hoch, Abstände 8/12 dp), damit
/// die Karte ohne Scrollen komplett im Bild bleibt.
class ElternScreen extends StatelessWidget {
  const ElternScreen({super.key, this.sound, this.sprache});

  /// Sound für den Tipp; `null` → aus dem ServiceScope.
  final SoundService? sound;

  /// Sprachausgabe: Beim Ausschalten des Schalters „Sprachausgabe“ endet
  /// eine laufende Ausgabe sofort; `null` → aus dem ServiceScope.
  final SpeechService? sprache;

  /// Testschlüssel des Screens.
  static const Key schluessel = Key('eltern_screen');

  /// Testschlüssel des „Zurück“-Knopfs.
  static const Key zurueckSchluessel = Key('eltern_zurueck');

  /// Testschlüssel der Einstellungskarte.
  static const Key kartenSchluessel = Key('eltern_karte');

  /// Testschlüssel des Schalters „Töne“ (am `Switch`).
  static const Key toeneSchluessel = Key('eltern_schalter_toene');

  /// Testschlüssel des Schalters „Sprachausgabe“ (am `Switch`).
  static const Key spracheSchluessel = Key('eltern_schalter_sprache');

  /// Vorsatz der Testschlüssel des Alters-Pickers (`eltern_alters_knopf_7`).
  static const String pickerPraefix = 'eltern_';

  /// Beschriftung der Alters-Zeile.
  static const String alterLabel = 'Alter des Kindes';

  /// Beschriftung des Ton-Schalters (Wortlaut des Issues).
  static const String toeneLabel = 'Töne';

  /// Beschriftung des Sprach-Schalters (Wortlaut des Issues).
  static const String spracheLabel = 'Sprachausgabe';

  /// Größte Breite der Karte (wie die Alters-Karte des Dialogs).
  static const double karteMaxBreite = 720;

  /// Höhe einer Schalterzeile im Normalmaß (Entwurf Abschnitt 5: 56 dp).
  static const double zeilenHoehe = AppTouch.comfort;

  /// Höhe der Alter-Überschrift (eine Zeile [AppText.karte]).
  static double get labelHoehe => AppText.karte.fontSize! * AppText.hoehe;

  /// Höhe innerhalb der Safe Area, ab der die Seite im Normalmaß passt:
  /// Außenabstand 16 oben und unten, Kopfzeile im Touch-Minimum 48, Abstand
  /// 16, Karte mit Innenabstand 24, zwei Schalterzeilen ([zeilenHoehe]),
  /// Abstand 16, Überschrift, Abstand 16, Alters-Picker – plus 8 dp Luft.
  /// Darunter (Phone im Querformat) baut die Seite das kompakte Layout.
  static double get hoeheKomfortabel =>
      2 * AppSpacing.s16 +
      AppTouch.min +
      AppSpacing.s16 +
      2 * AppSpacing.s24 +
      2 * zeilenHoehe +
      AppSpacing.s16 +
      labelHoehe +
      AppSpacing.s16 +
      AltersPicker.knopfGroesse +
      AppSpacing.s8;

  /// Baut die Seite bei dieser Höhe (innerhalb der Safe Area) kompakt?
  static bool istKompakt(double hoehe) => hoehe < hoeheKomfortabel;

  @override
  Widget build(BuildContext context) {
    final stand = ZustandScope.maybeOf(context);
    final dienste = ServiceScope.maybeOf(context);
    final sound = this.sound ?? dienste?.sound;
    final sprache = this.sprache ?? dienste?.sprache;
    return Scaffold(
      key: schluessel,
      body: SceneBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, mass) {
              final kompakt = istKompakt(mass.maxHeight);
              final abstandAussen = kompakt ? AppSpacing.s8 : AppSpacing.s16;
              final abstandKarte = kompakt ? AppSpacing.s12 : AppSpacing.s24;
              final zeile = kompakt ? AppTouch.min : zeilenHoehe;

              // Schalter „Töne“: Der Tipp speichert sofort; der Klick danach
              // ist nur beim Einschalten zu hören (der Wrapper liest den
              // neuen Wert je Aufruf) – so bestätigt der Ton die Wahl.
              final toene = _SchalterZeile(
                label: toeneLabel,
                schluessel: toeneSchluessel,
                wert: stand?.soundAn ?? true,
                hoehe: zeile,
                beimAendern: stand == null
                    ? null
                    : (an) {
                        stand.setSoundAn(an);
                        sound?.play(SoundEffekt.klick);
                      },
              );
              // Schalter „Sprachausgabe“: Beim Ausschalten endet eine laufende
              // Ausgabe sofort (stop bleibt wirksam), dann speichern.
              final spracheZeile = _SchalterZeile(
                label: spracheLabel,
                schluessel: spracheSchluessel,
                wert: stand?.spracheAn ?? true,
                hoehe: zeile,
                beimAendern: stand == null
                    ? null
                    : (an) {
                        if (!an) sprache?.stop();
                        stand.setSpracheAn(an);
                        sound?.play(SoundEffekt.klick);
                      },
              );

              return Padding(
                padding: EdgeInsets.all(abstandAussen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        TextButton(
                          key: zurueckSchluessel,
                          onPressed: () {
                            sound?.play(SoundEffekt.klick);
                            final nav = Navigator.of(context);
                            if (nav.canPop()) {
                              nav.pop();
                            } else {
                              nav.pushReplacementNamed(MrRoutes.welt);
                            }
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.text,
                            minimumSize: const Size(AppTouch.min, AppTouch.min),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s16,
                            ),
                            textStyle: AppText.fliessFett,
                          ),
                          child: const Text('Zurück'),
                        ),
                        const SizedBox(width: AppSpacing.s16),
                        const Expanded(
                          child: Text('Für Eltern', style: AppText.titel),
                        ),
                      ],
                    ),
                    SizedBox(height: abstandAussen),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: karteMaxBreite,
                          ),
                          child: DecoratedBox(
                            key: kartenSchluessel,
                            decoration: BoxDecoration(
                              color: AppColors.karte,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.karte),
                              ),
                              border: Border.all(color: AppColors.glassRand),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(abstandKarte),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (kompakt)
                                    Row(
                                      children: [
                                        Expanded(child: toene),
                                        const SizedBox(width: AppSpacing.s12),
                                        Expanded(child: spracheZeile),
                                      ],
                                    )
                                  else ...[
                                    toene,
                                    spracheZeile,
                                  ],
                                  SizedBox(
                                    height: kompakt
                                        ? AppSpacing.s12
                                        : AppSpacing.s16,
                                  ),
                                  const Text(
                                    alterLabel,
                                    style: AppText.karte,
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(
                                    height: kompakt
                                        ? AppSpacing.s8
                                        : AppSpacing.s16,
                                  ),
                                  Align(
                                    alignment: Alignment.center,
                                    child: AltersPicker(
                                      onGewaehlt: (alter) {
                                        sound?.play(SoundEffekt.klick);
                                        stand?.alterSetzen(alter);
                                      },
                                      gewaehlt: stand?.alter,
                                      schluesselPraefix: pickerPraefix,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Eine Schalterzeile: Beschriftung links in der normalen Textart, rechts
/// der Flutter-`Switch`. Die aktive Bahn trägt das rote Akzent-Token der App
/// ([AppColors.aktionText] – dieselbe Farbe wie die Zahl des gewählten
/// Alters im Picker darunter und die Schrift der Haupt-Buttons), der Daumen
/// darauf hell ([AppColors.text]; Kontrast auf der roten Bahn rund 4,4:1).
/// Ausgeschaltet: Bahn [AppColors.bahn], Daumen [AppColors.textGedaempft].
/// Die Zeile ist [hoehe] hoch (Normalmaß 56 dp, kompakt das Touch-Minimum
/// 48 dp).
class _SchalterZeile extends StatelessWidget {
  const _SchalterZeile({
    required this.label,
    required this.schluessel,
    required this.wert,
    required this.hoehe,
    this.beimAendern,
  });

  final String label;
  final Key schluessel;

  /// Steht der Schalter auf „an“? (aus dem Spielstand)
  final bool wert;

  final double hoehe;

  /// Wird mit dem neuen Wert aufgerufen; `null` → Schalter nicht bedienbar
  /// (kein Spielstand im Baum).
  final ValueChanged<bool>? beimAendern;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: hoehe,
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.fliess)),
          Switch(
            key: schluessel,
            value: wert,
            onChanged: beimAendern,
            activeThumbColor: AppColors.text,
            activeTrackColor: AppColors.aktionText,
            inactiveThumbColor: AppColors.textGedaempft,
            inactiveTrackColor: AppColors.bahn,
          ),
        ],
      ),
    );
  }
}
