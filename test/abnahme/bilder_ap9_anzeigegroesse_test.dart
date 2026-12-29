import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderImage;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:muenzrakete/app.dart';
import 'package:muenzrakete/core/services/persistence.dart';
import 'package:muenzrakete/core/services/sound.dart';
import 'package:muenzrakete/core/services/speech.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/game_state.dart';

import '../helfer/alters_abfrage.dart';
import 'ui_kit.dart';

/// Abnahme AP9 – Große Bilder in Anzeigegröße dekodieren (Issue „Spielstand
/// sicher speichern, Fehlerberichte schlanker, Tests schneller“).
///
/// Akzeptanzkriterium 18: „Charakterebenen (600×840) und weltraum.jpg
/// (2400×2400) werden mit cacheWidth/cacheHeight in angezeigter Größe
/// dekodiert (als ResizeImage mit Begrenzung).“ [test]
///
/// Spezifikation (Annahme „Dekodierung“): Zielgröße = angezeigte logische
/// Größe × Device-Pixel-Ratio, gedeckelt auf die Originalgröße.
///
/// Geprüft wird wie für ein Kind auf dem Tablet: App öffnen, Charakter
/// gestalten, Alter angeben, Spielwelt, Charakterbogen (seit dem Issue
/// „Eltern-Bereich mit Erwachsenen-Sperre …“ nicht mehr über einen Knopf
/// erreichbar – er wird direkt über der Spielwelt geöffnet), Garderobe,
/// Outfits anziehen, Level-Feier, Neustart. Nach jedem Bildschirm wird jede
/// große Grafik, die darauf steht, einzeln betrachtet:
///
/// - **ResizeImage**: Der Weltraum-Hintergrund und jede Charakter-Ebene
///   werden über ein `ResizeImage` geladen (cacheWidth/cacheHeight), nicht
///   als volles `AssetImage` – und weiter aus derselben Datei wie bisher.
/// - **Begrenzung**: Die Größenangabe ist nie größer als das Original
///   (Hintergrund 2400×2400 px, Ebenen 600×840 px).
/// - **Anzeigegröße**: Das Bild, das wirklich auf dem Bildschirm liegt, ist
///   so groß wie die Fläche, auf der es steht (in Pixeln: dp × DPR, mit rund
///   einem Pixel Rundung), höchstens so groß wie das Original. Kleiner wäre
///   verwaschen, größer wäre vergeudeter Grafikspeicher.
/// - **Unverzerrt**: Das Seitenverhältnis der Datei bleibt erhalten.
/// - **Geladen**: Jede große Grafik hat ihr dekodiertes Bild; keine Asset-
///   Fehler, kein Overflow.
///
/// Drei Abläufe: erster Start auf dem Fire HD 10 (1920×1200 px, DPR 1,5),
/// Fortschritt mit Outfits und Level-Feier auf dem Fire HD 10, und ein
/// Tablet mit doppelter Pixeldichte (2560×1600 px, DPR 2) – dort stehen
/// Garderoben-Figur und Hintergrund größer als ihre Dateien, die Begrenzung
/// greift.
///
/// Bildschirmfotos der Abläufe nach `build/abnahme-bilder/` (Anleitung der
/// Registry): kein Prüfkriterium, lassen keinen Test scheitern.
void main() {
  autoUpdateGoldenFiles = true;

  /// Das Tablet des Kindes: Bildschirm in Pixeln und Device-Pixel-Ratio.
  void alsGeraet(WidgetTester tester, Size pixel, double dpr) {
    tester.view.physicalSize = pixel;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Startet die App wie ein Kind sie öffnet – nur Sound und Sprachausgabe
  /// sind aufzeichnende Fakes, der Fortschritt liegt in [persistenz]. Eine
  /// neue [sitzung] wirkt wie ein Neustart (der Spielstand wird neu geladen).
  Future<void> appStarten(
    WidgetTester tester,
    InMemoryPersistence persistenz, {
    int sitzung = 0,
  }) async {
    await tester.pumpWidget(
      MuenzRaketeApp(
        sound: FakeSoundService(),
        sprache: FakeSpeechService(),
        persistenz: persistenz,
        sitzung: sitzung,
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Das Kind tippt den Knopf mit dem Schlüssel [schluessel] an.
  Future<void> tippe(WidgetTester tester, String schluessel) async {
    final knopf = find.byKey(Key(schluessel));
    expect(
      knopf,
      findsOneWidget,
      reason: 'Der Knopf „$schluessel“ steht auf dem Bildschirm.',
    );
    await tester.tap(knopf);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  /// Zieht Hut, Kappe und Sternbrille in der Garderobe an.
  Future<void> outfitsAnziehen(WidgetTester tester) async {
    for (final teil in const ['hut', 'kappe', 'brille']) {
      await tippe(tester, 'outfit_karte_$teil');
      expect(
        find.byKey(Key('outfit_angelegt_$teil')),
        findsOneWidget,
        reason: '„$teil“ ist nach dem Antippen angezogen.',
      );
    }
  }

  testWidgets(
    'AK18: Kind öffnet die App zum ersten Mal auf dem Fire HD 10 – auf jedem '
    'Bildschirm sind der Weltraum-Hintergrund und jede Charakter-Ebene als '
    'ResizeImage in Anzeigegröße dekodiert: nicht größer als das Original '
    'und so groß wie gezeigt',
    (tester) async {
      alsGeraet(tester, const Size(1920, 1200), 1.5);
      final persistenz = InMemoryPersistence();

      // Erster Start ohne Spielstand: Charakter-Erstellung mit der großen
      // Vorschau der Figur auf dem Weltraum-Hintergrund.
      await appStarten(tester, persistenz);
      expect(
        find.byKey(const Key('charakter_vorschau')),
        findsOneWidget,
        reason: 'Ohne Spielstand beginnt die App in der Charakter-Erstellung.',
      );
      final standard = await _pruefeGrafiken(
        tester,
        'Charakter-Erstellung',
        foto: 'ap9-charaktererstellung',
      );
      for (final ebene in const ['koerper_', 'kopf_', 'vorn_', 'gesicht']) {
        expect(
          standard.ebenenPfade.any((p) => p.contains('/$ebene')),
          isTrue,
          reason:
              'Charakter-Erstellung: Die Ebene „$ebene“ des Charakters steht '
              'auf dem Bildschirm (gezeigt: ${standard.ebenenPfade}).',
        );
      }

      // Das Kind probiert Frisuren und Gesichter durch: jede Ebene kommt
      // aus dem Bündel – Zöpfe legen zwei Ebenen nach.
      await tippe(tester, 'frisur_chip_${Frisur.zipfel.name}');
      final zoepfe = await _pruefeGrafiken(
        tester,
        'Charakter-Erstellung mit Zöpfen',
      );
      expect(
        zoepfe.ebenenPfade.any((p) => p.contains('/hinten_zipfel_')),
        isTrue,
        reason: 'Zöpfe: Die Haare hinten stehen auf dem Bildschirm.',
      );
      expect(
        zoepfe.ebenenPfade.any((p) => p.contains('/knoepfe_')),
        isTrue,
        reason: 'Zöpfe: Die Zopf-Knöpfe stehen auf dem Bildschirm.',
      );
      await tippe(tester, 'gesicht_chip_${Gesichtsform.eckig.name}');
      final eckig = await _pruefeGrafiken(
        tester,
        'Charakter-Erstellung mit eckigem Gesicht',
      );
      expect(
        eckig.ebenenPfade,
        contains('assets/images/charakter/kopf_eckig.png'),
        reason: 'Eckiges Gesicht: Die Kopf-Ebene ist ausgetauscht.',
      );

      // Rakete → Altersabfrage → Spielwelt mit der kleinen Figur.
      await tippe(tester, 'start_button');
      expect(
        find.byKey(const Key('alter_karte')),
        findsOneWidget,
        reason: 'Nach dem Raketen-Start fragt Kosmo das Alter.',
      );
      await _pruefeGrafiken(tester, 'Altersabfrage', ebenenMin: 0);
      await alterBeantworten(tester, 7);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Nach der Altersangabe steht das Kind in der Spielwelt.',
      );
      await _pruefeGrafiken(
        tester,
        'Spielwelt',
        foto: 'ap9-spielwelt',
      );

      // Charakterbogen (Figur neben der Alter-Zahl): Seit dem Issue
      // „Eltern-Bereich mit Erwachsenen-Sperre …“ (AP1) führt kein Knopf der
      // App mehr zum Bogen (das Alter ändert sich nur noch im Eltern-Bereich);
      // der Dialog wird direkt über der Spielwelt geöffnet – seine Grafiken
      // gelten weiterhin für die Dekodierung in Anzeigegröße.
      await charakterbogenZeigen(tester);
      expect(
        find.byKey(const Key('charakterbogen_figur')),
        findsOneWidget,
        reason: 'Der Charakterbogen steht mit der Figur über der Spielwelt.',
      );
      await _pruefeGrafiken(
        tester,
        'Charakterbogen',
        foto: 'ap9-charakterbogen',
      );
      await tippe(tester, 'alter_button_7');
      await tippe(tester, 'alter_weiter');
      expect(
        find.byKey(const Key('alter_karte')),
        findsNothing,
        reason: '„Los geht\'s!“ schließt den Charakterbogen.',
      );

      // Garderobe: große Vorschau und die Kopf-Ausschnitte der Kacheln mit
      // Hut, Kappe und Brille.
      await tippe(tester, 'charakter_ankleiden_button');
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Der Garderoben-Knopf öffnet die Garderobe.',
      );
      final garderobe = await _pruefeGrafiken(
        tester,
        'Garderobe',
        foto: 'ap9-garderobe',
      );
      for (final teil in const ['hut', 'kappe', 'brille']) {
        expect(
          garderobe.ebenenPfade,
          contains('assets/images/charakter/$teil.png'),
          reason:
              'Garderobe: Die Outfit-Ebene „$teil“ steht im Kopf-Ausschnitt '
              'ihrer Kachel.',
        );
      }
      await tippe(tester, 'ankleide_zurueck_button');
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Zurück in der Spielwelt.',
      );

      // Haus-Knopf → Start-Screen mit der Vorschau des gespeicherten
      // Charakters.
      await tippe(tester, 'welt_zurueck_button');
      expect(
        find.byKey(const Key('start_button')),
        findsOneWidget,
        reason: 'Der Haus-Knopf führt zurück zum Start-Screen.',
      );
      await _pruefeGrafiken(
        tester,
        'Start-Screen mit Spielstand',
        ebenenMin: 0,
      );

      // Neustart: Der gespeicherte Charakter erscheint wieder in der
      // Spielwelt – seine Ebenen kommen erneut in Anzeigegröße.
      await appStarten(tester, persistenz, sitzung: 1);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Nach dem Neustart landet das Kind in der Spielwelt.',
      );
      await _pruefeGrafiken(tester, 'Spielwelt nach dem Neustart');
    },
  );

  testWidgets(
    'AK18: Kind mit Hut, Kappe und Sternbrille feiert einen Level-Aufstieg '
    'und öffnet die Garderobe auf dem Fire HD 10 – auch die Outfit-Ebenen, '
    'die Figuren der Kacheln und der Hintergrund unter dem Dialog sind in '
    'Anzeigegröße dekodiert',
    (tester) async {
      alsGeraet(tester, const Size(1920, 1200), 1.5);
      final persistenz = InMemoryPersistence();

      // Fortschritt, ab dem alle drei Outfits frei sind (Hut ab Level 2,
      // Kappe ab 6, Sternbrille ab 12 Sternen) – mit fälliger, noch
      // ungefeierter Level-Feier wie nach „App während der Feier geschlossen“.
      final stand = GameState(
        persistenz: persistenz,
        xp: 200,
        sterne: 12,
        levelAufstiegAusstehend: true,
      );
      await stand.charakterErstellen(
        const Character(
          frisur: Frisur.zipfel,
          gesichtsform: Gesichtsform.eckig,
        ),
      );

      await appStarten(tester, persistenz);
      expect(
        find.byKey(const Key('levelup_feier')),
        findsOneWidget,
        reason: 'Der ungefeierte Aufstieg wird in der Spielwelt gefeiert.',
      );
      await _pruefeGrafiken(
        tester,
        'Level-Feier',
        foto: 'ap9-level-feier',
        ebenenMin: 0,
      );
      await tippe(tester, 'levelup_weiter');
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Nach „Weiter!“ steht das Kind in der Spielwelt.',
      );
      await _pruefeGrafiken(tester, 'Spielwelt nach der Feier');

      // Garderobe: Hut, Kappe und Sternbrille anziehen – nach jedem Griff
      // liegt die Ebene des Teils auf der großen Vorschau.
      await tippe(tester, 'charakter_ankleiden_button');
      expect(
        find.byKey(const Key('ankleide_screen')),
        findsOneWidget,
        reason: 'Der Garderoben-Knopf öffnet die Garderobe.',
      );
      await _pruefeGrafiken(tester, 'Garderobe');
      final gross = find.byKey(const Key('ankleide_vorschau'));
      for (final teil in const ['hut', 'kappe', 'brille']) {
        await tippe(tester, 'outfit_karte_$teil');
        expect(
          find.byKey(Key('outfit_angelegt_$teil')),
          findsOneWidget,
          reason: '„$teil“ ist nach dem Antippen angezogen.',
        );
        final angezogen = await _pruefeGrafiken(
          tester,
          'Garderobe mit $teil',
          foto: teil == 'brille' ? 'ap9-garderobe-outfits' : null,
        );
        final vorschau = angezogen
            .grafikenUnter(tester, gross)
            .map((g) => g.pfad)
            .toSet();
        expect(
          vorschau,
          contains('assets/images/charakter/$teil.png'),
          reason:
              'AK18: Die Ebene „$teil“ liegt nach dem Anziehen auf der '
              'großen Vorschau – in Anzeigegröße dekodiert: $vorschau',
        );
        expect(
          vorschau.length,
          greaterThanOrEqualTo(7),
          reason:
              'AK18: Die große Vorschau trägt die sechs Ebenen der Zöpfe und '
              'das Kopf-Teil – jede einzeln geprüft: $vorschau',
        );
      }
    },
  );

  testWidgets(
    'AK18: Auf einem Tablet mit doppelter Pixeldichte (2560×1600 px) stehen '
    'der Garderoben-Charakter und der Hintergrund größer als ihre Dateien – '
    'sie werden trotzdem nie größer als das Original dekodiert (Begrenzung)',
    (tester) async {
      alsGeraet(tester, const Size(2560, 1600), 2.0);
      final persistenz = InMemoryPersistence();
      final stand = GameState(persistenz: persistenz, xp: 200, sterne: 12);
      await stand.charakterErstellen(
        const Character(
          frisur: Frisur.zipfel,
          gesichtsform: Gesichtsform.eckig,
        ),
      );

      // Spielwelt: Die längere Screen-Seite (2560 px) ist größer als die
      // 2400 px der Hintergrund-Datei.
      await appStarten(tester, persistenz);
      expect(
        find.byKey(const Key('welt_zurueck_button')),
        findsOneWidget,
        reason: 'Mit Spielstand startet die App direkt in der Spielwelt.',
      );
      final welt = await _pruefeGrafiken(tester, 'Spielwelt (DPR 2)');
      final hintergrund = welt.grafiken.where((g) => g.istHintergrund).first;
      expect(
        hintergrund.flaeche.longestSide * 2,
        greaterThan(2400),
        reason:
            'Voraussetzung der Begrenzung: Der Hintergrund steht mit über '
            '2400 px auf dem Bildschirm (${hintergrund.flaeche.longestSide} '
            'dp × 2).',
      );
      expect(
        welt.dekodiert[hintergrund],
        (breite: 2400, hoehe: 2400),
        reason:
            'AK18: Der Hintergrund wird nicht größer als seine Datei '
            'dekodiert – auf dem 2560-px-Screen höchstens 2400 × 2400 px.',
      );

      // Garderobe: Die große Figur ist auf diesem Tablet in Pixeln größer
      // als die 600×840-px-Dateien ihrer Ebenen.
      await tippe(tester, 'charakter_ankleiden_button');
      await outfitsAnziehen(tester);
      final garderobe = await _pruefeGrafiken(
        tester,
        'Garderobe mit Outfits (DPR 2)',
        foto: 'ap9-garderobe-outfits-dpr2',
      );
      final vorschau = tester.getRect(
        find.byKey(const Key('ankleide_vorschau')),
      );
      expect(
        vorschau.height * 2,
        greaterThan(840),
        reason:
            'Voraussetzung der Begrenzung: Die Garderoben-Figur steht mit '
            'über 840 px Höhe auf dem Bildschirm (${vorschau.height} dp × 2).',
      );
      final ebenen = garderobe.grafikenUnter(
        tester,
        find.byKey(const Key('ankleide_vorschau')),
      );
      expect(ebenen, isNotEmpty, reason: 'Die große Vorschau hat Ebenen.');
      for (final ebene in ebenen) {
        expect(
          garderobe.dekodiert[ebene],
          (breite: 600, hoehe: 840),
          reason:
              'AK18: ${ebene.pfad} wird nicht größer als die Datei dekodiert '
              '– höchstens 600 × 840 px, obwohl die Figur ${vorschau.height} '
              'dp × 2 hoch steht.',
        );
      }
    },
  );
}

/// Pfad der Hintergrund-Datei.
const _hintergrund = 'assets/images/weltraum.jpg';

/// Originalgröße der Hintergrund-Datei (AK18).
const _Pixel _hintergrundOriginal = (breite: 2400, hoehe: 2400);

/// Ordner der Charakter-Ebenen.
const _ebenenOrdner = 'assets/images/charakter/';

/// Originalgröße jeder Charakter-Ebene (AK18).
const _Pixel _ebenenOriginal = (breite: 600, hoehe: 840);

/// Größe eines Bildes in Pixeln.
typedef _Pixel = ({int breite, int hoehe});

/// Eine große Grafik, die gerade auf dem Bildschirm steht.
class _Grafik {
  _Grafik({
    required this.pfad,
    required this.quelle,
    required this.flaeche,
    required this.element,
    required this.dekoration,
  });

  /// Asset-Pfad der Datei (unter der Größenangabe).
  final String pfad;

  /// Bild-Quelle, mit der der Bildschirm die Grafik lädt.
  final ImageProvider<Object> quelle;

  /// Fläche, auf der die Grafik steht – in dp und mit allem, was sie auf dem
  /// Bildschirm skaliert (etwa der FittedBox-Rahmen der Figur).
  final Rect flaeche;

  /// Element der Grafik (`Image` bzw. `DecoratedBox`).
  final Element element;

  /// `true`: Dekorationsbild (der Hintergrund hat kein eigenes `Image`).
  final bool dekoration;

  bool get istHintergrund => pfad == _hintergrund;
}

/// Das Ergebnis eines geprüften Bildschirms.
class _Bildschirm {
  _Bildschirm({required this.grafiken, required this.dekodiert});

  /// Alle großen Grafiken des Bildschirms.
  final List<_Grafik> grafiken;

  /// Größe des dekodierten Bildes je Grafik.
  final Map<_Grafik, _Pixel> dekodiert;

  /// Pfade der Charakter-Ebenen auf dem Bildschirm.
  Set<String> get ebenenPfade => {
    for (final grafik in grafiken)
      if (!grafik.istHintergrund) grafik.pfad,
  };

  /// Die großen Grafiken unter [finder] (z. B. die Ebenen der großen
  /// Vorschau der Garderobe).
  List<_Grafik> grafikenUnter(WidgetTester tester, Finder finder) {
    final elemente = find
        .descendant(of: finder, matching: find.byType(Image))
        .evaluate()
        .toSet();
    return [
      for (final grafik in grafiken)
        if (elemente.contains(grafik.element)) grafik,
    ];
  }
}

/// Asset-Pfad hinter einer Bild-Quelle: ein `AssetImage` – auch unter einem
/// `ResizeImage`; andere Quellen haben keinen.
String? _assetPfad(ImageProvider<Object> quelle) {
  var p = quelle;
  while (p is ResizeImage) {
    p = p.imageProvider;
  }
  return p is AssetImage ? p.assetName : null;
}

/// Handelt es sich um eine der großen Grafiken des Kriteriums (Hintergrund
/// oder Charakter-Ebene)?
bool _istGross(String pfad) =>
    pfad == _hintergrund || pfad.startsWith(_ebenenOrdner);

/// Alle großen Grafiken, die gerade auf dem Bildschirm stehen: `Image`-
/// Elemente (Charakter-Ebenen) und Dekorationsbilder (Weltraum-Hintergrund).
List<_Grafik> _grosseGrafiken(WidgetTester tester) {
  final grafiken = <_Grafik>[];

  void sammle(
    ImageProvider<Object> quelle,
    Element element, {
    required bool dekoration,
  }) {
    final pfad = _assetPfad(quelle);
    if (pfad == null || !_istGross(pfad)) return;
    grafiken.add(
      _Grafik(
        pfad: pfad,
        quelle: quelle,
        flaeche: tester.getRect(
          find.byElementPredicate((e) => identical(e, element)),
        ),
        element: element,
        dekoration: dekoration,
      ),
    );
  }

  for (final element in find.byType(Image).evaluate()) {
    sammle((element.widget as Image).image, element, dekoration: false);
  }
  for (final element in sichtbareDekorationsbilder(tester)) {
    final box = element.widget as DecoratedBox;
    sammle(
      (box.decoration as BoxDecoration).image!.image,
      element,
      dekoration: true,
    );
  }
  return grafiken;
}

/// Löst [quelle] mit [konfiguration] auf und liefert die Größe des Bildes,
/// das dabei entsteht – wie ein Bild auf dem Bildschirm (echter Event-Loop).
Future<_Pixel> _aufgeloest(
  ImageProvider<Object> quelle,
  ImageConfiguration konfiguration,
) {
  final stream = quelle.resolve(konfiguration);
  final fertig = Completer<_Pixel>();
  late final ImageStreamListener hoerer;
  hoerer = ImageStreamListener(
    (info, _) {
      stream.removeListener(hoerer);
      if (!fertig.isCompleted) {
        fertig.complete((breite: info.image.width, hoehe: info.image.height));
      }
    },
    onError: (Object fehler, StackTrace? stapel) {
      stream.removeListener(hoerer);
      if (!fertig.isCompleted) fertig.completeError(fehler, stapel);
    },
  );
  stream.addListener(hoerer);
  return fertig.future;
}

/// Das `RenderImage` unter dem `Image`-[element] (das RenderObject seines
/// `RawImage`) – es hält das dekodierte Bild, das auf dem Bildschirm liegt.
RenderImage? _renderImageVon(Element element) {
  RenderImage? gefunden;
  void suche(Element e) {
    e.visitChildren((c) {
      if (c.widget is RawImage) {
        gefunden = c.renderObject as RenderImage;
      } else {
        suche(c);
      }
    });
  }

  suche(element);
  return gefunden;
}

/// Prüft die großen Grafiken des aktuellen Bildschirms (siehe Dateikopf) und
/// liefert sie mit der Größe ihrer dekodierten Bilder. [ebenenMin] ist die
/// Zahl der Charakter-Ebenen, die mindestens auf dem Bildschirm stehen
/// müssen (0: kein Charakter auf diesem Bildschirm verlangt). Ein
/// Bildschirmfoto ([foto]) entsteht nach `build/abnahme-bilder/` und lässt
/// keinen Test scheitern.
Future<_Bildschirm> _pruefeGrafiken(
  WidgetTester tester,
  String bildschirm, {
  String? foto,
  int ebenenMin = 4,
}) async {
  final waechter = LayoutWaechter();
  addTearDown(waechter.stoppen);

  await pumpeFuerGolden(tester);

  final grafiken = _grosseGrafiken(tester);
  final dekodiert = <_Grafik, _Pixel>{};

  // Dekorationsbilder (Hintergrund) haben kein `Image`-Element: dieselbe
  // Quelle mit derselben Geräte-Konfiguration wie auf dem Bildschirm auflösen
  // liefert dasselbe dekodierte Bild.
  await tester.runAsync(() async {
    for (final grafik in grafiken.where((g) => g.dekoration)) {
      dekodiert[grafik] = await _aufgeloest(
        grafik.quelle,
        createLocalImageConfiguration(grafik.element),
      );
    }
  });
  await tester.pump();

  // `Image`-Elemente: das Bild, das ihr RawImage gerade zeigt.
  for (final grafik in grafiken.where((g) => !g.dekoration)) {
    final render = _renderImageVon(grafik.element);
    final bild = render?.image;
    dekodiert[grafik] = bild == null
        ? (breite: 0, hoehe: 0)
        : (breite: bild.width, hoehe: bild.height);
  }

  final dpr = tester.view.devicePixelRatio;
  final hintergruende = grafiken.where((g) => g.istHintergrund);
  final ebenen = grafiken.where((g) => !g.istHintergrund);
  final befunde = <String>[];
  if (hintergruende.isEmpty) {
    befunde.add('Der Weltraum-Hintergrund steht nicht auf dem Bildschirm.');
  }
  if (ebenen.length < ebenenMin) {
    befunde.add(
      'Es stehen nur ${ebenen.length} Charakter-Ebene(n) auf dem Bildschirm '
      '(mindestens $ebenenMin erwartet).',
    );
  }

  var bytes = 0;
  var vollBytes = 0;
  for (final grafik in grafiken) {
    final original = grafik.istHintergrund
        ? _hintergrundOriginal
        : _ebenenOriginal;
    final art = grafik.istHintergrund
        ? 'Der Weltraum-Hintergrund'
        : 'Die Charakter-Ebene ${grafik.pfad}';
    vollBytes += original.breite * original.hoehe * 4;

    final quelle = grafik.quelle;
    if (quelle is! ResizeImage) {
      befunde.add('$art wird als ${quelle.runtimeType} in voller Größe geladen.');
      continue;
    }
    if (quelle.width == null || quelle.height == null) {
      befunde.add('$art: ResizeImage ohne Größenangabe (cacheWidth/cacheHeight fehlen).');
      continue;
    }
    final massstab = quelle.useLogicalSize ? dpr : 1.0;
    final angegeben = (
      breite: quelle.width! * massstab,
      hoehe: quelle.height! * massstab,
    );
    if (angegeben.breite > original.breite ||
        angegeben.hoehe > original.hoehe) {
      befunde.add(
        '$art: Größenangabe ${quelle.width}×${quelle.height} ist größer als '
        'das Original ${original.breite}×${original.hoehe} (keine Begrenzung).',
      );
    }

    final ist = dekodiert[grafik]!;
    if (ist.breite == 0 || ist.hoehe == 0) {
      befunde.add('$art hat kein dekodiertes Bild – die Fläche bliebe leer.');
      continue;
    }
    bytes += ist.breite * ist.hoehe * 4;

    // Angezeigte Größe in Pixeln: Die Grafik füllt [flaeche] (dp × DPR); der
    // quadratische Hintergrund füllt mit cover den Screen über dessen
    // längere Seite. Gedeckelt auf das Original.
    final angezeigtBreite =
        (grafik.istHintergrund
            ? grafik.flaeche.longestSide
            : grafik.flaeche.width) *
        dpr;
    final angezeigtHoehe =
        (grafik.istHintergrund
            ? grafik.flaeche.longestSide
            : grafik.flaeche.height) *
        dpr;
    final sollBreite = math.min(angezeigtBreite, original.breite.toDouble());
    final sollHoehe = math.min(angezeigtHoehe, original.hoehe.toDouble());
    if ((ist.breite - sollBreite).abs() > 1.5 ||
        (ist.hoehe - sollHoehe).abs() > 1.5) {
      befunde.add(
        '$art ist ${ist.breite}×${ist.hoehe} px dekodiert, steht aber auf '
        '${angezeigtBreite.toStringAsFixed(0)}×'
        '${angezeigtHoehe.toStringAsFixed(0)} px – erwartet '
        '${sollBreite.toStringAsFixed(0)}×${sollHoehe.toStringAsFixed(0)} px '
        '(Anzeigegröße, höchstens das Original).',
      );
    }
    final seitenverhaeltnis = original.breite / original.hoehe;
    if ((ist.breite / ist.hoehe - seitenverhaeltnis).abs() > 0.03) {
      befunde.add(
        '$art ist ${ist.breite}×${ist.hoehe} px dekodiert – das '
        'Seitenverhältnis $seitenverhaeltnis der Datei bleibt nicht erhalten.',
      );
    }
  }

  final assetFehler = waechter.gefunden
      .where((f) => f.contains('nable to load asset'))
      .toList();
  waechter.pruefen();
  expect(
    assetFehler,
    isEmpty,
    reason:
        '$bildschirm: Grafik nicht im Bündel gefunden („Unable to load '
        'asset“): $assetFehler',
  );
  expect(
    befunde,
    isEmpty,
    reason:
        '$bildschirm – AK18: Große Grafiken in Anzeigegröße dekodiert, '
        'als ResizeImage mit Begrenzung: ${befunde.join(' ')}',
  );
  // Die Maße fürs Protokoll: welche dekodierten Größen stehen auf dem
  // Bildschirm (eine Zeile je Bildschirm).
  final groessen = <String, int>{};
  for (final grafik in grafiken) {
    final ist = dekodiert[grafik]!;
    if (ist.breite == 0) continue;
    final art = grafik.istHintergrund ? 'Hintergrund' : 'Ebene';
    final schluessel = '$art ${ist.breite}×${ist.hoehe} px';
    groessen[schluessel] = (groessen[schluessel] ?? 0) + 1;
  }
  // Zur Information (Leistungsziel des Entwurfs: alle sichtbaren Bilder
  // zusammen höchstens 32 MB): Grafikspeicher aller sichtbaren Bilder –
  // dieselbe Datei in derselben Größe zählt einmal, wie im Bild-Cache.
  final quellen = <ImageProvider<Object>>{
    for (final grafik in grafiken) grafik.quelle,
  };
  var sichtbarBytes = bytes;
  for (final element in find.byType(Image).evaluate()) {
    final quelle = (element.widget as Image).image;
    if (!quellen.add(quelle)) continue;
    final bild = _renderImageVon(element)?.image;
    if (bild != null) sichtbarBytes += bild.width * bild.height * 4;
  }
  await tester.runAsync(() async {
    for (final element in sichtbareDekorationsbilder(tester)) {
      final box = element.widget as DecoratedBox;
      final quelle = (box.decoration as BoxDecoration).image!.image;
      if (!quellen.add(quelle)) continue;
      final groesse = await _aufgeloest(
        quelle,
        createLocalImageConfiguration(element),
      );
      sichtbarBytes += groesse.breite * groesse.hoehe * 4;
    }
  });
  debugPrint(
    'AK18 $bildschirm: '
    '${groessen.entries.map((e) => e.value > 1 ? '${e.key} ×${e.value}' : e.key).join(', ')}'
    ' – große Grafiken zusammen ${(bytes / 1e6).toStringAsFixed(1)} MB statt '
    '${(vollBytes / 1e6).toStringAsFixed(1)} MB in voller Größe; alle '
    'sichtbaren Bilder zusammen '
    '${(sichtbarBytes / 1e6).toStringAsFixed(1)} MB.',
  );

  if (foto != null) await _fotografieren(tester, foto);
  return _Bildschirm(grafiken: grafiken, dekodiert: dekodiert);
}

/// Bildschirmfoto des aktuellen Bildschirms nach `build/abnahme-bilder/` –
/// kein Prüfkriterium, ein misslungenes Foto lässt keinen Test scheitern.
Future<void> _fotografieren(WidgetTester tester, String name) async {
  try {
    await pumpeFuerGolden(tester);
    await expectLater(
      find.byType(MuenzRaketeApp),
      matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
    );
  } catch (fehler) {
    debugPrint('Bildschirmfoto „$name“ konnte nicht entstehen: $fehler');
  }
}
