import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helfer/bekannte_befunde.dart' show ausnahmen;
import '../helfer/pruefgroessen.dart';
import '../helfer/screen_pruefer.dart'
    show ortOeffnen, pruefeScreen, spielOeffnen;
import '../ui/helpers/spiel_oeffnen.dart'
    show
        bankOeffnen,
        belohnungOeffnen,
        einkaufsladenBezahlenOeffnen,
        einkaufsladenWechselgeldOeffnen,
        erstenCharakterErstellen,
        garderobeAngezogenOeffnen,
        garderobeOeffnen,
        geldstadtFachOeffnen,
        geldstadtTippOeffnen,
        levelFeierOeffnen,
        sparabenteuerFortschrittOeffnen,
        sparabenteuerTippOeffnen,
        sparzielFeierOeffnen,
        weltMitFortschrittOeffnen;
import 'ui2t2_ap8_kit.dart' show FehlerKette, zeilenZahl;
import 'ui_kit.dart';
import 'ui2t2_ap9_kit.dart';
import 'ui2t2_kit.dart';

/// Ein gespielter Ablauf (AP9): [spielen] startet eine frische App und
/// navigiert wie ein Kind bis zum Screen-Zustand; [modal] benennt einen
/// offenen Dialog (Ausnahme von Kriterium 4); [fotoGroesse] nennt die
/// Prüfgröße, in der ein Bildschirmfoto entsteht.
class Ablauf {
  const Ablauf(this.name, this.spielen, {this.modal, this.fotoGroesse});

  /// Kurzname (Testname, Bildname).
  final String name;

  /// Startet eine frische App und navigiert bis zum Screen-Zustand.
  final Future<void> Function(WidgetTester tester) spielen;

  /// Finder des offenen modalen Dialogs, sonst `null`.
  final Finder? modal;

  /// Prüfgröße, in der ein Bildschirmfoto `ap9-<name>-<größe>.png` entsteht
  /// (höchstens acht je Paket); `null` für kein Foto.
  final String? fotoGroesse;
}

/// Abnahme der UI-Überholung 2 – Teil 2, AP9: Übrige Screens gegenprüfen.
///
/// Ziel des Pakets: „Auch auf allen nicht eigens genannten Screens gilt: kein
/// Wortumbruch im Wort, kein Abschneiden, keine Überlappung.“
///
/// Akzeptanzkriterien (alle Screens in allen vier Prüfgrößen):
///
/// 2. „Jeder Zeilenumbruch jedes sichtbaren Textes liegt an einer Wortgrenze,
///    nie zwischen zwei Buchstaben.“ [test]
/// 3. „Kein sichtbarer Text wird abgeschnitten (keine Ellipse, kein
///    Überschreiten von maxLines).“ [test]
/// 4. „Sichtbare Texte, Bilder, Karten, Knöpfe, Kosmo-Leiste und Kopfzeile
///    überlappen sich nicht, auch nicht mit Deko; Ausnahmen nur für bewusst
///    gestapelte Inhalte innerhalb einer Karte und modale Dialoge über dem
///    Abdunkler.“ [test]
///
/// Gespielt wird wie ein Kind, das die App durchwandert – jeder Ablauf ein
/// Weg über die echte Oberfläche (tippen, ziehen), in allen vier Prüfgrößen
/// (800×1280, 1200×1920, 1280×800, 1920×1200), nach Ende aller Animationen:
///
/// - Erster Start (Gestaltung), Start mit Spielstand (Begrüßung – die Rakete
///   ragte bis AP9 in den Begrüßungstext), Spielwelt mit langen Zahlen
///   (Level 13 · 95/100 XP, 123,45 €), Garderobe gesperrt, freigeschaltet und
///   mit angezogenem Hut;
/// - die drei Orte (Geldstadt, Einkaufsladen, Bank – leer, viel Geld);
/// - die drei Minispiele am Anfang und in ihren Zwischenständen: Regal-Fächer
///   und Tipp nach falscher Kiste (Geldstadt), Ware gewählt und Wechselgeld
///   (Einkaufsladen), Fortschritt und abgelehnte Münze (Sparabenteuer);
/// - die Feiern als modale Dialoge: Sparziel-Feier, Level-Feier, Belohnung.
///
/// Zwei unabhängige Messungen müssen beide stimmig sein:
///
/// 1. **Das Abnahme-Kit** (`ui2t2_ap9_kit.dart`) geht selbst durch die
///    gelegten Texte, Bilder und Bedienelemente: Zeilenumbrüche an den
///    Auswahl-Boxen, Abschneiden an Ellipse, Boxbreite, beschnittener
///    Vorfahre und Bildschirmrand, Überlappung an den Zeichenflächen und
///    Bild-Rechtecken (Drehung der Rakete eingerechnet) – ohne den Prüfer der
///    Entwicklung.
/// 2. **Der Screen-Prüfer der Entwicklung** (`test/helfer/screen_pruefer.dart`)
///    meldet auf demselben Screen nichts zu Wortumbruch, Abschneiden oder
///    Überlappung.
///
/// Dazu bleiben die funktionalen Regeln unverändert streng: jedes Bedienelement
/// sichtbar, unverdeckt, mindestens 48 dp, keine zwei überlappen sich.
///
/// Zwei Abläufe sind zusätzlich am konkreten Fehler aus dem Issue gespiegelt:
/// die Rakete der Start-Begrüßung gegen den Begrüßungstext, und der Rest-Betrag
/// der Sparziel-Karte im Sparabenteuer gegen den Fortschrittsbalken.
///
/// Bildschirmfotos (kein Prüfkriterium) landen in `build/abnahme-bilder/`.
void main() {
  // Bildschirmfotos werden geschrieben, nicht verglichen (kein Kriterium).
  autoUpdateGoldenFiles = true;

  Finder key(String schluessel) => find.byKey(Key(schluessel));

  /// Start-Screen mit vorhandenem Spielstand: Welt → Haus-Knopf → Begrüßung.
  Future<void> startBegruessung(WidgetTester tester) async {
    await appStarten(tester);
    await erstenCharakterErstellen(tester);
    await tester.tap(key('welt_zurueck_button'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      key('start_button'),
      findsOneWidget,
      reason: 'Der Haus-Knopf der Spielwelt führt zurück zum Start.',
    );
    expect(
      find.text('Schön, dass du wieder da bist!'),
      findsOneWidget,
      reason: 'Mit Spielstand begrüßt der Start das Kind.',
    );
  }

  /// Die Ablauf-Liste: jeder nicht eigens genannte Screen der App und die
  /// Zwischenstände, in denen ein Screen nach einem Griff anders aussieht.
  final ablaeufe = <Ablauf>[
    Ablauf('start-erstellung', appStarten),
    Ablauf(
      'start-begruessung',
      startBegruessung,
      fotoGroesse: 'quer_1920x1200',
    ),
    Ablauf('welt-fortschritt', weltMitFortschrittOeffnen),
    Ablauf('garderobe-gesperrt', garderobeOeffnen),
    Ablauf(
      'garderobe-freigeschaltet',
      (t) => garderobeOeffnen(t, xp: 120, sterne: 12),
    ),
    Ablauf(
      'garderobe-angezogen',
      garderobeAngezogenOeffnen,
      fotoGroesse: 'hoch_800x1280',
    ),
    Ablauf('ort-geldstadt', (t) => ortOeffnen(t, 'geldstadt')),
    Ablauf('ort-einkaufsladen', (t) => ortOeffnen(t, 'einkaufsladen')),
    Ablauf('ort-bank', bankOeffnen),
    Ablauf('ort-bank-leer', (t) => bankOeffnen(t, taschengeldCent: 0)),
    Ablauf(
      'ort-bank-viel-geld',
      (t) => bankOeffnen(t, taschengeldCent: 12345, sparschweinCent: 420),
      fotoGroesse: 'hoch_800x1280',
    ),
    Ablauf('spiel-geldstadt', (t) => spielOeffnen(t, 'geldstadt_sortieren')),
    Ablauf(
      'spiel-geldstadt-fach',
      geldstadtFachOeffnen,
      fotoGroesse: 'hoch_800x1280',
    ),
    Ablauf('spiel-geldstadt-tipp', geldstadtTippOeffnen),
    Ablauf(
      'spiel-einkaufsladen',
      (t) => spielOeffnen(t, 'einkaufsladen_bezahlen'),
    ),
    Ablauf('spiel-einkaufsladen-gewaehlt', einkaufsladenBezahlenOeffnen),
    Ablauf('spiel-einkaufsladen-wechselgeld', einkaufsladenWechselgeldOeffnen),
    Ablauf(
      'spiel-sparabenteuer',
      (t) => spielOeffnen(t, 'sparabenteuer_werfen'),
    ),
    Ablauf(
      'spiel-sparabenteuer-fortschritt',
      sparabenteuerFortschrittOeffnen,
      fotoGroesse: 'hoch_800x1280',
    ),
    Ablauf('spiel-sparabenteuer-tipp', sparabenteuerTippOeffnen),
    Ablauf(
      'sparziel-feier',
      sparzielFeierOeffnen,
      modal: key('sparziel_feier'),
      fotoGroesse: 'quer_1280x800',
    ),
    Ablauf('levelup-feier', levelFeierOeffnen, modal: key('levelup_feier')),
    Ablauf('belohnung', belohnungOeffnen, modal: key('belohnung')),
  ];

  /// Die drei Kriterien auf dem aktuellen Screen – unabhängige Messung des
  /// Kits plus Gegenprobe durch den Screen-Prüfer der Entwicklung.
  Future<void> pruefeAlles(
    WidgetTester tester,
    Ablauf ablauf,
    String wo,
  ) async {
    // Unabhängige Messung des Abnahme-Kits – nicht ins Leere: Auf jedem
    // Screen stehen Texte und Bedienelemente, die es zu prüfen gilt.
    final elemente = sammleSichtbare(tester);
    expect(
      elemente.where((e) => e.istText),
      isNotEmpty,
      reason:
          '$wo: Auf dem Screen steht Text, sonst prüft Kriterium 2/3 nichts.',
    );
    expect(
      elemente.where((e) => e.art == SichtbarArt.knopf),
      isNotEmpty,
      reason: '$wo: Auf dem Screen gibt es Bedienelemente.',
    );
    final befunde = [
      ...wortumbruchBefunde(tester, wo: wo),
      ...abgeschnittenBefunde(tester, wo: wo),
      ...ueberlappungsBefunde(tester, wo: wo, modal: ablauf.modal),
    ];
    expect(
      befunde,
      isEmpty,
      reason: '$wo – Kriterien 2, 3, 4: ${befunde.join(' | ')}',
    );

    // Funktionale Regeln bleiben streng: jedes Bedienelement sichtbar,
    // unverdeckt, ≥ 48 dp; keine zwei überlappen sich (Kriterium 4 für
    // Knöpfe).
    pruefeBedienbarkeit(tester, bereich: ablauf.modal);
    pruefeKeineUeberlappung(tester, bereich: ablauf.modal);

    // Gegenprobe: Der Screen-Prüfer der Entwicklung meldet zu den drei
    // Kriterien nichts.
    final pruefer = await pruefeScreen(
      tester,
      screen: ablauf.name,
      modal: ablauf.modal,
    );
    // Die dokumentierten Ausnahmen (Füllbalken im Sparschwein-Baustein,
    // Kosmo-Figur und Sprechblase als Einheit) gelten auch hier – sie sind
    // bewusst gestapelte Inhalte innerhalb eines Bausteins (Kriterium 4/5).
    final relevant = pruefer
        .where(
          (b) =>
              const {
                'wortumbruch',
                'abgeschnitten',
                'ueberlappung',
              }.contains(b.art) &&
              !ausnahmen.containsKey(b.schluessel),
        )
        .toList();
    expect(
      relevant,
      isEmpty,
      reason: '$wo – der Screen-Prüfer meldet: ${relevant.join('; ')}',
    );
  }

  group('AK2, AK3, AK4 Übrige Screens', () {
    for (final ablauf in ablaeufe) {
      testWidgets(
        '${ablauf.name}: kein Wortumbruch im Wort, nichts abgeschnitten, nichts überlappt – in allen vier Prüfgrößen',
        (tester) async {
          for (final groesse in pruefgroessen) {
            alsAufloesung(tester, groesse.groesse);
            final kette = FehlerKette();
            addTearDown(kette.stoppen);

            await ablauf.spielen(tester);
            await pumpeFuerGolden(tester);

            await pruefeAlles(
              tester,
              ablauf,
              '${ablauf.name} (${groesse.name})',
            );
            kette.pruefen();

            if (ablauf.fotoGroesse == groesse.name) {
              await fotografieren(tester, 'ap9-${ablauf.name}-${groesse.name}');
            }
          }
        },
      );
    }
  });

  group('Start-Begrüßung: Rakete frei vom Begrüßungstext (Fehler aus AP9)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'App mit Spielstand öffnen → Haus-Knopf → Rakete und „Schön, dass du wieder da bist!“ überlappen sich nicht → „Los geht\'s!“ → Spielwelt — ${groesse.name}',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final kette = FehlerKette();
          addTearDown(kette.stoppen);

          await startBegruessung(tester);
          await pumpeFuerGolden(tester);

          // Die große Rakete der Begrüßung (180 dp, geneigt): das höchste
          // Kosmo-Bild des Screens (das kleine ist das Logo neben dem Titel).
          final elemente = sammleSichtbare(tester);
          final raketen =
              elemente
                  .where((s) => s.istBild && s.name == 'Bild(kosmo.png)')
                  .toList()
                ..sort((a, b) => b.voll!.height.compareTo(a.voll!.height));
          expect(
            raketen.length,
            greaterThanOrEqualTo(2),
            reason: 'Logo-Rakete neben „MünzRakete“ und große Rakete der Begrüßung.',
          );
          final rakete = raketen.first;
          final text = elemente.firstWhere(
            (s) => s.text == 'Schön, dass du wieder da bist!',
          );
          expect(
            ueberlappenSichtbar(rakete.rect, text.rect),
            isFalse,
            reason:
                'Die geneigte Rakete ${rakete.rect} ragt in den Begrüßungstext '
                '${text.rect} (vor AP9 3 dp) – Kriterium 4.',
          );
          expect(
            text.rect.top - rakete.rect.bottom,
            greaterThan(0),
            reason: 'Zwischen Rakete und Begrüßungstext bleibt sichtbar Luft.',
          );

          // Der ganze Screen: nichts abgeschnitten, nichts überlappt.
          await pruefeAlles(
            tester,
            ablaeufe[1],
            'Start-Begrüßung (${groesse.name})',
          );

          if (groesse.name == 'hoch_800x1280' ||
              groesse.name == 'quer_1280x800') {
            await fotografieren(
              tester,
              'ap9-start-begruessung-${groesse.name}',
            );
          }

          // Weiter wie ein Kind: „Los geht's!“ → Spielwelt.
          await tester.tap(key('start_button'));
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            key('welt_zurueck_button'),
            findsOneWidget,
            reason: '„Los geht\'s!“ startet in die Spielwelt.',
          );
          kette.pruefen();
        },
      );
    }
  });

  group('Sparabenteuer: Rest-Betrag der Sparziel-Karte lesbar (Fehler aus AP9)', () {
    for (final groesse in pruefgroessen) {
      testWidgets(
        'Bank → Sparabenteuer → 2 € ins Schwein → „noch 1,00 €“ vollständig und vom Balken nicht überdeckt → letzte Münze → Belohnung — ${groesse.name}',
        (tester) async {
          alsAufloesung(tester, groesse.groesse);
          final kette = FehlerKette();
          addTearDown(kette.stoppen);

          await sparabenteuerFortschrittOeffnen(tester);
          await pumpeFuerGolden(tester);
          final wo = 'Sparabenteuer (${groesse.name})';

          // Der Rest-Betrag: da, vollständig, eine Zeile, nicht überdeckt.
          final rest = key('sparziel_rest');
          expect(
            rest,
            findsOneWidget,
            reason: 'Die Sparziel-Karte zeigt, was noch fehlt.',
          );
          expect(
            find.text('noch 1,00 €'),
            findsOneWidget,
            reason: '2 € im Schwein, Ziel 3 € (Stufe 6–7, Annahme A2).',
          );
          final restAbsatz = tester.renderObject<RenderParagraph>(
            find.descendant(of: rest, matching: find.byType(RichText)),
          );
          expect(
            restAbsatz.didExceedMaxLines,
            isFalse,
            reason: '$wo: Der Rest-Betrag ist nicht abgekürzt (Kriterium 3).',
          );
          expect(
            restAbsatz.textSize.width,
            lessThanOrEqualTo(restAbsatz.size.width + toleranz),
            reason: '$wo: Der Rest-Betrag passt in seine Box (Kriterium 3).',
          );
          expect(
            zeilenZahl(restAbsatz),
            1,
            reason: '$wo: Der Rest-Betrag steht in einer Zeile.',
          );
          // Der Fortschrittsbalken: der ClipRRect unter der Sparziel-Karte.
          final balken = find.descendant(
            of: key('runden_ziel'),
            matching: find.byType(ClipRRect),
          );
          expect(
            balken,
            findsOneWidget,
            reason: '$wo: Die Karte trägt den Fortschrittsbalken.',
          );
          final balkenRect = tester.getRect(balken);
          final restRect = tester.getRect(rest);
          expect(
            ueberlappenSichtbar(balkenRect, restRect),
            isFalse,
            reason:
                '$wo: Der Fortschrittsbalken $balkenRect überdeckt '
                '„noch 1,00 €“ $restRect (Kriterium 4; Issue: „wirkte '
                'abgeschnitten“).',
          );
          // Lesbar wie der Kartenname „Sparziel“: derselbe Textstil (Größe
          // und Farbe) – in der Primärfarbe las er sich auf dem dunklen Glas
          // kaum (Issue).
          final kartenName = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text('Sparziel'),
              matching: find.byType(RichText),
            ),
          );
          expect(
            restAbsatz.text.style?.fontSize,
            kartenName.text.style?.fontSize,
            reason: '$wo: Der Rest-Betrag ist so groß wie der Kartenname.',
          );
          expect(
            restAbsatz.text.style?.color,
            kartenName.text.style?.color,
            reason:
                '$wo: Der Rest-Betrag steht so hell wie der Kartenname auf '
                'dem dunklen Glas (vor AP9 Primärfarbe, kaum lesbar).',
          );

          // Der ganze Screen: nichts abgeschnitten, nichts überlappt.
          await pruefeAlles(
            tester,
            ablaeufe.firstWhere(
              (a) => a.name == 'spiel-sparabenteuer-fortschritt',
            ),
            wo,
          );

          // Weiter wie ein Kind: die letzte Münze (1 €) ins Schwein →
          // das Ziel ist erreicht, die Belohnung erscheint.
          await ziehe(
            tester,
            key('geldstueck_100'),
            key('sparschwein_einzahlen'),
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(
            key('belohnung'),
            findsOneWidget,
            reason: 'Mit 3 € ist das Ziel voll – die Belohnung erscheint.',
          );
          await pumpeFuerGolden(tester);
          await pruefeAlles(
            tester,
            ablaeufe.firstWhere((a) => a.name == 'belohnung'),
            'Belohnung nach dem Sparabenteuer (${groesse.name})',
          );
          kette.pruefen();
        },
      );
    }
  });
}
