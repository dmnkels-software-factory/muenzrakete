import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/rakete/raketen_regeln.dart';
import 'package:muenzrakete/core/rakete/raketenteil.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';
import 'package:muenzrakete/core/welten/welt1_orte.dart';
import 'package:muenzrakete/core/welten/welt_id.dart';
import 'package:muenzrakete/ui/widgets/companion.dart';
import 'package:muenzrakete/ui/widgets/fortschritts_ring.dart';
import 'package:muenzrakete/ui/widgets/konfetti_regen.dart';
import 'package:muenzrakete/ui/widgets/levelup_feier.dart';
import 'package:muenzrakete/ui/theme.dart';

import '../helfer/pruefgroessen.dart';
import 'helpers/ui_checks.dart';

/// Rakete in der Übersicht und Feier zum Abschluss einer Welt (Issue „Sechs
/// neue Welten …“, AP6, R3 und R5; Akzeptanzkriterien 1–5).
///
/// Das Kind steht in der Spielwelt mit einem Spielstand; die Orte der
/// bisherigen Welt werden über die Belohnung eingetragen (wie die Minispiele
/// es tun). Die Feier erscheint in der Übersicht, sobald der dritte Ort
/// geschafft ist.
void main() {
  /// Startet die App mit Spielstand (Alter 7) direkt in der Spielwelt.
  /// [vorbereiten] darf den Stand vor dem Start ändern. Liefert den Stand,
  /// mit dem die App läuft, die Sprachausgabe und die Persistenz.
  Future<
    ({GameState stand, FakeSpeechService sprache, InMemoryPersistence persistenz})
  >
  weltOeffnen(
    WidgetTester tester, {
    Future<void> Function(GameState stand)? vorbereiten,
    int sitzung = 0,
  }) async {
    final persistenz = InMemoryPersistence();
    final sprache = FakeSpeechService();
    final vorlage = GameState(persistenz: persistenz);
    await vorlage.charakterErstellen(const Character());
    await vorlage.alterSetzen(7);
    await vorbereiten?.call(vorlage);
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: sprache,
        persistenz: persistenz,
        sitzung: sitzung,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('welt_zurueck_button')), findsOneWidget);
    final stand = tester
        .widget<ZustandScope>(find.byType(ZustandScope).first)
        .notifier!;
    return (stand: stand, sprache: sprache, persistenz: persistenz);
  }

  /// Trägt die zwei ersten Orte der bisherigen Welt ein (gespeichert, wie
  /// nach zwei gespielten Minispielen): Der dritte Ort löst dann die Feier
  /// aus.
  Future<void> zweiOrteVorbelegt(GameState stand) async {
    await stand.ortGeschafft(Welt1Orte.welt, Welt1Orte.bank, sterne: 3);
    await stand.ortGeschafft(Welt1Orte.welt, Welt1Orte.geldstadt, sterne: 3);
  }

  /// Die bisherige Welt ist vollständig, aber schon gefeiert (kein
  /// Übergang mehr): Die Rakete trägt den Flügel, ohne dass eine Feier
  /// wartet.
  Future<void> welt1FertigGefeiert(GameState stand) async {
    await zweiOrteVorbelegt(stand);
    await stand.ortGeschafft(
      Welt1Orte.welt,
      Welt1Orte.einkaufsladen,
      sterne: 2,
    );
    await stand.weltGefeiert(WeltId.welt1);
  }

  /// Der dritte Ort – die Belohnung meldet ihn an den Spielstand.
  Future<void> dritterOrt(GameState stand) => stand.gibBelohnung(
    xpGewinn: 10,
    centGewinn: 10,
    sterneGewinn: 3,
    welt: Welt1Orte.welt,
    ort: Welt1Orte.einkaufsladen,
  );

  /// Alle Schlüssel der farbigen bzw. der fehlenden Teilebenen.
  Finder teil(Raketenteil t, {bool fehlt = false}) =>
      find.byKey(Key('rakete_teil_${t.name}${fehlt ? '_fehlt' : ''}'));
  final feier = find.byKey(const Key('welt_feier'));

  /// Die erste im Bild sichtbare Sternposition des Regens [regen] zum
  /// aktuellen Animationswert – so, wie `KonfettiRegen` die Sterne hinlegt
  /// (Fallbahn über die 1,3-fache Höhe, Drift zur Seite), global gerechnet
  /// über der Fläche [flaeche]; vorzugsweise außerhalb von [meiden], sonst
  /// der erste sichtbare Stern; ist keiner im Bild, `null`.
  Offset? sternImBild(KonfettiRegen regen, Rect flaeche, {Rect? meiden}) {
    final t = regen.animation.value;
    final bahn = flaeche.height * 1.3;
    Offset? ersatz;
    for (final teil in regen.teile) {
      final y = (teil.startY + t * teil.geschwindigkeit) * bahn;
      if (y < -20 || y > flaeche.height + 20) continue;
      final stelle =
          flaeche.topLeft +
          Offset(flaeche.width * (teil.x + teil.seitenDrift * t), y);
      if (meiden == null || !meiden.contains(stelle)) return stelle;
      ersatz ??= stelle;
    }
    return ersatz;
  }

  /// Der Ring des Planeten in der Feier: [FortschrittsRing] und der Kreis,
  /// der tatsächlich gezeichnet wird, tragen die Planetenfarbe von [welt],
  /// und der Ring ist schon im gerade gezeichneten Frame geschlossen (kein
  /// Auflösen von 0 auf 3/3 – so stand im Bild ap6-feier-wunschmond ein leerer
  /// Ring statt eines lila).
  void ringDerFeier(WidgetTester tester, WeltId welt) {
    final farbe = AppColors.planetFarbe(welt);
    final planet = find.byKey(const Key('welt_feier_planet'));
    final ring = tester.widget<FortschrittsRing>(planet);
    expect(
      ring.farbe,
      farbe,
      reason: 'AK3: Der FortschrittsRing der Feier trägt die Planetenfarbe '
          'der gefeierten Welt ($welt).',
    );
    expect(ring.geschafft, 3, reason: 'Die gefeierte Welt ist vollständig.');
    expect(ring.gesamt, 3, reason: 'Drei Orte je Welt.');
    final kreis = tester.widget<CircularProgressIndicator>(
      find.descendant(
        of: planet,
        matching: find.byType(CircularProgressIndicator),
      ),
    );
    expect(
      kreis.color,
      farbe,
      reason: 'AK3: Gezeichnet wird der Ring in derselben Planetenfarbe '
          '($welt) – kein Fertig-Grün und keine Themenfarbe.',
    );
    expect(
      kreis.value,
      1.0,
      reason: 'AK3: Der Ring steht vom ersten Frame an geschlossen '
          '(Entwurf: „der vollständige Planet mit geschlossenem Ring“), '
          'nicht erst nach der 600-ms-Füllung.',
    );
  }

  group('Rakete in der Übersicht (AP6, AK2)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Die Übersicht zeigt die Rakete: ohne Fortschritt alle sieben Teile '
        'als gestrichelte Silhouette, in fester Reihenfolge der Ebenen — '
        '${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          await weltOeffnen(tester);

          expect(
            find.byKey(const Key('rakete')),
            findsOneWidget,
            reason: 'Die Rakete steht in der Übersicht (AK2).',
          );
          for (final t in Raketenteil.values) {
            expect(
              teil(t, fehlt: true),
              findsOneWidget,
              reason: '${t.name} fehlt noch: Umriss-Silhouette.',
            );
            expect(
              teil(t),
              findsNothing,
              reason: '${t.name} ist noch nicht in Farbe da.',
            );
          }
          // Reine Anzeige: kein Tipp, überlappt keine Ortskachel.
          final rakete = tester.getRect(find.byKey(const Key('rakete')));
          expect(
            rakete.height,
            lessThanOrEqualTo(AppRakete.hoehe + 0.5),
            reason: 'Höchstens die Höhe aus dem Entwurf (220 dp).',
          );
          for (final ort in Welt1Orte.alle) {
            expect(
              rakete.overlaps(
                tester.getRect(find.byKey(Key('ort_karte_$ort'))),
              ),
              isFalse,
              reason: 'Die Rakete überlappt die Kachel „$ort“ nicht.',
            );
          }
          expect(
            find.descendant(
              of: find.byKey(const Key('rakete')),
              matching: find.byType(InkWell),
            ),
            findsNothing,
            reason: 'Die Rakete ist keine Schaltfläche.',
          );
          waechter.pruefen();
        },
      );
    }

    testWidgets(
      'Eine vollständige Welt trägt ihr Teil in Farbe – die fehlenden bleiben '
      'Silhouetten; der Fortschritt kommt aus dem Spielstand (AK2)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        await weltOeffnen(
          tester,
          vorbereiten: (stand) async {
            await welt1FertigGefeiert(stand);
            await stand.ortGeschafft(WeltId.wunschmond, 'eisdiele', sterne: 1);
          },
        );

        expect(teil(Raketenteil.fluegel), findsOneWidget);
        expect(teil(Raketenteil.fluegel, fehlt: true), findsNothing);
        for (final t in Raketenteil.values.skip(1)) {
          expect(
            teil(t, fehlt: true),
            findsOneWidget,
            reason: '${t.name} fehlt noch (Wunschmond: 1 von 3).',
          );
          expect(teil(t), findsNothing);
        }
        expect(feier, findsNothing, reason: 'Kein Übergang: keine Feier.');
        waechter.pruefen();
      },
    );
  });

  group('Feier zum Abschluss einer Welt (AP6, AK3 und AK4)', () {
    for (final variant in zielAufloesungen) {
      testWidgets(
        'Nach dem dritten Ort feiert die Übersicht die Welt: Kosmo lobt per '
        'Sprachausgabe, das Teil fliegt ein, und nach wenigen Sekunden ist '
        'die Feier von selbst vorbei und die Übersicht bedienbar — '
        '${variant.name}',
        (tester) async {
          final waechter = LayoutWaechter();
          addTearDown(waechter.stoppen);
          alsAufloesung(tester, variant.groesse);
          final (stand: stand, sprache: sprache, persistenz: persistenz) =
              await weltOeffnen(tester, vorbereiten: zweiOrteVorbelegt);
          expect(feier, findsNothing, reason: 'Noch nichts zu feiern.');

          await dritterOrt(stand);
          await tester.pump();

          expect(
            feier,
            findsOneWidget,
            reason: 'AK3: Die vollständige Welt wird gefeiert.',
          );
          expect(
            find.byKey(const Key('welt_feier_planet')),
            findsOneWidget,
            reason: 'Der vollständige Planet mit geschlossenem Ring.',
          );
          expect(
            find.text(KosmoTexte.weltLob(WeltId.welt1)),
            findsOneWidget,
            reason: 'Kosmos erste Zeile steht auf der Karte.',
          );
          expect(
            find.text(KosmoTexte.raketenteilLob(Raketenteil.fluegel)),
            findsOneWidget,
            reason: 'Das neue Teil (Flügel) steht auf der Karte.',
          );
          expect(
            sprache.hatGesprochen(
              KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel),
            ),
            isTrue,
            reason: 'AK3: Kosmo lobt per Sprachausgabe – Welt und Teil in '
                'einem Satz.',
          );
          expect(
            find.byKey(const Key('welt_feier_teil')),
            findsOneWidget,
            reason: 'Der Flügel fliegt am Anfang noch ein.',
          );
          expect(
            find.byKey(const Key('welt_feier_rakete_teil_fluegel')),
            findsNothing,
            reason: 'Noch nicht gelandet: die Rakete zeigt die Silhouette.',
          );
          expect(
            find.byKey(const Key('welt_feier_rakete_teil_fluegel_fehlt')),
            findsOneWidget,
          );
          // Karte und Kosmo stehen im Bild, unterhalb der Kopfzeile.
          final karte = tester.getRect(
            find.byKey(const Key('welt_feier_karte')),
          );
          final kosmo = tester.getRect(
            find.byKey(const Key('welt_feier_kosmo')),
          );
          final kopf = tester.getRect(
            find.byKey(const Key('welt_zurueck_button')),
          );
          expect(
            kosmo.top,
            greaterThanOrEqualTo(kopf.bottom + AppSpacing.s12),
            reason: 'Die Feier beginnt unter der Kopfzeile (12 dp Luft).',
          );
          expect(
            karte.bottom,
            lessThanOrEqualTo(variant.groesse.height - AppSpacing.s12),
            reason: 'Die Karte bleibt im Bild (Luft zum unteren Rand).',
          );
          expect(
            karte.overlaps(kosmo),
            isFalse,
            reason: 'Kosmo sitzt über der Karte, nicht auf ihr.',
          );

          // Das Teil landet: Die fliegende Grafik weicht der Ebene in Farbe.
          await tester.pump(const Duration(milliseconds: 2400));
          expect(
            find.byKey(const Key('welt_feier_teil')),
            findsNothing,
            reason: 'Der Flug ist vorbei.',
          );
          expect(
            find.byKey(const Key('welt_feier_rakete_teil_fluegel')),
            findsOneWidget,
            reason: 'Der Flügel sitzt in Farbe an der Rakete.',
          );
          expect(
            feier,
            findsOneWidget,
            reason: 'Nach 2,4 s feiert die Übersicht noch (A4: 3–5 s).',
          );

          // Von selbst vorbei: nach 4 s (A4) ist das Overlay weg.
          await tester.pump(const Duration(milliseconds: 1700));
          await tester.pumpAndSettle();
          expect(
            feier,
            findsNothing,
            reason: 'AK4: Die Feier endet nach kurzer Zeit von selbst.',
          );
          expect(stand.weltFeierAusstehend, isNull);
          expect(
            (await persistenz.load())?['weltenUngefeiert'],
            isEmpty,
            reason: 'Das Ende der Feier ist gespeichert.',
          );
          expect(
            teil(Raketenteil.fluegel),
            findsOneWidget,
            reason: 'AK2: Die Rakete der Übersicht trägt jetzt den Flügel.',
          );
          waechter.pruefen();

          // Die Übersicht ist wieder bedienbar: Ein Planet lässt sich
          // antippen, Kosmo stellt ihn vor.
          await tester.tap(find.byKey(const Key('planet_wunschmond')));
          await tester.pumpAndSettle();
          expect(
            find.text(KosmoTexte.weltIntroWunschmond),
            findsOneWidget,
            reason: 'AK4: Nach der Feier ist die Übersicht bedienbar.',
          );
        },
      );
    }

    testWidgets(
      'Antippen überspringt die Feier sofort – genau einmal gefeiert (AK4)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final (stand: stand, persistenz: persistenz, sprache: _) =
            await weltOeffnen(tester, vorbereiten: zweiOrteVorbelegt);
        await dritterOrt(stand);
        await tester.pump();
        expect(feier, findsOneWidget);

        await tester.tap(feier, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(feier, findsNothing, reason: 'Ein Tipp beendet die Feier.');
        expect(stand.weltFeierAusstehend, isNull);
        expect(stand.weltenUngefeiert, isEmpty);
        final speicherungen = persistenz.saveCalls;
        // Kein zweites Ende (der Ablauf-Timer lief noch): nichts passiert.
        await tester.pump(const Duration(seconds: 5));
        expect(persistenz.saveCalls, speicherungen);
        expect(feier, findsNothing, reason: 'Die Feier kommt nicht zurück.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Der Sternregen fällt über dem Abdunkeln und der Karte, und ein Tipp '
      'genau auf einen Stern überspringt die Feier weiterhin (AK3, AK4; '
      'Review zu PR #97)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final (stand: stand, sprache: sprache, persistenz: persistenz) =
            await weltOeffnen(tester, vorbereiten: zweiOrteVorbelegt);
        await dritterOrt(stand);
        await tester.pump();
        expect(feier, findsOneWidget, reason: 'AK3: Die Feier steht.');

        // Zeichenreihenfolge im Stack der Feier: zuerst das Abdunkeln mit
        // Kosmo und Karte, zuletzt der Sternregen – die Sterne fallen also
        // darüber. (Vorher lagen sie als erstes Kind hinter dem 80-%-Scrim
        // und waren mit 9–14 von 255 Kontrast nicht zu sehen.)
        final overlay = tester.widget<Positioned>(feier);
        final stack = (overlay.child as GestureDetector).child as Stack;
        expect(
          stack.children,
          hasLength(2),
          reason: 'Abdunkeln mit Karte und Sternregen – mehr sieht die Feier '
              'nicht vor.',
        );
        expect(
          (stack.children.first as ColoredBox).color,
          AppColors.scrim,
          reason: 'Das Abdunkeln steht zuerst im Stack (ganz unten).',
        );
        expect(
          stack.children.last,
          isA<KonfettiRegen>(),
          reason: 'AK3: Der Sternregen ist das letzte Kind des Stacks und '
              'wird über dem Abdunkeln und der Karte gezeichnet – er ist '
              'sichtbarer Teil der Feier.',
        );

        // Der Regen liegt jetzt oben: Er darf einen Tipp nicht abfangen.
        await tester.pump(const Duration(milliseconds: 1600));
        final regen = tester.widget<KonfettiRegen>(find.byType(KonfettiRegen));
        final stern = sternImBild(
          regen,
          tester.getRect(find.byType(KonfettiRegen)),
          meiden: tester
              .getRect(find.byKey(const Key('welt_feier_karte')))
              .inflate(20),
        );
        expect(
          stern,
          isNotNull,
          reason: 'Nach 1,6 s fällt ein Stern im Bild (vorzugsweise '
              'außerhalb der Karte).',
        );
        await tester.tapAt(stern!);
        await tester.pumpAndSettle();

        expect(
          feier,
          findsNothing,
          reason: 'AK4: Ein Tipp genau auf einen Stern überspringt die '
              'Feier – der Regen ignoriert Berührungen.',
        );
        expect(stand.weltFeierAusstehend, isNull);
        expect(stand.weltenUngefeiert, isEmpty);
        expect(
          sprache.hatGesprochen(
            KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel),
          ),
          isTrue,
          reason: 'Das Lob war vor dem Überspringen zu hören (AK3).',
        );
        expect(
          (await persistenz.load())?['weltenUngefeiert'],
          isEmpty,
          reason: 'Das Ende der Feier ist gespeichert.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Die Feier wartet hinter der Level-Feier: erst „Weiter!“, dann das Lob '
      'zur Welt – nie zwei Lobesworte durcheinander',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final (stand: stand, sprache: sprache, persistenz: _) =
            await weltOeffnen(
          tester,
          vorbereiten: (stand) async {
            // 90 XP: Die Belohnung des dritten Orts (10 XP) hebt aufs
            // Level 2 – die Level-Feier wartet dann ebenfalls.
            await stand.gibBelohnung(
              xpGewinn: 90,
              centGewinn: 0,
              sterneGewinn: 0,
            );
            await zweiOrteVorbelegt(stand);
          },
        );
        await dritterOrt(stand);
        await tester.pump();

        expect(
          find.byKey(const Key('levelup_feier')),
          findsOneWidget,
          reason: 'Zuerst die Level-Feier (AK28) wie bisher.',
        );
        expect(feier, findsNothing, reason: 'Die Welt-Feier wartet.');
        expect(
          sprache.hatGesprochen(
            KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel),
          ),
          isFalse,
          reason: 'Kosmo hat noch nicht zur Welt gesprochen.',
        );

        await tester.tap(find.byKey(const Key('levelup_weiter')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          feier,
          findsOneWidget,
          reason: 'Nach der Level-Feier kommt die Feier zur Welt.',
        );
        expect(
          sprache.hatGesprochen(
            KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel),
          ),
          isTrue,
          reason: 'Jetzt lobt Kosmo zur Welt.',
        );
        await tester.pumpAndSettle();
        expect(feier, findsNothing);
        waechter.pruefen();
      },
    );

    testWidgets(
      'Die Feier überlebt einen Neustart: Sie wartet im Spielstand und '
      'erscheint beim nächsten Start (AK5)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final (stand: stand, persistenz: persistenz, sprache: _) =
            await weltOeffnen(tester, vorbereiten: zweiOrteVorbelegt);
        await dritterOrt(stand);
        await tester.pump();
        expect(feier, findsOneWidget);

        // Neustart, bevor die Feier zu Ende ist: gleicher „Gerätespeicher“.
        // Nur so weit pumpen, bis der Startbildschirm vorbei ist – ein
        // `pumpAndSettle` liefe durch die ganze Feier hindurch.
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
            sitzung: 1,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          feier,
          findsOneWidget,
          reason: 'Die Feier wartet im Spielstand und erscheint wieder.',
        );
        expect(
          find.text(KosmoTexte.weltLob(WeltId.welt1)),
          findsOneWidget,
          reason: 'Sie feiert dieselbe Welt.',
        );
        // Nach der Feier ist beim nächsten Start Schluss.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(feier, findsNothing);
        await tester.pumpWidget(
          MuenzRaketeApp(
            sound: FakeSoundService(),
            sprache: FakeSpeechService(),
            persistenz: persistenz,
            sitzung: 2,
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          feier,
          findsNothing,
          reason: 'Gefeiert ist gefeiert: kein zweites Mal.',
        );
        expect(
          teil(Raketenteil.fluegel),
          findsOneWidget,
          reason: 'Das Teil bleibt nach dem Neustart (AK5).',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Mit „Animationen aus“ dauert die Feier 1 s und regnet keine Sterne',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        tester.view.physicalSize = const Size(1920, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final (stand: stand, sprache: sprache, persistenz: _) =
            await weltOeffnen(
          tester,
          vorbereiten: zweiOrteVorbelegt,
        );
        await dritterOrt(stand);
        await tester.pump();
        expect(feier, findsOneWidget);
        expect(
          find.byType(KonfettiRegen),
          findsNothing,
          reason: 'Ohne Animationen kein Sternregen.',
        );
        expect(
          sprache.hatGesprochen(
            KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel),
          ),
          isTrue,
          reason: 'Das Lob kommt auch ohne Animation.',
        );
        await tester.pump(const Duration(milliseconds: 900));
        expect(feier, findsOneWidget, reason: 'Vor 1 s ist sie noch da.');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(feier, findsNothing, reason: 'Nach 1 s ist sie vorbei.');
        expect(
          find.byType(LevelUpFeier),
          findsNothing,
          reason: 'Kein Level-Aufstieg: 30 XP.',
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Die Feier zeigt die Welt, die gefeiert wird: Kosmos Satz nennt '
      'Wunschmond und „neue Farbe“ (Raketenteil-Regeln)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final (stand: stand, sprache: sprache, persistenz: _) =
            await weltOeffnen(
          tester,
          vorbereiten: (stand) async {
            await welt1FertigGefeiert(stand);
            await stand.ortGeschafft(
              WeltId.wunschmond,
              'eisdiele',
              sterne: 3,
            );
            await stand.ortGeschafft(
              WeltId.wunschmond,
              'sparschweinRennen',
              sterne: 3,
            );
          },
        );
        await stand.ortGeschafft(WeltId.wunschmond, 'wunschliste', sterne: 3);
        await tester.pump();

        expect(feier, findsOneWidget);
        expect(
          find.text(KosmoTexte.weltLob(WeltId.wunschmond)),
          findsOneWidget,
        );
        expect(
          find.text(KosmoTexte.raketenteilLob(Raketenteil.lackierung)),
          findsOneWidget,
          reason: 'Teil n für Welt n: der Wunschmond bringt die Lackierung.',
        );
        expect(
          sprache.hatGesprochen(
            KosmoTexte.weltGefeiert(WeltId.wunschmond, Raketenteil.lackierung),
          ),
          isTrue,
        );
        expect(
          RaketenRegeln.teile(stand),
          [Raketenteil.fluegel, Raketenteil.lackierung],
        );
        waechter.pruefen();
      },
    );

    testWidgets(
      'Die Feier zum Abschluss einer Welt erscheint erst, wenn die Spielwelt '
      'vorn liegt: Unter einem Ort läuft sie nicht ab und Kosmo lobt nicht – '
      'erst nach der Rückkehr feiert die Übersicht (Review zu PR #37)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        final (stand: stand, sprache: sprache, persistenz: _) = await weltOeffnen(
          tester,
          vorbereiten: zweiOrteVorbelegt,
        );
        final lob = KosmoTexte.weltGefeiert(WeltId.welt1, Raketenteil.fluegel);

        // Das Kind öffnet einen Ort der Übersicht – der Ort liegt darüber.
        await tester.tap(find.byKey(const Key('ort_karte_${Welt1Orte.bank}')));
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_zurueck_button')),
          findsOneWidget,
          reason: 'Der Ort liegt über der Übersicht.',
        );
        expect(
          find.byKey(const Key('welt_zurueck_button')).hitTestable(),
          findsNothing,
          reason: 'Die Übersicht ist verdeckt.',
        );

        // Der dritte Ort wird geschafft (die Belohnung meldet ihn, wie ein
        // Minispiel es tut): Die Feier wartet im Spielstand – kein Overlay
        // unter dem Ort, kein Lob, das dem Minispiel ins Wort fiele.
        await dritterOrt(stand);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          stand.weltFeierAusstehend,
          WeltId.welt1,
          reason: 'Der Abschluss der Welt ist zur Feier vorgemerkt.',
        );
        expect(feier, findsNothing, reason: 'Unter dem Ort steht keine Feier.');
        expect(
          sprache.hatGesprochen(lob),
          isFalse,
          reason: 'Kosmo lobt nicht, solange der Ort vorn liegt.',
        );
        // Auch nach der Dauer der Feier (4 s) ist nichts gelaufen: Sie hat
        // nicht unter dem Ort unbemerkt begonnen.
        await tester.pump(const Duration(seconds: 5));
        expect(feier, findsNothing, reason: 'Unter dem Ort beginnt die Feier nie.');
        expect(sprache.hatGesprochen(lob), isFalse, reason: 'Immer noch kein Lob.');

        // Zurück in der Übersicht: Erst jetzt erscheint die Feier und Kosmo
        // lobt. Nur so weit pumpen, bis der Ort gewichen ist – ein
        // `pumpAndSettle` liefe durch die Feier hindurch und beendete sie.
        await tester.tap(find.byKey(const Key('ort_zurueck_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(const Key('ort_zurueck_button')),
          findsNothing,
          reason: 'Der Ort ist weg.',
        );
        expect(feier, findsOneWidget, reason: 'Die Feier erscheint in der vorderen Übersicht.');
        expect(
          find.text(KosmoTexte.weltLob(WeltId.welt1)),
          findsOneWidget,
          reason: 'Sie feiert die abgeschlossene Welt.',
        );
        expect(sprache.hatGesprochen(lob), isTrue, reason: 'Kosmo lobt jetzt – ungestört.');

        // Ein Tipp beendet sie; der Abschluss ist gefeiert.
        await tester.tap(feier);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(feier, findsNothing, reason: 'Die Feier ist beendet.');
        expect(stand.weltFeierAusstehend, isNull, reason: 'Gefeiert ist gefeiert.');
        waechter.pruefen();
      },
    );

    testWidgets(
      'Der Ring der Feier steht vom ersten Frame an geschlossen und in der '
      'Planetenfarbe der gefeierten Welt – Welt 1 grün, Wunschmond lila '
      '(AK3; Review zu PR #97)',
      (tester) async {
        final waechter = LayoutWaechter();
        addTearDown(waechter.stoppen);
        alsAufloesung(tester, aufloesungNormal.groesse);
        expect(
          AppColors.planetFarbe(WeltId.welt1),
          isNot(AppColors.planetFarbe(WeltId.wunschmond)),
          reason: 'Die beiden Welten haben verschiedene Planetenfarben – '
              'die Feier muss sie unterscheiden.',
        );

        // Bisherige Welt: Der dritte Ort löst die Feier aus (erster Frame).
        final (stand: stand1, sprache: _, persistenz: _) = await weltOeffnen(
          tester,
          vorbereiten: zweiOrteVorbelegt,
        );
        await dritterOrt(stand1);
        await tester.pump();
        expect(feier, findsOneWidget, reason: 'AK3: Die Feier steht.');
        ringDerFeier(tester, WeltId.welt1);

        // Wunschmond: Mit seinem dritten Ort feiert die App den Wunschmond –
        // der Ring ist lila wie in der Übersicht, nicht grün wie Welt 1.
        final (stand: stand2, sprache: _, persistenz: _) = await weltOeffnen(
          tester,
          vorbereiten: (stand) async {
            await welt1FertigGefeiert(stand);
            await stand.ortGeschafft(WeltId.wunschmond, 'eisdiele', sterne: 3);
            await stand.ortGeschafft(
              WeltId.wunschmond,
              'sparschweinRennen',
              sterne: 3,
            );
          },
        );
        await stand2.ortGeschafft(WeltId.wunschmond, 'wunschliste', sterne: 3);
        await tester.pump();
        expect(
          find.text(KosmoTexte.weltLob(WeltId.wunschmond)),
          findsOneWidget,
          reason: 'Gefeiert wird der Wunschmond.',
        );
        ringDerFeier(tester, WeltId.wunschmond);
        waechter.pruefen();
      },
    );
  });
}
