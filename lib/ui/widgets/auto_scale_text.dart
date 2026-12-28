import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Einzeiliger Text, der die Schrift verkleinert, statt umzubrechen oder
/// abzuschneiden (UI-Überholung 2, Teil 2 – AP2; Entwurf `02_welt_*`).
///
/// Passt der Text bei [style] nicht in die verfügbare Breite, wird die Schrift
/// so weit verkleinert, bis er in eine Zeile passt – höchstens bis
/// [mindestGroesse] (eine für Kinder lesbare Größe), nie mit Ellipse. Erst
/// wenn er auch dort nicht passt, bricht er an Wortgrenzen um: „Kein Umbruch
/// mitten im Wort“ hat Vorrang vor „eine Zeile“. (Deutsche Silbentrennung
/// kann Flutter nicht; lange Wörter werden über die Breite gelöst, nicht über
/// Trennung.)
///
/// Gemessen wird mit dem Stil, mit dem Flutter den Text später selbst legt:
/// `DefaultTextStyle` des Umfelds mit [style] zusammengeführt, Fett-Schrift
/// aus der Bedienungshilfe, TextSkalierung aus `MediaQuery`, Laufrichtung und
/// Locale. Das Ergebnis wird im State zwischengespeichert und nur neu
/// gemessen, wenn sich Text, Stil, Skalierung oder Breite ändern – nicht bei
/// jedem Build (Entwurf, Leistung).
class AutoScaleText extends StatefulWidget {
  const AutoScaleText(
    this.text, {
    super.key,
    this.style,
    required this.mindestGroesse,
    this.textAlign,
  });

  /// Der Text (eine Zeile, solange er bei [mindestGroesse] passt).
  final String text;

  /// Stil in der Nenngröße; `fontSize` wird bei Bedarf verkleinert.
  final TextStyle? style;

  /// Kleinste Schriftgröße, bis zu der verkleinert wird.
  final double mindestGroesse;

  /// Ausrichtung innerhalb der verfügbaren Breite (Standard: links).
  final TextAlign? textAlign;

  /// Anzahl der Messungen dieses Prozesses (nur für Tests: belegt, dass bei
  /// gleichem Text, Stil und Breite nicht neu gemessen wird).
  @visibleForTesting
  static int messungen = 0;

  @override
  State<AutoScaleText> createState() => _AutoScaleTextState();
}

class _AutoScaleTextState extends State<AutoScaleText> {
  _Messung? _messung;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Genau wie `Text` den Stil bestimmt (sonst misst der TextPainter
        // eine andere Zeile, als Flutter sie legt).
        final defaultStil = DefaultTextStyle.of(context).style;
        var stil = widget.style == null || widget.style!.inherit
            ? defaultStil.merge(widget.style)
            : widget.style!;
        if (MediaQuery.boldTextOf(context)) {
          stil = stil.merge(const TextStyle(fontWeight: FontWeight.bold));
        }
        final skalierung = MediaQuery.textScalerOf(context);
        final richtung = Directionality.of(context);
        final breite = constraints.maxWidth;
        final mindest = math.min(
          widget.mindestGroesse,
          stil.fontSize ?? kDefaultFontSize,
        );

        final alt = _messung;
        if (alt == null ||
            !alt.trifftZu(
              widget.text,
              stil,
              skalierung,
              richtung,
              breite,
              mindest,
            )) {
          _messung = _messe(
            widget.text,
            stil,
            skalierung,
            richtung,
            breite,
            mindest,
          );
        }
        final messung = _messung!;

        return Text(
          widget.text,
          style: messung.stil,
          textAlign: widget.textAlign,
          textScaler: skalierung,
          // Passt der Text in eine Zeile: nie umbrechen, nie abschneiden.
          // Passt er auch in der Mindestgröße nicht: an Wortgrenzen
          // umbrechen (maxLines frei), weiter nichts abschneiden.
          maxLines: messung.passt ? 1 : null,
          softWrap: !messung.passt,
          overflow: TextOverflow.clip,
        );
      },
    );
  }
}

/// Ergebnis einer Messung mit den Eingaben, aus denen es entstand.
class _Messung {
  const _Messung({
    required this.stil,
    required this.passt,
    required this.text,
    required this.nennStil,
    required this.skalierung,
    required this.richtung,
    required this.breite,
    required this.mindest,
  });

  /// Stil in der berechneten Größe.
  final TextStyle stil;

  /// Passt der Text in dieser Größe in eine Zeile?
  final bool passt;

  final String text;
  final TextStyle nennStil;
  final TextScaler skalierung;
  final TextDirection richtung;
  final double breite;
  final double mindest;

  /// Decken sich alle Eingaben mit denen der Messung? Dann bleibt sie gelten.
  bool trifftZu(
    String text,
    TextStyle nennStil,
    TextScaler skalierung,
    TextDirection richtung,
    double breite,
    double mindest,
  ) =>
      this.text == text &&
      this.nennStil == nennStil &&
      this.skalierung == skalierung &&
      this.richtung == richtung &&
      this.breite == breite &&
      this.mindest == mindest;
}

/// Macht aus [stil] (Nenngröße) den Stil der Zeile: unverändert, wenn der
/// Text bei [breite] in eine Zeile passt; sonst so weit verkleinert, bis er
/// passt – mindestens [mindest].
_Messung _messe(
  String text,
  TextStyle stil,
  TextScaler skalierung,
  TextDirection richtung,
  double breite,
  double mindest,
) {
  AutoScaleText.messungen++;
  final nenn = stil.fontSize ?? kDefaultFontSize;
  var groesse = nenn;
  var zeile = _painter(text, stil, groesse, skalierung, richtung)..layout();
  var passt = zeile.width <= breite;
  if (!passt) {
    // Schriftbreiten wachsen näherungsweise mit der Größe – der erste
    // Schätzwert aus dem Verhältnis wird nachgemessen und in Viertelschritten
    // nachgestellt, bis die Zeile wirklich passt.
    groesse = math.max(mindest, nenn * breite / zeile.width);
    while (groesse > mindest) {
      zeile = _painter(text, stil, groesse, skalierung, richtung)..layout();
      if (zeile.width <= breite) break;
      groesse = math.max(mindest, groesse - 0.25);
    }
    zeile = _painter(text, stil, groesse, skalierung, richtung)..layout();
    passt = zeile.width <= breite;
  }
  return _Messung(
    stil: stil.copyWith(fontSize: groesse),
    passt: passt,
    text: text,
    nennStil: stil,
    skalierung: skalierung,
    richtung: richtung,
    breite: breite,
    mindest: mindest,
  );
}

/// TextPainter für [text] als einzige Zeile (ohne Breitengrenze) in
/// [groesse]; gemessen wird mit `layout()`.
TextPainter _painter(
  String text,
  TextStyle stil,
  double groesse,
  TextScaler skalierung,
  TextDirection richtung,
) => TextPainter(
  text: TextSpan(
    text: text,
    style: stil.copyWith(fontSize: groesse),
  ),
  textDirection: richtung,
  textScaler: skalierung,
  maxLines: 1,
);
