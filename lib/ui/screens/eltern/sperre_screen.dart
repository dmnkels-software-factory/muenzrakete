import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/services/service_scope.dart';
import '../../../core/services/sound.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/scene_background.dart';
import 'ziffernfeld.dart';

/// Erwachsenen-Sperre vor dem Eltern-Bereich (Issue „Eltern-Bereich mit
/// Erwachsenen-Sperre, Ton-Schalter und Alter fehlt“, AP1; Entwurf
/// Abschnitt 4): Rechenaufgabe a × b mit Ziffernfeld. Beide Faktoren würfelt
/// [zieheAufgabe] aus 12–19, verschieden ([SperreAufgabe]) – für Kinder der
/// Zielgruppe (6–10) nicht ohne Weiteres lösbar, für Erwachsene eine
/// Fingerübung. Die Aufgabe wird **nicht** vorgelesen (keine Sprachausgabe);
/// Tastentipps spielen den kurzen Klick-Sound.
///
/// Ablauf: „Zurück“ (Textknopf) schließt die Sperre zur Spielwelt. Die
/// richtige Lösung ersetzt die Sperre durch die Eltern-Seite
/// ([MrRoutes.elternBereich]), damit „Zurück“ dort nicht erneut auf die
/// Sperre führt. Eine falsche Lösung öffnet nichts: Der Fehlerzähler steigt,
/// es kommt eine neue Aufgabe, die Eingabe ist leer und ein Hinweis nennt
/// die restlichen Versuche („Das stimmt nicht. Noch 2 Versuche.“ / „Noch
/// 1 Versuch.“); dabei blendet der Hinweis in 200 ms ein und die Eingabezeile
/// schüttelt einmal (300 ms, 8 dp). Nach dem dritten Fehler schließt die
/// Sperre zur Spielwelt. Beim nächsten Öffnen beginnt sie von vorn – es gibt
/// kein dauerhaftes Entsperren.
///
/// Zustand (Aufgabe, Eingabe, Fehlerzähler) lebt lokal im Widget, weil er
/// nicht persistiert wird. Der Zufall ist injizierbar ([random], Standard
/// `Random()`), damit Tests und Goldens eine feste Aufgabe bekommen.
///
/// Layout: Kopfzeile („Zurück“, Titel „Für Eltern“), darunter ab 600 dp
/// Breite die Aufgabenfläche links und das Ziffernfeld rechts, darunter
/// untereinander. Alles ohne Scrollen bedienbar – auch auf dem flachen
/// Phone im Querformat (dann skaliert die große Zahl mit der Höhe); bei
/// knapper Höhe ([hoeheKomfortabel]) schrumpfen Außenpadding und Abstand
/// zur Kopfzeile von 16 auf 8 dp, damit das Ziffernfeld immer ganz passt.
class SperreScreen extends StatefulWidget {
  const SperreScreen({super.key, this.sound, this.random});

  /// Sound für die Tastentipps; `null` → aus dem ServiceScope.
  final SoundService? sound;

  /// Zufall für die Aufgaben (Standard `Random()`); Tests geben einen mit
  /// festem Seed.
  final Random? random;

  /// Testschlüssel des Screens.
  static const Key schluessel = Key('sperre_screen');

  /// Testschlüssel des „Zurück“-Knopfs.
  static const Key zurueckSchluessel = Key('sperre_zurueck');

  /// Testschlüssel des Aufgabentexts („17 × 14“).
  static const Key aufgabeSchluessel = Key('sperre_aufgabe');

  /// Testschlüssel der Eingabezeile.
  static const Key eingabeSchluessel = Key('sperre_eingabe');

  /// Testschlüssel des Eingabetexts (getippte Ziffern oder Platzhalter).
  static const Key eingabeTextSchluessel = Key('sperre_eingabe_text');

  /// Testschlüssel des Fehler-Hinweises.
  static const Key hinweisSchluessel = Key('sperre_hinweis');

  /// Titel der Sperre (und der Eltern-Seite).
  static const String titel = 'Für Eltern';

  /// Einleitung über der Aufgabe.
  static const String einleitung = 'Wie viel ist';

  /// Platzhalter der leeren Eingabezeile.
  static const String platzhalter = '?';

  /// Höchstzahl getippter Ziffern (19 × 18 = 342 → drei Stellen).
  static const int maxStellen = 3;

  /// Zahl der falschen Lösungen, nach denen die Sperre schließt.
  static const int maxFehler = 3;

  /// Hinweis nach dem [fehler]-ten Fehler (1- oder 2-basiert).
  static String hinweisNachFehler(int fehler) {
    final reste = maxFehler - fehler;
    return 'Das stimmt nicht. Noch $reste ${reste == 1 ? 'Versuch' : 'Versuche'}.';
  }

  /// Ab dieser Breite (dp) stehen Aufgabenfläche und Ziffernfeld nebeneinander.
  static const double zweiSpaltenAb = 600;

  /// Höhe in dp innerhalb der Safe Area, ab der das Ziffernfeld mit den
  /// normalen Abständen in die Höhe passt: Außenpadding 16 oben und unten,
  /// Kopfzeile im Touch-Minimum 48, Abstand 16, dazu [Ziffernfeld.minHoehe]
  /// (216) – zusammen 312. Darunter (844×390 mit Tablet-Systemleisten
  /// 32/48: 310 dp) schrumpfen Außenpadding und Abstand auf [AppSpacing.s8];
  /// das Feld bekommt dann 246 dp statt 214 dp und überläuft nicht (Befund
  /// der Rolle Test zu #16). Auf den Tablets und dem Phone quer mit den
  /// Projekt-Insets (332 dp) bleibt alles beim Normalmaß.
  static const double hoeheKomfortabel =
      Ziffernfeld.minHoehe +
      2 * AppSpacing.s16 +
      AppTouch.min +
      AppSpacing.s16;

  @override
  State<SperreScreen> createState() => _SperreScreenState();
}

/// Rechenaufgabe der Sperre.
class SperreAufgabe {
  const SperreAufgabe(this.a, this.b);

  /// Erster Faktor (12–19).
  final int a;

  /// Zweiter Faktor (12–19, verschieden von [a]).
  final int b;

  /// Lösung von a × b.
  int get loesung => a * b;

  /// Aufgabentext im Screen („17 × 14“).
  String get text => '$a × $b';

  @override
  bool operator ==(Object other) =>
      other is SperreAufgabe && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(a, b);

  @override
  String toString() => 'SperreAufgabe($a × $b)';
}

/// Zieht eine neue Aufgabe aus [random]: beide Faktoren 12–19, verschieden.
SperreAufgabe zieheAufgabe(Random random) {
  final a = 12 + random.nextInt(8);
  int b;
  do {
    b = 12 + random.nextInt(8);
  } while (b == a);
  return SperreAufgabe(a, b);
}

class _SperreScreenState extends State<SperreScreen>
    with SingleTickerProviderStateMixin {
  late Random _random;
  late SperreAufgabe _aufgabe;
  String _eingabe = '';
  int _fehler = 0;

  /// Schütteln der Eingabezeile nach einem Fehler (300 ms, 8 dp).
  late final AnimationController _schuettler = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _versatz = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 8.0), weight: 1),
    TweenSequenceItem(tween: ConstantTween(8.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 8.0, end: -8.0), weight: 2),
    TweenSequenceItem(tween: ConstantTween(-8.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 8.0, end: 0.0), weight: 1),
  ]).animate(_schuettler);

  @override
  void initState() {
    super.initState();
    _random = widget.random ?? Random();
    _aufgabe = zieheAufgabe(_random);
  }

  @override
  void dispose() {
    _schuettler.dispose();
    super.dispose();
  }

  SoundService? get _sound =>
      widget.sound ?? ServiceScope.maybeOf(context)?.sound;

  /// Schließt die Sperre zur Spielwelt (liegt unter ihr im Stapel).
  void _schliessen() {
    _sound?.play(SoundEffekt.klick);
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacementNamed(MrRoutes.welt);
    }
  }

  void _ziffer(int ziffer) {
    setState(() {
      if (_eingabe.length >= SperreScreen.maxStellen) return;
      _eingabe += '$ziffer';
    });
  }

  void _loeschen() {
    setState(() {
      if (_eingabe.isEmpty) return;
      _eingabe = _eingabe.substring(0, _eingabe.length - 1);
    });
  }

  void _ok() {
    if (_eingabe.isEmpty) return;
    if (int.parse(_eingabe) == _aufgabe.loesung) {
      Navigator.of(context).pushReplacementNamed(MrRoutes.elternBereich);
      return;
    }
    _fehler++;
    if (_fehler >= SperreScreen.maxFehler) {
      _schliessen();
      return;
    }
    setState(() {
      _aufgabe = zieheAufgabe(_random);
      _eingabe = '';
      _schuettler
        ..reset()
        ..forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: SperreScreen.schluessel,
      body: SceneBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, mass) {
              // Bei knapper Höhe (flaches Phone mit Systemleisten) schrumpfen
              // Außenpadding und Abstand zur Kopfzeile von 16 auf 8 dp, damit
              // das Ziffernfeld mindestens [Ziffernfeld.minHoehe] bekommt und
              // nie überläuft (Befund der Rolle Test zu #16).
              final abstand = mass.maxHeight < SperreScreen.hoeheKomfortabel
                  ? AppSpacing.s8
                  : AppSpacing.s16;
              return Padding(
                padding: EdgeInsets.all(abstand),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Kopfzeile(zurueck: _schliessen),
                    SizedBox(height: abstand),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, mass) {
                          final feld = Ziffernfeld(
                            onZiffer: _ziffer,
                            onLoeschen: _loeschen,
                            onOk: _ok,
                            sound: widget.sound,
                          );
                          final aufgabenflaeche = _AufgabenFlaeche(
                            aufgabe: _aufgabe.text,
                            eingabe: _eingabe,
                            versatz: _versatz,
                            hinweis: _fehler == 0
                                ? null
                                : SperreScreen.hinweisNachFehler(_fehler),
                          );
                          if (mass.maxWidth >= SperreScreen.zweiSpaltenAb) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(child: aufgabenflaeche),
                                const SizedBox(width: AppSpacing.s24),
                                // Das Feld bekommt seine volle Breite (drei
                                // größte Zellen); die Zellen bleiben
                                // quadratisch, solange die Höhe reicht, und
                                // werden sonst nur flacher – die Tasten-Texte
                                // bleiben lesbar.
                                SizedBox(
                                  width: Ziffernfeld.feldBreiteMax,
                                  child: feld,
                                ),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Expanded(child: aufgabenflaeche),
                              const SizedBox(height: AppSpacing.s16),
                              feld,
                            ],
                          );
                        },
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

/// Kopfzeile: links der Textknopf „Zurück“ (Touchziel ≥ 48 dp), daneben der
/// Titel „Für Eltern“ in der Überschriftenart. Reine Texttasten, kein Symbol.
class _Kopfzeile extends StatelessWidget {
  const _Kopfzeile({required this.zurueck});

  final VoidCallback zurueck;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TextButton(
          key: SperreScreen.zurueckSchluessel,
          onPressed: zurueck,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.text,
            minimumSize: const Size(AppTouch.min, AppTouch.min),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            textStyle: AppText.fliessFett,
          ),
          child: const Text('Zurück'),
        ),
        const SizedBox(width: AppSpacing.s16),
        const Expanded(
          child: Text(SperreScreen.titel, style: AppText.titel),
        ),
      ],
    );
  }
}

/// Aufgabenfläche links: Einleitung klein, Aufgabe sehr groß, darunter die
/// Eingabezeile als flache Karte mit der getippten Zahl (oder Platzhalter)
/// und – nach einem Fehler – der Hinweis. Aufgabe und Eingabezeile dürfen
/// bei knapper Höhe schrumpfen (`Flexible` + `FittedBox`), die Schriften
/// bleiben sonst unverändert.
class _AufgabenFlaeche extends StatelessWidget {
  const _AufgabenFlaeche({
    required this.aufgabe,
    required this.eingabe,
    required this.versatz,
    required this.hinweis,
  });

  final String aufgabe;
  final String eingabe;
  final Animation<double> versatz;

  /// Hinweistext nach einem Fehler oder `null` vor dem ersten Fehler.
  final String? hinweis;

  @override
  Widget build(BuildContext context) {
    final hinweisText = hinweis;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          SperreScreen.einleitung,
          style: AppText.hinweis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.s8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              aufgabe,
              key: SperreScreen.aufgabeSchluessel,
              style: AppText.sperreZahl,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedBuilder(
              animation: versatz,
              child: ConstrainedBox(
                // Die Eingabezeile ist eine flache Karte in der Breite des
                // Ziffernfelds – nicht ein Block um die Zahl; ist die Fläche
                // schmaler, skaliert die FittedBox sie mit der Zahl.
                constraints: const BoxConstraints(
                  minWidth: Ziffernfeld.feldBreiteMax,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.karte,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadius.karte),
                    ),
                    border: Border.all(color: AppColors.glassRand),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s24,
                      vertical: AppSpacing.s12,
                    ),
                    child: Center(
                      child: Text(
                        eingabe.isEmpty ? SperreScreen.platzhalter : eingabe,
                        key: SperreScreen.eingabeTextSchluessel,
                        style: AppText.sperreZahl.copyWith(
                          color: eingabe.isEmpty
                              ? AppColors.textGedaempft
                              : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              builder: (context, child) => Transform.translate(
                offset: Offset(versatz.value, 0),
                child: KeyedSubtree(
                  key: SperreScreen.eingabeSchluessel,
                  child: child!,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        // Hinweis nach einem Fehler: blendet in 200 ms ein. Sein Platz bleibt
        // immer reserviert, damit die Fläche nicht springt; vor dem ersten
        // Fehler steht hier kein Text.
        SizedBox(
          height: AppText.hinweis.fontSize! * AppText.hoehe,
          child: hinweisText == null
              ? null
              : TweenAnimationBuilder<double>(
                  key: SperreScreen.hinweisSchluessel,
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: AppMotion.normal,
                  curve: AppMotion.kurve,
                  builder: (context, opazitaet, child) =>
                      Opacity(opacity: opazitaet, child: child),
                  child: Text(
                    hinweisText,
                    style: AppText.hinweis.copyWith(color: AppColors.fehler),
                    textAlign: TextAlign.center,
                  ),
                ),
        ),
      ],
    );
  }
}
