import 'package:flutter/widgets.dart' show AssetImage, Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/ui/widgets/symbol_bild.dart';

export 'package:muenzrakete/ui/widgets/symbol_bild.dart' show Symbol;

/// Findet jedes [SymbolBild], das das Symbol [symbol] zeigt – Ersatz für
/// `find.byIcon(Icons.…)`, seit die App eigene Symbole statt Material-Icons
/// nutzt. Mehrteilige Namen sind lowerCamelCase (`Symbol.sternLeer`,
/// `Symbol.pfeilRechts`, `Symbol.pfeilRechtsAktion`).
Finder symbol(Symbol symbol) => find.byWidgetPredicate(
  (w) => w is SymbolBild && w.symbol == symbol,
  description: 'SymbolBild(${symbol.name})',
);

/// Findet jedes [SymbolBild] mit [symbol] und [gedaempft] `true`.
Finder symbolGedaempft(Symbol symbol) => find.byWidgetPredicate(
  (w) => w is SymbolBild && w.symbol == symbol && w.gedaempft,
  description: 'gedämpftes SymbolBild(${symbol.name})',
);

/// Findet jedes `Image`, das **kein** eigenes Symbol zeigt – z. B. die
/// Kosmo-Figur in der Leiste, in der seit den eigenen Symbolen auch das
/// Lautsprecher-Symbol als `Image` liegt.
Finder bildOhneSymbol() => find.byWidgetPredicate(
  (w) =>
      w is Image &&
      !(w.image is AssetImage &&
          (w.image as AssetImage).assetName.contains('/symbole/')),
  description: 'Image ohne Symbol',
);
