import 'package:flutter/foundation.dart' show Key;
import 'package:muenzrakete/ui/widgets/companion.dart';

/// Ein Minispiel der Kosmo-Prüfung (Issue „Kosmo überlappt interaktive
/// Elemente“): Name, Kachel des Orts, Auswahl-Karte und Screen-Key – dazu
/// der Hinweis der ersten Phase und der nach der Runde erreichten Phase
/// (Vorlesetexte).
typedef Spiel = ({
  String name,
  Key ortKarte,
  Key auswahlKarte,
  Key screen,
  String ortId,
  String anleitung,
  String anleitungNachRunde,
});

/// Alle Minispiele der Registry mit ihrem Weg durch die App.
///
/// Gemeinsame Liste der Kosmo-Tests (`minispiele_kosmo_frei_test.dart`) und
/// der Bildschirmfotos in den langsamen Viewports
/// (`test/langsam/kosmo_fotos_langsam_test.dart`) – beide laufen über
/// denselben Weg durch die App.
const minispiele = <Spiel>[
  (
    name: 'Münzen sortieren',
    ortId: 'geldstadt',
    ortKarte: Key('ort_karte_geldstadt'),
    auswahlKarte: Key('spiel_karte_geldstadt_sortieren'),
    screen: Key('spiel_screen_geldstadt_sortieren'),
    anleitung: KosmoTexte.geldstadtZuordnen,
    anleitungNachRunde: KosmoTexte.geldstadtSortieren,
  ),
  (
    name: 'Einkaufen',
    ortId: 'einkaufsladen',
    ortKarte: Key('ort_karte_einkaufsladen'),
    auswahlKarte: Key('spiel_karte_einkaufsladen_bezahlen'),
    screen: Key('spiel_screen_einkaufsladen_bezahlen'),
    anleitung: KosmoTexte.einkaufsladenWaehlen,
    anleitungNachRunde: KosmoTexte.einkaufsladenWechselgeld,
  ),
  (
    name: 'Sparabenteuer',
    ortId: 'bank',
    ortKarte: Key('ort_karte_bank'),
    auswahlKarte: Key('bank_minigame_karte'),
    screen: Key('spiel_screen_sparabenteuer_werfen'),
    anleitung: KosmoTexte.sparabenteuerAnleitung,
    anleitungNachRunde: KosmoTexte.sparabenteuerAnleitung,
  ),
];
