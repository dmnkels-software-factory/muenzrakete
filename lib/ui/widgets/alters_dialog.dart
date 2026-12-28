import 'package:material_ui/material_ui.dart';

import '../../core/services/service_scope.dart';
import '../../core/services/sound.dart';
import '../../core/services/speech.dart';
import '../theme.dart';
import 'alters_picker.dart';
import 'companion.dart';
import 'dialog_karte.dart';
import 'symbol_bild.dart';

/// Größte Breite der Alters-Karte (wie der Minispiel-Rahmen), damit die
/// Kosmo-Leiste und der Picker auf dem Tablet nicht über den ganzen Bildschirm
/// auseinanderlaufen.
const BoxConstraints _kartenBreite = BoxConstraints(maxWidth: 720);

/// Abstand der Karte zum Safe-Area-Rand in dp (Entwurf „Alters-Dialog im
/// Querformat“, AP1: Außenrahmen 16).
const double _aussenAbstand = AppSpacing.s16;

/// Innenabstand der Karte in dp (Entwurf: 24).
const double _innenAbstand = AppSpacing.s24;

/// Innenabstand der Karte in dp, wenn die Höhe knapp wird (Entwurf, Risiko:
/// „als erster Hebel der Karten-Innenabstand von 24 auf 16 reduziert – nie
/// die Schriften“).
const double _innenAbstandEng = AppSpacing.s16;

/// Abstand zwischen Kopf und Kosmo-Leiste in dp (Entwurf: Text→Kopf 24).
const double _abstandKopf = AppSpacing.s24;

/// Abstand zwischen Kosmo-Leiste und Zahlenreihe in dp (Entwurf: Kopf→Knöpfe 32).
const double _abstandPicker = AppSpacing.s32;

/// Abstand zwischen Zahlenreihe und „Los geht's!“ in dp.
const double _abstandWeiter = AppSpacing.s24;

/// Abstand zwischen den Blöcken bei knapper Höhe (Phone im Querformat) in dp.
const double _abstandEng = AppSpacing.s12;

/// Höhe der Kosmo-Figur (und Mindesthöhe ihrer Sprechblase) in dp – der
/// Standard von [Companion.size]; die Schrift des Kosmo-Texts bleibt davon
/// unberührt.
const double _kosmoGroesse = 104;

/// Höhe der Kosmo-Figur bei knapper Höhe (Phone im Querformat): die Blase
/// wird flacher (`kompakt: true`), Textgröße (`kosmoBlasenStil`) bleibt
/// unverändert.
const double _kosmoGroesseEng = 64;

/// Rechenwert für die Höhe des Kopfblocks (Figur im [CharakterKopf]-Format,
/// 96 dp) – nur für die Entscheidung, ob die Höhe knapp wird.
const double _kopfHoehe = 96;

/// Rechenwert für die Höhe von „Los geht's!“ (56 dp Mindesthöhe des Themes
/// plus Innenabstand um das 36-dp-Symbol).
const double _weiterHoehe = 60;

/// Öffnet den [AltersDialog] modal über den aktuellen Screen und liefert das
/// gewählte Alter – oder `null`, wenn die Route ohne Wahl geschlossen wird
/// (passiert regulär nicht: Der Dialog lässt sich nicht wegklicken).
///
/// Aufruf: Charaktererstellung, einmalige Abfrage bei alten Spielständen ohne
/// Alter (AP2) und das spätere Ändern (AP3, mit [gewaehlt] als Vorbelegung).
/// Der Aufrufer speichert das Ergebnis über `GameState.alterSetzen`.
///
/// [onGewaehlt] wird – wie beim [AltersDialog] – schon beim Antippen der Zahl
/// aufgerufen (z. B. `GameState.alterSetzen`), damit das Alter sofort
/// gespeichert ist.
///
/// [frage] ist Kosmos Auftakt (Standard: [KosmoTexte.alterFragen]); der
/// Charakterbogen (AP3) sagt [KosmoTexte.alterAendern]. [kopf] stellt einen
/// optionalen Kopf über Kosmo (siehe [AltersDialog.kopf]).
Future<int?> zeigeAltersDialog(
  BuildContext context, {
  int? gewaehlt,
  ValueChanged<int>? onGewaehlt,
  String frage = KosmoTexte.alterFragen,
  Widget Function(int? wahl)? kopf,
}) {
  return showGeneralDialog<int>(
    context: context,
    // Ohne Wahl geht es nicht weiter: kein Wegklicken neben der Karte.
    barrierDismissible: false,
    barrierColor: AppColors.scrim,
    barrierLabel: 'Alter wählen',
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondary) => AltersDialog(
      gewaehlt: gewaehlt,
      onGewaehlt: onGewaehlt,
      frage: frage,
      kopf: kopf,
    ),
    transitionBuilder: (context, animation, secondary, child) {
      final weich = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(opacity: weich, child: child);
    },
  );
}

/// Alters-Dialog (Issue „Sechs neue Welten …“, AP2, R6; Entwurf Abschnitt 4
/// „Alter wählen“): Kosmo fragt „Wie alt bist du?“ – als Sprechblase **und**
/// per Sprachausgabe (das Kind muss nicht lesen können) –, darunter der
/// [AltersPicker] mit den fünf Zahlenknöpfen. Erst die Zahl, dann „Los
/// geht's!“: Ohne Wahl gibt es keinen Weiter-Knopf, die Karte lässt sich
/// nicht wegklicken (barrierDismissible fals) und die Zurück-Taste schließt
/// sie nicht ([PopScope]).
///
/// Nach der Wahl liest Kosmo die Bestätigung vor („Du bist 7. Ich passe die
/// Spiele für dich an.“) und die Zahl bleibt hervorgehoben; der Weiter-Knopf
/// beendet den Dialog mit dem gewählten Alter. [onGewaehlt] wird schon beim
/// Antippen der Zahl aufgerufen, damit das Alter sofort gespeichert ist,
/// auch wenn die App vor „Los geht's!“ geschlossen wird.
///
/// Derselbe Dialog ändert das Alter später (AP3, `Charakterbogen`): Mit
/// [frage] ruft Kosmo zum Ändern auf, [kopf] zeigt die Figur und das Alter,
/// und [gewaehlt] hebt das bisherige Alter hervor.
///
/// Layout (Issue „Alters-Dialog im Querformat“, AP1): Die Karte steht
/// vertikal und horizontal mittig im verfügbaren Bereich (gleicher Freiraum
/// oben und unten) und wächst intrinsisch mit ihrem Inhalt bis zur
/// verfügbaren Höhe. Auf Tablets und im Hochformat gelten die Abstände des
/// Entwurfs (Außenrahmen 16, Innenabstand 24, Kopf→Kosmo 24, Kosmo→Knöpfe 32,
/// Knopflücke 12). Reicht die Höhe dafür nicht aus (Phone im Querformat mit
/// Safe Area, auch nach der Wahl mit „Los geht's!“), weichen zuerst
/// Innenabstand (24 → 16), Lücken und Anordnung (Kopf neben Kosmo in einer
/// kompakten Reihe) – nie die Schriften (Kosmo-Text, große Zahlen) und nie
/// die Trefffläche der Knöpfe. So liegen alle fünf Zahlenknöpfe in jedem
/// Format vollständig in der Karte, ohne Scrollen.
class AltersDialog extends StatefulWidget {
  const AltersDialog({
    super.key,
    this.gewaehlt,
    this.sprache,
    this.sound,
    this.onGewaehlt,
    this.beiFertig,
    this.frage = KosmoTexte.alterFragen,
    this.kopf,
    this.schluesselPraefix = '',
  });

  /// Bisheriges Alter (hervorgehoben, ohne Weiter-Knopf) oder `null`.
  final int? gewaehlt;

  /// Sprachausgabe; `null` → aus dem [ServiceScope] (Produktiv-Code und
  /// Abnahmetests).
  final SpeechService? sprache;

  /// Sound für den Klick; `null` → aus dem [ServiceScope].
  final SoundService? sound;

  /// Wird sofort mit dem angetippten Alter aufgerufen (optional).
  final ValueChanged<int>? onGewaehlt;

  /// Statt den Dialog zu schließen: „Los geht's!“ ruft [beiFertig] mit dem
  /// gewählten Alter (z. B. weiter navigieren, wenn der Dialog ein ganzer
  /// Screen ist). `null` → Dialog wird mit dem Alter geschlossen.
  final ValueChanged<int>? beiFertig;

  /// Kosmos Auftakt in der Sprechblase (Text **und** Sprachausgabe), solange
  /// noch keine Zahl getippt ist. Standard ist die Frage „Wie alt bist du?“
  /// ([KosmoTexte.alterFragen]); der Charakterbogen (AP3) ruft zum Ändern auf
  /// ([KosmoTexte.alterAendern]).
  final String frage;

  /// Optionaler Kopf über Kosmo (AP3: der Charakterbogen zeigt hier die Figur
  /// und das Alter): erhält das gerade gewählte Alter (die getippte Zahl oder
  /// die Vorbelegung [gewaehlt]) und baut daraus seinen Inhalt – die große
  /// Zahl im Kopf folgt so jedem Tipp. `null` → kein Kopf.
  final Widget Function(int? wahl)? kopf;

  /// Vorsatz der Testschlüssel des Entwurfs (`alters_karte`, `kosmo_text`,
  /// `alters_knopf_6` …); der Charakterbogen stellt ihm `cb_` voran. Die
  /// bisherigen Schlüssel (`alter_karte`, `alter_button_<alter>`,
  /// `alter_weiter`) bleiben unverändert.
  final String schluesselPraefix;

  /// Testschlüssel des Weiter-Knopfs.
  static const Key weiterKnopf = Key('alter_weiter');

  /// Testschlüssel der Karten-Hülle (`<praefix>alters_karte`).
  static Key kartenSchluessel([String praefix = '']) =>
      Key('${praefix}alters_karte');

  /// Testschlüssel der Kosmo-Leiste (`<praefix>kosmo_text`).
  static Key kosmoSchluessel([String praefix = '']) =>
      Key('${praefix}kosmo_text');

  /// Höhe, die der Inhalt in der Karte braucht (ohne den Außenabstand):
  /// Innenabstand, Kosmo-Leiste, optional Kopf und „Los geht's!“, die
  /// Zahlenreihe und die Abstände dazwischen. Rechenwert für die Entscheidung,
  /// ob die Höhe knapp wird ([_innenAbstand], [_kosmoGroesse] als Parameter).
  static double benoetigteHoehe({
    required bool mitKopf,
    required bool mitWeiter,
    required double innen,
    required double kosmo,
  }) =>
      2 * innen +
      kosmo +
      (mitKopf ? _kopfHoehe + _abstandKopf : 0) +
      _abstandPicker +
      AltersPicker.knopfGroesse +
      (mitWeiter ? _abstandWeiter + _weiterHoehe : 0);

  @override
  State<AltersDialog> createState() => _AltersDialogState();
}

class _AltersDialogState extends State<AltersDialog> {
  /// Die in diesem Dialog getroffene Wahl (noch nicht bestätigt).
  int? _wahl;

  SoundService? get _sound =>
      widget.sound ?? ServiceScope.maybeOf(context)?.sound;

  void _waehlen(int alter) {
    _sound?.play(SoundEffekt.klick);
    widget.onGewaehlt?.call(alter);
    setState(() => _wahl = alter);
  }

  void _weiter(int alter) {
    _sound?.play(SoundEffekt.klick);
    final beiFertig = widget.beiFertig;
    if (beiFertig != null) {
      beiFertig(alter);
      return;
    }
    Navigator.of(context).pop(alter);
  }

  @override
  Widget build(BuildContext context) {
    final wahl = _wahl ?? widget.gewaehlt;
    final bestaetigt = _wahl != null;
    final praefix = widget.schluesselPraefix;
    return PopScope(
      canPop: false,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(_aussenAbstand),
            child: LayoutBuilder(
              builder: (context, mass) {
                // Maßstab ist der volle Zustand (mit „Los geht's!“), damit
                // die Karte beim Antippen einer Zahl nicht die Anordnung
                // wechselt. Auf allen Tablet- und Hochformat-Größen reicht
                // die Höhe für den vollen Entwurfsaufbau; nur bei knapper
                // Höhe (Phone im Querformat mit Safe Area) schaltet die
                // Karte auf engere Abstände und Kopf neben Kosmo um.
                final eng =
                    mass.hasBoundedHeight &&
                    mass.maxHeight <
                        AltersDialog.benoetigteHoehe(
                          mitKopf: widget.kopf != null,
                          mitWeiter: true,
                          innen: _innenAbstand,
                          kosmo: _kosmoGroesse,
                        );
                final innen = eng ? _innenAbstandEng : _innenAbstand;
                // Nur bei begrenzter Höhe dürfen die Lücken nachgeben
                // (Flexible braucht eine begrenzte Spaltenhöhe).
                final luecke = mass.hasBoundedHeight
                    ? _lueckeBegrenzt
                    : _lueckeUnbegrenzt;
                final verfuegbar = mass.hasBoundedHeight
                    ? mass.maxHeight
                    : double.infinity;
                final kosmo = KeyedSubtree(
                  key: AltersDialog.kosmoSchluessel(praefix),
                  child: Companion(
                    text: bestaetigt
                        ? KosmoTexte.alterBestaetigt(wahl!)
                        : widget.frage,
                    sprache: widget.sprache,
                    size: eng ? _kosmoGroesseEng : _kosmoGroesse,
                    kompakt: eng,
                  ),
                );
                return ConstrainedBox(
                  constraints: _kartenBreite.copyWith(maxHeight: verfuegbar),
                  child: KeyedSubtree(
                    key: AltersDialog.kartenSchluessel(praefix),
                    child: DialogKarte(
                      key: const Key('alter_karte'),
                      child: Padding(
                        padding: EdgeInsets.all(innen),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.kopf != null && eng)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  widget.kopf!(wahl),
                                  const SizedBox(width: AppSpacing.s16),
                                  Expanded(child: kosmo),
                                ],
                              )
                            else ...[
                              if (widget.kopf != null) ...[
                                widget.kopf!(wahl),
                                luecke(_abstandKopf),
                              ],
                              kosmo,
                            ],
                            luecke(eng ? _abstandEng : _abstandPicker),
                            AltersPicker(
                              onGewaehlt: _waehlen,
                              gewaehlt: wahl,
                              schluesselPraefix: praefix,
                            ),
                            if (bestaetigt) ...[
                              luecke(eng ? _abstandEng : _abstandWeiter),
                              ElevatedButton.icon(
                                key: AltersDialog.weiterKnopf,
                                onPressed: () => _weiter(wahl!),
                                icon: const SymbolBild(
                                  Symbol.rakete,
                                  groesse: 36,
                                ),
                                label: const Text('Los geht\'s!'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Bau einer Lücke zwischen zwei Blöcken der Karte.
typedef _Luecke = Widget Function(double hoehe);

/// Abstand zwischen zwei Blöcken der Karte: normal [hoehe] dp. Reicht die
/// Höhe der Karte nicht für alle Blöcke, weicht der Abstand zuerst nach
/// (anteilig mit den anderen Lücken, bis 0) – Schriftgrößen und Knöpfe
/// bleiben unverändert. Das Nachgeben braucht eine Spalte mit begrenzter
/// Höhe ([_nachgiebigeLuecke]); ohne begrenzte Höhe bleibt der Abstand starr
/// ([_starreLuecke]).
Widget _nachgiebigeLuecke(double hoehe) => Flexible(
  // Anteilig: eine 32er-Lücke gibt im selben Verhältnis nach wie eine
  // 24er-Lücke.
  flex: hoehe.round(),
  fit: FlexFit.loose,
  child: SizedBox(height: hoehe),
);

/// Lücke ohne Nachgeben (unbegrenzte Höhe).
Widget _starreLuecke(double hoehe) => SizedBox(height: hoehe);

const _Luecke _lueckeBegrenzt = _nachgiebigeLuecke;
const _Luecke _lueckeUnbegrenzt = _starreLuecke;
