import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_kit.dart';
import 'ui2t2_kit.dart';

/// Mess-Kit für die Abnahme der UI-Überholung 2 – Teil 2, AP9: die übrigen
/// Screens gegen Wortumbrüche im Wort (Kriterium 2), Abschneiden
/// (Kriterium 3) und Überlappung (Kriterium 4).
///
/// Alles hier misst unabhängig vom Screen-Prüfer der Entwicklung
/// (`test/helfer/screen_pruefer.dart`) an den gelegten Texten, Bildern und
/// Bedienelementen der echten App – nur die Schlüssel, über die ein Kind die
/// Elemente sieht, und die Render-Objekte. Was das Kit sieht, muss der Prüfer
/// melden; umgekehrt darf der Prüfer nichts melden, ohne dass das Kit einen
/// Grund sieht.
///
/// Inhalt:
/// - [Sichtbar] / [sammleSichtbare]: die sichtbaren Elemente eines Screens –
///   Texte (Fläche der gezeichneten Zeichen), Bilder (inkl. Deko wie Rakete,
///   Kosmo, Charakter-Ebenen), Knöpfe und Zieh-Ziele.
/// - [wortumbruchBefunde]: Kriterium 2 – jeder Zeilenumbruch an einer
///   Wortgrenze.
/// - [abgeschnittenBefunde]: Kriterium 3 – keine Ellipse, kein Überschreiten
///   von `maxLines`, kein Wort über der Box, kein beschnittener Text.
/// - [ueberlappungsBefunde]: Kriterium 4 – sichtbare Texte, Bilder, Knöpfe
///   überlappen sich nicht; Ausnahmen nur für gestapelten Inhalt
///   (Vorfahren-Beziehung), Bild-Ebenen derselben Grafik und den modalen
///   Dialog über dem Abdunkler.

/// Kantentoleranz der Messungen in dp (wie die übrigen Kits).
const double toleranz = 0.5;

/// Art eines sichtbaren Elements.
enum SichtbarArt { text, bild, knopf }

/// Ein sichtbares Element des aktuellen Screens.
class Sichtbar {
  const Sichtbar({
    required this.element,
    required this.name,
    required this.art,
    required this.rect,
    this.voll,
    this.text,
  });

  final Element element;

  /// Name für Meldungen: `Text(„…“)`, `Bild(datei.png)`, `Knopf(Typ key)`.
  final String name;

  final SichtbarArt art;

  /// Sichtbares Rechteck in globalen logischen Pixeln – auf ausschneidende
  /// Vorfahren (Clip, Viewport) und den Bildschirm begrenzt.
  final Rect rect;

  /// Rechteck ohne Beschriftung (zum Erkennen von Abschneiden); bei Knöpfen
  /// dasselbe wie [rect].
  final Rect? voll;

  /// Klartext bei Texten, sonst `null`.
  final String? text;

  bool get istText => art == SichtbarArt.text;
  bool get istBild => art == SichtbarArt.bild;
}

/// Logische Größe des Bildschirms.
Rect bildschirm(WidgetTester tester) =>
    Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);

/// Globales Rechteck eines Render-Kastens, Transformationen (Drehung der
/// Rakete, Skalierung) eingerechnet; `null` bei unendlichen Maßen.
Rect? globalesRect(RenderObject ro) {
  if (ro is! RenderBox || !ro.hasSize || ro.size.isEmpty) return null;
  final rect = MatrixUtils.transformRect(
    ro.getTransformTo(null),
    Offset.zero & ro.size,
  );
  return rect.isFinite ? rect : null;
}

/// Begrenzt [voll] auf die ausschneidenden Vorfahren von [ro] (Clip und
/// Viewport) und – mit [aufBildschirm] – auf den Bildschirm. `null`, wenn
/// nichts sichtbar bleibt oder ein Vorfahre das Element unsichtbar macht
/// (Offstage, Deckkraft 0).
Rect? begrenztAufSicht(
  WidgetTester tester,
  RenderObject ro,
  Rect voll, {
  bool aufBildschirm = true,
}) {
  var rect = voll;
  RenderObject? p = ro.parent;
  while (p != null) {
    if (p is RenderOpacity && p.opacity == 0) return null;
    if (p is RenderAnimatedOpacity && p.opacity.value == 0) return null;
    if (p is RenderOffstage && p.offstage) return null;
    if (p is RenderSliverOffstage && p.offstage) return null;
    if (p is RenderClipRect ||
        p is RenderClipRRect ||
        p is RenderClipOval ||
        p is RenderClipPath ||
        p is RenderAbstractViewport) {
      final r = globalesRect(p);
      if (r != null) rect = rect.intersect(r);
    }
    p = p.parent;
  }
  if (aufBildschirm) rect = rect.intersect(bildschirm(tester));
  if (rect.width <= toleranz || rect.height <= toleranz) return null;
  return rect;
}

/// Hat [element] einen Widget-Vorfahren der Art [typ] (z. B. `Scrollable`)?
bool hatVorfahren(Element element, Type typ) {
  var gefunden = false;
  element.visitAncestorElements((a) {
    if (a.widget.runtimeType == typ) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Der nächste `Stack`-Vorfahre von [element] (die Ebene, in der Grafiken
/// gestapelt werden), sonst `null`.
Element? stapelVorfahre(Element element) {
  Element? stapel;
  element.visitAncestorElements((a) {
    if (a.widget is Stack) {
      stapel = a;
      return false;
    }
    return true;
  });
  return stapel;
}

/// Ist [knoten] ein Nachfahre von [vorfahre] im Element-Baum?
bool istNachfahreVon(Element knoten, Element vorfahre) {
  var gefunden = false;
  knoten.visitAncestorElements((e) {
    if (identical(e, vorfahre)) {
      gefunden = true;
      return false;
    }
    return true;
  });
  return gefunden;
}

/// Decken sich zwei Rechtecke fast vollständig (≥ 98 % des kleineren)?
bool fastGleich(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  if (schnitt.isEmpty) return false;
  final kleinere = a.width * a.height <= b.width * b.height ? a : b;
  return schnitt.width * schnitt.height >=
      0.98 * kleinere.width * kleinere.height;
}

/// Liegt [innen] vollständig in [außen] (mit Kantentoleranz)?
bool enthaelt(Rect aussen, Rect innen) =>
    aussen.left <= innen.left + toleranz &&
    aussen.top <= innen.top + toleranz &&
    aussen.right >= innen.right - toleranz &&
    aussen.bottom >= innen.bottom - toleranz;

/// Schneiden sich zwei Rechtecke sichtbar (mehr als die Kantentoleranz)?
bool ueberlappenSichtbar(Rect a, Rect b) {
  final schnitt = a.intersect(b);
  return !schnitt.isEmpty &&
      schnitt.width > toleranz &&
      schnitt.height > toleranz;
}

/// Abstand zweier sich nicht überlappender Rechtecke: nur horizontal versetzt
/// → dx, nur vertikal → dy, diagonal → Ecken-Abstand; negativ bei Überlappung
/// (Betrag = Tiefe des Schnitts auf einer Achse).
double abstandZwischen(Rect a, Rect b) {
  final dx = math.max(b.left - a.right, a.left - b.right);
  final dy = math.max(b.top - a.bottom, a.top - b.bottom);
  if (dx >= 0 && dy >= 0) return math.sqrt(dx * dx + dy * dy);
  return math.max(dx, dy);
}

/// Alle sichtbaren Elemente des aktuellen Screens.
///
/// - **Texte:** jeder gebaute Absatz (`RichText`) mit Inhalt. Horizontal zählt
///   die Fläche der gezeichneten Zeichen (Auswahl-Boxen von Flutter) – ein
///   zentrierter Text in einer breiten Box zählt nur, soweit er geschrieben
///   steht; vertikal der Layout-Kasten der Zeile(n) – die Auswahl-Boxen
///   folgen den Schriftmaßen und ragen über die Zeile hinaus, oben und unten
///   ist dort nur Luft.
/// - **Bilder:** jedes `Image` (Orts-Grafiken, Münzen, Kosmo, Rakete,
///   Charakter-Ebenen), mit Drehung und Skalierung.
/// - **Knöpfe:** alle interaktiven Elemente (Kit `sammleInteraktive`), auch
///   Zieh-Stücke und Ablage-Ziele der Minispiele, begrenzt auf den
///   sichtbaren Teil (ein halb herausgescrolltes Element zählt nur, soweit
///   es zu sehen ist).
List<Sichtbar> sammleSichtbare(WidgetTester tester) {
  final sichtbar = <Sichtbar>[];

  for (final fund in sammleTexte(tester)) {
    final ro = fund.paragraph;
    final kasten = globalesRect(ro);
    if (kasten == null) continue;
    double? links;
    double? rechts;
    for (final box in ro.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: fund.text.length),
    )) {
      final r = MatrixUtils.transformRect(
        ro.getTransformTo(null),
        Rect.fromLTRB(box.left, box.top, box.right, box.bottom),
      );
      links = links == null ? r.left : math.min(links, r.left);
      rechts = rechts == null ? r.right : math.max(rechts, r.right);
    }
    if (links == null || rechts == null) continue;
    final voll = Rect.fromLTRB(links, kasten.top, rechts, kasten.bottom);
    final rect = begrenztAufSicht(tester, ro, voll);
    if (rect == null) continue;
    sichtbar.add(
      Sichtbar(
        element: fund.element,
        name: 'Text(„${fund.kurz}“)',
        art: SichtbarArt.text,
        rect: rect,
        voll: voll,
        text: fund.text,
      ),
    );
  }

  for (final element in find.byType(Image).evaluate()) {
    final ro = element.renderObject;
    if (ro == null) continue;
    final voll = globalesRect(ro);
    if (voll == null) continue;
    final rect = begrenztAufSicht(tester, ro, voll);
    if (rect == null) continue;
    final quelle = (element.widget as Image).image;
    final name = quelle is AssetImage ? quelle.assetName.split('/').last : '?';
    sichtbar.add(
      Sichtbar(
        element: element,
        name: 'Bild($name)',
        art: SichtbarArt.bild,
        rect: rect,
        voll: voll,
      ),
    );
  }

  for (final ziel in sammleInteraktive(tester)) {
    final ro = ziel.element.renderObject;
    if (ro == null) continue;
    final rect = begrenztAufSicht(tester, ro, ziel.rect);
    if (rect == null) continue;
    sichtbar.add(
      Sichtbar(
        element: ziel.element,
        name: 'Knopf(${ziel.name})',
        art: SichtbarArt.knopf,
        rect: rect,
      ),
    );
  }
  return sichtbar;
}

/// Befunde zu Kriterium 2 – „Jeder Zeilenumbruch jedes sichtbaren Textes liegt
/// an einer Wortgrenze, nie zwischen zwei Buchstaben“ – leer, wenn in Ordnung.
/// Gemessen an den Auswahl-Boxen der gelegten Zeilen (Kit `brichtImWortUm`,
/// unabhängig vom Verfahren des Screen-Prüfers).
List<String> wortumbruchBefunde(WidgetTester tester, {required String wo}) {
  final befunde = <String>[];
  for (final fund in sammleTexte(tester)) {
    if (fund.brichtImWortUm()) {
      befunde.add('$wo: „${fund.text}“ bricht mitten im Wort um.');
    }
  }
  return befunde;
}

/// Befunde zu Kriterium 3 – „Kein sichtbarer Text wird abgeschnitten (keine
/// Ellipse, kein Überschreiten von maxLines)“ – leer, wenn in Ordnung.
///
/// Zusätzlich zur Ellipse (`didExceedMaxLines`) und zum Überschreiten der
/// Boxbreite (ein Wort breiter als seine Box wird am Boxrand abgeschnitten)
/// gilt seit AP9: Kein ausschneidender Vorfahre (Clip, Viewport) und kein
/// Bildschirmrand schneidet ein Stück des Texts ab. Texte in einer scrollbaren
/// Liste sind bei Letzterem ausgenommen – ein halb herausgescrolltes
/// Listenelement ist nicht abgeschnitten, es kommt beim Scrollen zum
/// Vorschein.
List<String> abgeschnittenBefunde(WidgetTester tester, {required String wo}) {
  final befunde = <String>[];
  for (final s in sammleSichtbare(tester).where((s) => s.istText)) {
    final ro = s.element.renderObject! as RenderParagraph;
    if (ro.didExceedMaxLines) {
      befunde.add(
        '$wo: „${s.text}“ ist abgeschnitten (maxLines überschritten, Ellipse).',
      );
    }
    if (ro.textSize.width > ro.size.width + toleranz) {
      befunde.add(
        '$wo: „${s.text}“ ist ${ro.textSize.width.toStringAsFixed(1)} dp '
        'breit, die Box nur ${ro.size.width.toStringAsFixed(1)} dp – es '
        'wird am Boxrand abgeschnitten.',
      );
    }
    if (hatVorfahren(s.element, Scrollable)) continue;
    if (!enthaelt(s.rect, s.voll!)) {
      befunde.add(
        '$wo: „${s.text}“ ist nur teilweise sichtbar (Text ${s.voll}, '
        'sichtbar ${s.rect}) – ein Vorfahre oder der Bildschirmrand schneidet '
        'ihn ab.',
      );
    }
  }
  return befunde;
}

/// Befunde zu Kriterium 4 – „Sichtbare Texte, Bilder, Karten, Knöpfe,
/// Kosmo-Leiste und Kopfzeile überlappen sich nicht, auch nicht mit Deko;
/// Ausnahmen nur für bewusst gestapelte Inhalte innerhalb einer Karte und
/// modale Dialoge über dem Abdunkler“ – leer, wenn in Ordnung.
///
/// Geprüft werden alle Paare der [sammleSichtbaren] Elemente. Ausnahmen:
/// - das eine Element liegt im anderen (gestapelter Inhalt innerhalb einer
///   Karte, eines Knopfes, eines Bild-Trägers);
/// - zwei Bilder sind Ebenen derselben Grafik (gleicher `Stack`-Vorfahre,
///   fast gleiches Rechteck – der Charakter besteht aus mehreren Ebenen);
/// - der modale Dialog ([modal]) über dem Abdunkler darf den Screen darunter
///   überlagern: Paare zwischen Overlay und Screen werden nicht geprüft.
List<String> ueberlappungsBefunde(
  WidgetTester tester, {
  required String wo,
  Finder? modal,
}) {
  final elemente = sammleSichtbare(tester);
  final modaleWurzeln = modal?.evaluate().toList() ?? const <Element>[];
  bool imModal(Sichtbar s) => modaleWurzeln.any(
    (m) => identical(s.element, m) || istNachfahreVon(s.element, m),
  );
  final stapel = <Element, Element?>{
    for (final e in elemente.where((e) => e.istBild))
      e.element: stapelVorfahre(e.element),
  };
  final befunde = <String>[];
  for (var i = 0; i < elemente.length; i++) {
    for (var j = i + 1; j < elemente.length; j++) {
      final a = elemente[i];
      final b = elemente[j];
      if (istNachfahreVon(a.element, b.element) ||
          istNachfahreVon(b.element, a.element)) {
        continue;
      }
      if (imModal(a) != imModal(b)) continue;
      if (a.istBild &&
          b.istBild &&
          stapel[a.element] != null &&
          identical(stapel[a.element], stapel[b.element]) &&
          fastGleich(a.voll!, b.voll!)) {
        continue;
      }
      if (!ueberlappenSichtbar(a.rect, b.rect)) continue;
      final schnitt = a.rect.intersect(b.rect);
      befunde.add(
        '$wo: ${a.name} und ${b.name} überlappen sich '
        '(${schnitt.width.toStringAsFixed(1)}×'
        '${schnitt.height.toStringAsFixed(1)} dp; '
        '${a.rect} ∩ ${b.rect}).',
      );
    }
  }
  return befunde;
}
