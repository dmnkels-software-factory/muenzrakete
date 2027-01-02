import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/fortschritt/freischaltung_regeln.dart';
import '../../core/rakete/raketenteil.dart';
import '../../core/services/service_scope.dart';
import '../../core/services/speech.dart';
import '../../core/spiele/welt5_schwierigkeit.dart';
import '../../core/spiele/welt6_schwierigkeit.dart';
import '../../core/welten/welt_id.dart';
import '../../core/welten/welt_katalog.dart';
import '../theme.dart';
import 'companion_text_override.dart';
import 'symbol_bild.dart';

/// Kosmos Hinweise (AP4). An einem Ort, als kurzer Dialog – kindgerecht,
/// ohne lange Sätze, damit auch das Vorlesen kurz bleibt.
class KosmoTexte {
  KosmoTexte._();

  /// Begrüßung in der Spielwelt-Übersicht.
  static const String welt =
      'Hallo! Ich bin Kosmo, deine Rakete. Tippe auf einen Ort, dann fliegen wir los!';

  /// Begrüßung im Ort Geldstadt.
  static const String geldstadt =
      'Willkommen in der Geldstadt! Hier wohnen die Münzen und Scheine.';

  /// Begrüßung im Einkaufsladen.
  static const String einkaufsladen =
      'Willkommen im Laden! Hier gibt es viele schöne Sachen.';

  /// Begrüßung in der Bank.
  static const String bank =
      'Das ist dein Sparschwein. Zieh Münzen aus deinem Geldsack und wirf sie hinein!';

  /// Anleitung des Geldstadt-Minispiels, Phase 1: Zuordnen (AK14).
  static const String geldstadtZuordnen =
      'Zieh jedes Geldstück in die Kiste mit der gleichen Zahl!';

  /// Anleitung des Geldstadt-Minispiels, Phase 2: Sortieren (AK14).
  static const String geldstadtSortieren =
      'Lege das Geld ins Regal: links der kleinste Wert, dann immer größer!';

  /// Freundlicher Tipp, wenn ein Geldstück in der falschen Kiste landet
  /// (AK15: erklären, nicht bestrafen).
  static const String geldstadtTippKiste =
      'Fast! Schau auf die Zahl – dieses Geldstück gehört in eine andere Kiste.';

  /// Tipp beim Sortieren: Das Stück gehört weiter nach rechts (größerer Wert).
  static const String geldstadtTippRechts =
      'Dieses Geldstück ist noch größer – es gehört weiter nach rechts!';

  /// Tipp beim Sortieren: Das Stück gehört weiter nach links (kleinerer Wert).
  static const String geldstadtTippLinks =
      'Dieses Geldstück ist kleiner – es gehört weiter nach links!';

  /// Anleitung des Laden-Minispiels, Phase 1: Ware wählen (AK19, AP6).
  static const String einkaufsladenWaehlen =
      'Such dir eine Sache aus und tippe sie an!';

  /// Anleitung des Laden-Minispiels, Phase 2: Bezahlen (AK17, AK19).
  static const String einkaufsladenBezahlen =
      'Zieh Münzen auf die Kasse, bis der Preis bezahlt ist!';

  /// Anleitung des Laden-Minispiels, Phase 3: Wechselgeld holen (AK18, AK19).
  /// Neutral gefasst (Issue „Einkaufen: Kosmo-Texte passen nicht zur
  /// Situation“, AP1): Das Kind hatte meist nur keine passende Münze – kein
  /// Vorwurf. Zeichengleich mit der vorhandenen Sprachdatei
  /// `audio/kosmo/einkaufsladenWechselgeldNeu.mp3`.
  static const String einkaufsladenWechselgeld =
      'Jetzt bekommst du Geld zurück! Zieh es dir aus der Schublade.';

  /// Hinweis, wenn ein Kind eine ziehbare Münze nur antippt statt sie zu
  /// ziehen (Issue „Münze nur angetippt: keine Hilfe, dass man ziehen muss“,
  /// AP1): Kosmo zeigt und spricht ihn in allen Spielen mit ziehbaren Münzen,
  /// ohne dass ein Fehler gezählt wird. Zeichengleich mit der vorhandenen
  /// Sprachdatei `audio/kosmo/zieheMuenze.mp3`.
  static const String zieheMuenze =
      'Halte die Münze fest und zieh sie mit dem Finger!';

  /// Freundlicher Tipp, wenn das zurückgenommene Wechselgeld zu groß ist
  /// (AK20: erklären, nicht bestrafen).
  static const String einkaufsladenTippZuViel =
      'Das ist zu viel Wechselgeld! Nimm lieber eine kleinere Münze.';

  /// Anleitung des Sparabenteuer-Minispiels (AK25, AP7): Münzen ins
  /// Sparschwein werfen, bis das Runden-Ziel erreicht ist.
  static const String sparabenteuerAnleitung =
      'Wirf die Münzen in dein Sparschwein, bis das Sparziel voll ist!';

  /// Freundlicher Tipp, wenn eine zu große Münze geworfen wird (AK25):
  /// erklären, nicht bestrafen – die Münze bleibt liegen.
  static const String sparabenteuerTippZuGross =
      'Diese Münze ist zu groß! Sie passt nicht mehr ganz ins Sparschwein. Nimm eine kleinere!';

  /// Freundlicher Tipp, wenn die Uhr eines Minispiels abgelaufen ist (Issue
  /// „Sechs neue Welten …“, AP7 – Zeitdruck ab 8 Jahren): erklären, nicht
  /// bestrafen – die Uhr beginnt von vorn, nichts geht verloren.
  static const String zeitUm =
      'Die Uhr ist um! Kein Problem: Sie beginnt wieder von vorn.';

  /// Feier beim Erreichen des Sparziels (AK23) – im Minispiel und in der Bank.
  static const String sparzielErreicht =
      'Juhu! Du hast dein Sparziel erreicht! Du bist ein Spar-Star!';

  /// Begrüßung in der Garderobe (AP8): Charakter ankleiden.
  static const String ankleide =
      'Das ist deine Garderobe! Tippe eine Sache an, dann ziehst du sie an.';

  /// Freundlicher Hinweis auf ein noch gesperrtes Outfit-Teil (AK29):
  /// erklären, wie es freigeschaltet wird – kein Vorwurf, kein Kauf.
  static const String outfitGesperrt =
      'Diese Sache gibt es noch nicht! Sammle mehr Sterne und Level, dann gehört sie dir.';

  /// Feier beim Level-Aufstieg (AK28); [level] ist das neue Level.
  static String levelAufstieg(int level) =>
      'Juhu! Du bist jetzt auf Level $level! Deine Rakete fliegt immer höher!';

  /// Lob im Belohnungs-Overlay (AK16).
  static const String belohnung =
      'Geschafft! Du bekommst Sterne, Punkte und Taschengeld!';

  /// Frage nach dem Alter (Issue „Sechs neue Welten …“, AP2, R6): im
  /// Alters-Dialog bei der Charaktererstellung und bei der einmaligen Abfrage
  /// alter Spielstände. Keine Zahl im Satz – die Zahlen stehen auf den
  /// Knöpfen ([AltersPicker]).
  static const String alterFragen = 'Wie alt bist du? Tippe auf deine Zahl.';

  /// Bestätigung nach der Wahl (AP2); [alter] ist das gewählte Alter.
  static String alterBestaetigt(int alter) =>
      'Du bist $alter. Ich passe die Spiele für dich an.';

  /// Aufruf zum späteren Ändern (Issue „Sechs neue Welten …“, AP3, R6): im
  /// Charakterbogen, den der Kosmo-Knopf der Spielwelt öffnet. Das bisherige
  /// Alter ist dort hervorgehoben; die Zahl steht auf den Knöpfen.
  static const String alterAendern = 'Tippe dein neues Alter an.';

  /// Kosmo stellt die sechs neuen Welten vor, sobald das Kind sie betritt
  /// (Issue „Sechs neue Welten …“, AP5 und R4; Entwurf Abschnitt 4). Die
  /// bisherige Welt hat ihre Begrüßung in [welt]; [weltIntro] liefert je Welt
  /// den passenden Satz.
  static const String weltIntroWunschmond =
      'Willkommen auf dem Wunschmond! Hier lernst du: Wer spart, erfüllt sich große Wünsche.';
  static const String weltIntroBrauchwas =
      'Willkommen auf Brauchwas! Hier fragst du: Brauche ich das wirklich?';
  static const String weltIntroSchnaepchenStern =
      'Willkommen auf dem Schnäppchen-Stern! Hier findest du, wo alles am günstigsten ist.';
  static const String weltIntroFleissStern =
      'Willkommen auf dem Fleißstern! Hier verdienst du dir Geld mit Arbeiten.';
  static const String weltIntroZinsinsel =
      'Willkommen auf der Zinsinsel! Hier kann Geld wachsen, wenn du es anlegst.';
  static const String weltIntroHerzstern =
      'Willkommen auf dem Herzstern! Hier lernst du: Schenken macht glücklich.';

  /// Das Intro der [welt]: die Begrüßung der bisherigen Welt oder der
  /// Vorstellungs-Satz eines neuen Planeten.
  static String weltIntro(WeltId welt) => switch (welt) {
    WeltId.welt1 => KosmoTexte.welt,
    WeltId.wunschmond => weltIntroWunschmond,
    WeltId.brauchwas => weltIntroBrauchwas,
    WeltId.schnaepchenStern => weltIntroSchnaepchenStern,
    WeltId.fleissStern => weltIntroFleissStern,
    WeltId.zinsinsel => weltIntroZinsinsel,
    WeltId.herzstern => weltIntroHerzstern,
  };

  /// Gesperrt-Hinweis (Issue „Sechs neue Welten …“, AP5, R2; Annahme A5):
  /// Tippt das Kind einen gesperrten Planeten an, sagt Kosmo kindgerecht, was
  /// noch fehlt – ohne Vorwurf. [grund] kommt aus `FreischaltungsRegeln`.
  ///
  /// Beispiel: „Zinsinsel ist noch geschlossen. Auf dem Wunschmond musst du
  /// noch zwei Orte schaffen.“
  static String weltGesperrt(GesperrtGrund grund) {
    final wo = grund.aktuelleWelt.auf;
    final orte = grund.offeneOrte <= 1
        ? 'noch einen Ort'
        : 'noch ${grund.offeneOrte} Orte';
    return '${grund.welt.name} ist noch geschlossen. '
        '${wo[0].toUpperCase()}${wo.substring(1)} musst du $orte schaffen.';
  }

  /// Lob zum Abschluss einer Welt (Issue „Sechs neue Welten …“, AP6, R3;
  /// Entwurf Abschnitt 4): Kosmo freut sich und nennt das neue Raketenteil.
  /// Gesprochen wird beides in **einem** Satz, denn ein zweiter `speak`-
  /// Aufruf würde den ersten abbrechen; auf der Feier-Karte stehen beide
  /// Teile je in einer Zeile ([weltLob], [raketenteilLob]).
  static String weltGefeiert(WeltId welt, Raketenteil teil) =>
      '${weltLob(welt)} ${raketenteilLob(teil)}';

  /// Die erste Zeile des Lobs: „Juhu! Du hast … komplett geschafft!“
  static String weltLob(WeltId welt) =>
      'Juhu! Du hast ${WeltKatalog.welt(welt).name} komplett geschafft!';

  /// Die zweite Zeile des Lobs: „Deine Rakete bekommt Flügel!“ – das Teil
  /// so, wie Kosmo es ausspricht ([Raketenteil.anrede]).
  static String raketenteilLob(Raketenteil teil) =>
      'Deine Rakete bekommt ${teil.anrede}!';

  /// Eisdiele auf dem Wunschmond (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP1): Kosmo erklärt das Spiel, begleitet die Tage und
  /// bewertet das Ende – jeder Satz ohne Vorwurf. Die Sätze sind kurz genug
  /// für die vier Zeilen der Seitenpalte auf dem Fire HD 10 (Nachbericht zu
  /// PR #33: die längere Anleitung wurde in der Blase gekürzt); den großen
  /// Wunsch kündigt Kosmo an, sobald er erscheint ([KosmoTexte.eisdieleWunschDa]).
  static const String eisdieleAnleitung =
      'Willkommen in der Eisdiele! Jeden Tag gibt es einen Euro. Eis kaufen oder sparen?';
  static const String eisdieleWunschDa =
      'Schau, dein großer Wunsch ist da! Spar weiter, dann kannst du ihn dir kaufen.';
  static const String eisdieleEisGekauft =
      'Mmmh, lecker! Das Eis ist weg – und das Geld dafür auch.';
  static const String eisdieleGespart =
      'Gut gespart! Der Euro bleibt im Sparschwein.';
  static const String eisdieleKeinGeld =
      'Dafür hast du noch nicht genug Geld. Spar noch ein paar Tage!';
  static const String eisdieleWunschErfuellt =
      'Juhu! Du hast genug gespart! Dein großer Wunsch gehört dir!';
  static const String eisdieleNochNichtGenug =
      'Noch nicht genug für den Wunsch! Versuch es nochmal und kauf weniger Eis.';

  /// Sparschwein-Rennen auf dem Wunschmond (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP2): Kosmo erklärt das Rennen (Vorlage des Konzept-
  /// Entwurfs: „Spar so viel du kannst! Jeder Euro lässt deine Rakete
  /// wachsen.“), begleitet die Stationen und bewertet das Ende – kurz genug
  /// für die vier Zeilen der Seitenpalte auf dem Fire HD 10, ohne Vorwurf.
  static const String rennenAnleitung =
      'Willkommen zum Rennen! Spar deine Münzen – jeder Euro lässt deine Rakete wachsen.';
  static const String rennenGespart =
      'Gut gespart! Die Münze ist im Schwein, deine Rakete ist gewachsen.';
  static const String rennenAusgegeben =
      'Die Münze ist ausgegeben. Deine Rakete bleibt, wie sie ist.';
  static const String rennenGeschafft =
      'Juhu! Dein Sparschwein ist voll, die Rakete hebt ab!';
  static const String rennenZeitUm =
      'Die Zeit ist um! Versuch es nochmal und spar ein bisschen schneller.';
  static const String rennenNichtGenug =
      'Noch nicht genug im Schwein! Versuch es nochmal und gib weniger aus.';

  /// Wunschliste auf dem Wunschmond (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP3): Kosmo erklärt das Sortieren (Vorlage des Konzept-
  /// Entwurfs: „Sortiere die Wünsche: erst der billigste! Such dir dann ein
  /// Sparziel aus.“), begleitet das Legen und die Wahl – jeder Satz kurz
  /// genug für die vier Zeilen der Seitenpalte auf dem Fire HD 10, ohne
  /// Vorwurf. Die Tage bis zum Wunsch nennt Kosmo mit Zahl
  /// ([wunschlisteGespart]); die Zahl der Tage steht für ältere Kinder auch
  /// als Ziffer neben den Tages-Symbolen.
  static const String wunschlisteAnleitung =
      'Willkommen zur Wunschliste! Zieh die Wünsche in die Reihe: erst der billigste!';
  static const String wunschlisteRichtig =
      'Stimmt! Das ist der billigste Wunsch. Jetzt der nächste!';
  static const String wunschlisteFalsch =
      'Fast! Dieser Wunsch ist nicht der billigste. Such den mit den wenigsten Münzen!';
  static const String wunschlisteSortiert =
      'Super sortiert! Jetzt tippe den Wunsch an, auf den du sparen willst!';

  /// Das Sparziel steht: [tage] Tage sparen, dann gehört der Wunsch dem Kind.
  static String wunschlisteGespart(int tage) => tage == 1
      ? 'Juhu! Für deinen Wunsch sparst du nur einen Tag. Dann gehört er dir!'
      : 'Juhu! Für deinen Wunsch sparst du $tage Tage. Dann gehört er dir!';

  /// Rucksack packen auf Brauchwas (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP4): Kosmo sagt das Ausflugsziel ([rucksackAnleitung],
  /// mit der Ansage des Ausflugs) und die Regel – Tippen auf alles, was man
  /// wirklich braucht, dann der Haken –, lobt jede nötige Sache, erklärt
  /// ohne Vorwurf, was der Ausflug nicht braucht, und weist auf die Lücke,
  /// wenn der Haken zu früh kommt. Jeder Satz kurz genug für die vier Zeilen
  /// der Seitenpalte auf dem Fire HD 10.
  static const String rucksackAnleitungSuffix =
      'Tippe an, was du wirklich brauchst, dann auf den Haken!';
  static const String rucksackRichtig =
      'Stimmt! Das brauchst du für den Ausflug.';
  static const String rucksackFalsch =
      'Das brauchst du hier nicht. Brauchst du es wirklich?';
  static const String rucksackFehltNoch =
      'Da fehlt noch etwas! Schau auf das Bild vom Ausflug.';
  static const String rucksackFertig =
      'Juhu! Im Rucksack ist nur, was du wirklich brauchst!';

  /// Die Anleitung des Rucksack-Packens mit der Ansage des Ausflugs
  /// ([ausflugAnsage], z. B. „Wir gehen an den See!“).
  static String rucksackAnleitung(String ausflugAnsage) =>
      '$ausflugAnsage $rucksackAnleitungSuffix';

  /// Einkaufswagen auf Brauchwas (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP5): Kosmo erklärt den Einkauf (Vorlage des Konzept-
  /// Entwurfs: „Kauf erst das, was du wirklich brauchst. Pass auf dein Geld
  /// auf!“), begleitet das Einlegen und Zurücklegen und bewertet die Kasse –
  /// jeder Satz kurz genug für die vier Zeilen der Seitenpalte auf dem Fire
  /// HD 10, ohne Vorwurf. Der Zettel zeigt ohne Worte, was nötig ist; Kosmo
  /// sagt es bei einem Wunsch ([einkaufswagenWunsch]) und wenn das Geld
  /// nicht reicht ([einkaufswagenZuTeuer]).
  static const String einkaufswagenAnleitung =
      'Willkommen im Laden! Kauf erst das auf dem Zettel und pass auf dein Geld auf!';
  static const String einkaufswagenRein = 'Gut! Das steht auf dem Zettel.';
  static const String einkaufswagenWunsch =
      'Das ist ein Wunsch – das steht nicht auf dem Zettel.';
  static const String einkaufswagenZuTeuer =
      'Das Geld reicht nicht! Lege etwas zurück.';
  static const String einkaufswagenZurueck =
      'Wieder im Regal! Jetzt passt es wieder.';
  static const String einkaufswagenFehltNoch =
      'Da fehlt noch etwas vom Zettel! Schau nach.';
  static const String einkaufswagenFertig =
      'Juhu! Alles vom Zettel ist im Wagen – und das Geld reicht!';

  /// Kosmo hat Hunger auf Brauchwas (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP6): Kosmo erklärt das Spiel (Vorlage des Konzept-
  /// Entwurfs: „Kosmo hat Hunger. Was ist gut für ihn?“), begleitet die
  /// Runden und bewertet die Folgen – jeder Satz kurz genug für die vier
  /// Zeilen der Seitenpalte auf dem Fire HD 10, ohne Vorwurf. Ein gesunder
  /// Teller lobt Kosmo beim Namen ([kosmoHungerGesund]); eine Süßigkeit hat
  /// zwei Teile – das Lachen ([kosmoHungerSuess]) und die Zahnweh
  /// ([kosmoHungerZahnweh]). Am Ende jubelt Kosmo ohne Zahnweh-Runde
  /// ([kosmoHungerFertig]) oder bleibt freundlich mit
  /// ([kosmoHungerFertigZahnweh]).
  static const String kosmoHungerAnleitung =
      'Kosmo hat Hunger! Was ist gut für ihn? Tippe einen Teller an!';

  /// Das Kind hat gesund gewählt: [name] ist der Snack („Brot“, „Apfel“).
  static String kosmoHungerGesund(String name) =>
      'Mmh, lecker! Vom $name wird Kosmo satt und stark.';
  static const String kosmoHungerSuess =
      'Mmh, süß! Das hat Kosmo gut geschmeckt.';
  static const String kosmoHungerZahnweh =
      'Au, au! Von der Süßigkeit bekommt Kosmo Zahnweh. Gesundes macht ihn stark!';
  static const String kosmoHungerNaechsteRunde =
      'Kosmo hat schon wieder Hunger! Was ist diesmal gut für ihn?';
  static const String kosmoHungerFertig =
      'Juhu! Kosmo ist satt und hat starke Zähne!';
  static const String kosmoHungerFertigZahnweh =
      'Kosmo ist satt, aber die Zähne tun weh. Gesundes wäre besser gewesen!';

  /// Zwei Läden auf dem Schnäppchen-Stern (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP7): Kosmo erklärt den Vergleich (Vorlage des Konzept-
  /// Entwurfs: „Beide Läden verkaufen dasselbe. Wo ist es billiger?“),
  /// begleitet die Wahl und bewertet das Ende – jeder Satz kurz genug für
  /// die vier Zeilen der Seitenpalte auf dem Fire HD 10, ohne Vorwurf. Nach
  /// einem richtigen Vergleich lobt Kosmo ([zweiLaedenRichtig]), nach einem
  /// falschen ruft er zum Zählen der Münzen auf ([zweiLaedenFalsch]); der
  /// nächste Vergleich hat keinen eigenen Satz (die Bilder wechseln, Kosmo
  /// schweigt), am Ende jubelt Kosmo ([zweiLaedenFertig]).
  static const String zweiLaedenAnleitung =
      'Beide Läden verkaufen dasselbe. Wo ist es billiger? Tippe den Laden mit weniger Münzen!';
  static const String zweiLaedenRichtig =
      'Stimmt! Hier sind es weniger Münzen – ein Schnäppchen!';
  static const String zweiLaedenFalsch =
      'Fast! Zähl die Münzen: Hier sind es mehr. Such den Laden mit den wenigsten!';
  static const String zweiLaedenFertig =
      'Juhu! Du hast überall den günstigeren Laden gefunden!';

  /// Große oder kleine Packung auf dem Schnäppchen-Stern (Issue „Sechs neue
  /// Welten mit 18 Minispielen“, AP8): Kosmo erklärt den Vergleich (Vorlage
  /// des Konzept-Entwurfs: „Große oder kleine Packung? Wo bekommst du mehr
  /// für dein Geld?“) – das Kind schaut auf den Preis je Stück, nicht auf den
  /// Gesamtpreis –, begleitet die Wahl und bewertet das Ende – jeder Satz
  /// kurz genug für die vier Zeilen der Seitenpalte auf dem Fire HD 10, ohne
  /// Vorwurf. Nach einem richtigen Vergleich lobt Kosmo ([packungRichtig]),
  /// nach einem falschen verweist er auf die Stückpreis-Reihen
  /// ([packungFalsch]); der nächste Vergleich hat keinen eigenen Satz (die
  /// Bilder wechseln, Kosmo schweigt), am Ende jubelt Kosmo ([packungFertig]).
  static const String packungAnleitung =
      'Große oder kleine Packung? Schau, was ein Stück kostet – tippe die mit weniger Münzen!';
  static const String packungRichtig =
      'Stimmt! Ein Stück kostet hier weniger Münzen – ein Schnäppchen!';
  static const String packungFalsch =
      'Fast! Schau, was ein Stück kostet: Hier sind es mehr Münzen. Such die mit weniger!';
  static const String packungFertig =
      'Juhu! Du hast überall die günstigere Packung gefunden!';

  /// Angebots-Detektiv auf dem Schnäppchen-Stern (Issue „Sechs neue Welten
  /// mit 18 Minispielen“, AP9): Kosmo erklärt den Fall (Vorlage des
  /// Konzept-Entwurfs: „Ist das Sonderangebot wirklich billiger?“) – das Kind
  /// vergleicht die Münzen hinter dem Prozent-Schild mit dem normalen Preis
  /// und urteilt mit Lupe oder X –, begleitet das Urteil und bewertet das
  /// Ende – jeder Satz kurz genug für die vier Zeilen der Seitenpalte auf dem
  /// Fire HD 10, ohne Vorwurf. Nach einem richtigen Urteil lobt Kosmo je nach
  /// Art des Angebots ([detektivRichtigBillig], [detektivRichtigSchwindel]),
  /// nach einem falschen ruft er zum Zählen der Münzen auf
  /// ([detektivFalsch]); der nächste Fall hat keinen eigenen Satz (die Bilder
  /// wechseln, Kosmo schweigt), am Ende jubelt Kosmo ([detektivFertig]).
  static const String detektivAnleitung =
      'Ist das Angebot wirklich billiger? Vergleich die Münzen! Lupe für ja, X für Schwindel!';
  static const String detektivRichtigBillig =
      'Stimmt! Weniger Münzen hinter dem Prozent-Zeichen – wirklich billiger!';
  static const String detektivRichtigSchwindel =
      'Stimmt! Hier sind nicht weniger Münzen – das war ein Schwindel!';
  static const String detektivFalsch =
      'Fast! Zähl die Münzen: Kostet das Angebot weniger als der normale Preis?';
  static const String detektivFertig =
      'Juhu! Du hast alle Schnäppchen gefunden und jeden Schwindel entlarvt!';

  /// Jobs auf dem Fleißstern (Issue „Sechs neue Welten mit 18 Minispielen“,
  /// AP10): Kosmo erklärt den Ort (Vorlage des Konzept-Entwurfs: „Such dir
  /// einen Job aus! Jede Arbeit bringt Lohn.“), ruft zur Wahl, erklärt jeden
  /// Job beim Start in einem Satz, meldet den Lohn nach jedem Job und bewertet
  /// das Ende – jeder Satz kurz genug für die vier Zeilen der Seitenpalte auf
  /// dem Fire HD 10, ohne Vorwurf. Während der Arbeit schweigt Kosmo (das
  /// Kind tippt schnell), nur ein Fehlversuch beim Sortieren
  /// ([jobsPaketFalsch]) und eine abgelaufene Uhr ([jobsZeitUm]) haben einen
  /// Satz. Den Lohn nennt Kosmo mit Zahl ([jobsJobGeschafft]).
  static const String jobsAnleitung =
      'Willkommen auf dem Fleißstern! Such dir einen Job aus – jede Arbeit bringt Lohn!';
  static const String jobsWaehlen = 'Welchen Job machst du? Tippe ein Bild an!';
  static const String jobsBlumenAnleitung =
      'Gieße alle Blumen! Tippe jede Blume an, bevor die Zeit um ist!';
  static const String jobsRoboterAnleitung =
      'Der Roboter ist schmutzig! Tippe jeden Fleck weg, bevor die Zeit um ist!';
  static const String jobsPaketeAnleitung =
      'Sortiere die Pakete! Tippe die Kiste mit demselben Farbpunkt an!';
  static const String jobsPaketFalsch =
      'Fast! Die Kiste hat einen anderen Farbpunkt. Such die Kiste mit derselben Farbe!';
  static const String jobsZeitUm =
      'Die Zeit ist um! Such dir einen Job aus und versuch es nochmal!';
  static const String jobsFertig =
      'Juhu! Alle drei Jobs geschafft! Du hast dir deinen Lohn verdient!';

  /// Ein Job ist fertig: Im Topf liegen [lohnCent] Lohn (ganze Euro, wie in
  /// Tabelle 1), der nächste Job wartet – oder alle sind geschafft, dann sagt
  /// Kosmo [jobsFertig].
  static String jobsJobGeschafft(int lohnCent) =>
      'Stimmt, der Job ist fertig! Im Topf liegen jetzt ${lohnCent ~/ 100} Euro. Such dir den nächsten Job!';

  /// Fleiß-Uhr auf dem Fleißstern (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP11): Kosmo erklärt den Ort (Vorlage des Konzept-
  /// Entwurfs: „Mehr Arbeit bringt mehr Lohn. Aber die Zeit läuft!“), ruft
  /// nach „Los!“ zur ersten Aufgabe, nennt nach jeder erledigten Aufgabe den
  /// Lohn im Topf (mit Zahl, [uhrAufgabeFertig]) und erinnert daran, dass die
  /// Uhr weiterläuft; am Ende jubelt er ([uhrFertig]) oder bietet nach der
  /// vollen Uhr „Nochmal“ an ([uhrZeitUm], [uhrNochmal]). Während der Arbeit
  /// und beim Ticken der Viertel schweigt Kosmo – jeder Satz kurz genug für
  /// die vier Zeilen der Seitenpalte auf dem Fire HD 10, ohne Vorwurf.
  static const String uhrAnleitung =
      'Mehr Arbeit bringt mehr Lohn! Tippe eine Aufgabe an – aber die Uhr läuft weiter!';
  static const String uhrLos = 'Die Uhr läuft! Tippe eine Aufgabe an!';
  static const String uhrFertig =
      'Juhu! Alle Aufgaben geschafft! Mehr Arbeit, mehr Lohn – und noch Zeit übrig!';
  static const String uhrZeitUm =
      'Die Zeit ist um! Mehr Arbeit kostet auch Zeit. Versuch es nochmal!';
  static const String uhrNochmal =
      'Alles auf Anfang! Tippe Los, wenn du bereit bist!';

  /// Eine Aufgabe ist erledigt: Im Topf liegen jetzt [lohnCent] Lohn (ganze
  /// Euro, wie in Tabelle 1) – und die Uhr läuft weiter.
  static String uhrAufgabeFertig(int lohnCent) =>
      'Stark! Im Topf liegen jetzt ${lohnCent ~/ 100} Euro. Die Uhr läuft weiter!';

  /// Limonadenstand auf dem Fleißstern (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP12): Kosmo erklärt den Ort (Vorlage des Konzept-Entwurfs:
  /// „Dein eigener Stand! Kauf ein, such dir einen Preis und verkaufe.“),
  /// führt durch die drei Schritte – einkaufen ([limonadeEinkaufen], nach
  /// jeder Änderung [limonadeKruege]), Preis festlegen ([limonadePreis], nach
  /// jeder Änderung [limonadePreisGewaehlt]), verkaufen ([limonadeVerkaufen])
  /// –, meldet jeden Kunden ([limonadeKauft], [limonadeZuTeuer],
  /// [limonadeAusverkauft]) und das Ende ([limonadeGewinn],
  /// [limonadeGleichstand], [limonadeVerlust], [limonadeNochmal]). Jeder Satz
  /// kurz genug für die vier Zeilen der Seitenpalte auf dem Fire HD 10, ohne
  /// Vorwurf; Beträge nennt Kosmo in Worten ([LimonadenRegeln.geldWorte]).
  static const String limonadeAnleitung =
      'Dein eigener Stand! Kauf Krüge, such dir einen Preis aus und verkaufe Limonade!';
  static const String limonadeEinkaufen =
      'Kauf Krüge mit Plus! Jeder Krug füllt vier Becher. Schau, wer in der Schlange wartet!';
  static String limonadeKruege(int kruege, int ausgabenCent) =>
      '${kruege == 1 ? 'Ein Krug' : '$kruege Krüge'} – ${kruege == 1 ? 'er kostet' : 'sie kosten'} ${LimonadenRegeln.geldWorte(ausgabenCent)}.';
  static const String limonadePreis =
      'Was kostet ein Becher? Die leuchtenden Kunden können ihn bezahlen!';
  static String limonadePreisGewaehlt(int preisCent, int zahlende) =>
      'Ein Becher kostet ${LimonadenRegeln.geldWorte(preisCent)}. $zahlende ${zahlende == 1 ? 'Kunde kann' : 'Kunden können'} ihn bezahlen.';
  static const String limonadeVerkaufen =
      'Tippe die Kunden an! Wer genug Geld hat, kauft einen Becher.';
  static String limonadeKauft(int einnahmenCent) =>
      'Der Kunde kauft! ${LimonadenRegeln.geldWorte(einnahmenCent)} liegen in der Kasse.';
  static const String limonadeZuTeuer =
      'Der Kunde hat zu wenig Geld – der Becher ist ihm zu teuer. Er geht ohne.';
  static const String limonadeAusverkauft =
      'Ausverkauft! Die Krüge sind leer – dieser Kunde geht ohne Becher.';
  static String limonadeGewinn(int gewinnCent) =>
      'Juhu! Du hast ${LimonadenRegeln.geldWorte(gewinnCent)} Gewinn! Die Kasse ist voller als dein Geldbeutel vorher.';
  static const String limonadeGleichstand =
      'Gleich viel! Die Kunden haben bezahlt, was die Krüge gekostet haben.';
  static String limonadeVerlust(int verlustCent) =>
      'Diesmal ${LimonadenRegeln.geldWorte(verlustCent)} Verlust: Die Krüge haben mehr gekostet als die Kunden bezahlt haben.';
  static const String limonadeNochmal =
      'Versuch es nochmal! Kauf weniger Krüge oder wähle einen anderen Preis!';

  /// Bäumchen-Bank auf der Zinsinsel (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP13): Kosmo erklärt den Ort (Vorlage des Konzept-
  /// Entwurfs: „Leg dein Geld an. Mit der Zeit wächst es!“), meldet das
  /// angelegte Geld ([bankGeldAngelegt]), jeden vergangenen Tag
  /// ([bankTagVergegangen]), die reifen Früchte als Zinsen
  /// ([bankFruechteReif]), ein zu frühes Ernten ([bankZuFrueh]) und die
  /// Ernte ([bankFertig]). Jeder Satz kurz genug für die vier Zeilen der
  /// Seitenpalte auf dem Fire HD 10, ohne Vorwurf; Beträge nennt Kosmo in
  /// Worten ([BankRegeln.geldWorte]).
  static const String bankAnleitung =
      'Leg dein Geld in die Erde! Lass dann Tage vergehen – dein Geld wächst!';
  static String bankMuenzeGelegt(int angelegtCent, int restStuecke) =>
      'Schon ${BankRegeln.geldWorte(angelegtCent)} in der Erde! '
      '${restStuecke == 1 ? 'Noch ein Stück' : 'Noch $restStuecke Stück'}.';
  static String bankGeldAngelegt(int angelegtCent) =>
      '${BankRegeln.geldWorte(angelegtCent)} liegen in der Erde. Tippe die Sonne, dann vergeht ein Tag!';
  static String bankTagVergegangen(int tag, int restTage) =>
      'Tag $tag: Das Bäumchen wächst! '
      '${restTage == 1 ? 'Noch ein Tag' : 'Noch $restTage Tage'} bis die Früchte reif sind.';
  static String bankFruechteReif(int zinsenCent) =>
      'Schau, Früchte! Das sind deine Zinsen: ${BankRegeln.geldWorte(zinsenCent)} dazu. Ernte sie!';
  static const String bankZuFrueh =
      'Noch nicht! Das Geld braucht Zeit zum Wachsen. Lass erst die Tage vergehen!';
  static String bankFertig(int zinsenCent, int gewachsenCent) =>
      'Juhu! Du hast ${BankRegeln.geldWorte(zinsenCent)} Zinsen geerntet: Jetzt sind es ${BankRegeln.geldWorte(gewachsenCent)}!';
  static const String bankNochmal =
      'Alles auf Anfang! Leg dein Geld wieder in die Erde!';

  /// „Leihen kostet etwas“ auf der Zinsinsel (Issue „Sechs neue Welten mit 18
  /// Minispielen“, AP14): Kosmo erklärt den Ort (Vorlage des Konzept-
  /// Entwurfs: „Kosmo leiht dir 5 Euro und will 6 Euro zurück“), fordert nach
  /// „Los!“ zum Nehmen auf ([leihenNehmen]), erklärt nach dem Nehmen die
  /// Rückgabe samt roter Münze ([leihenGeliehen]), zählt jedes zurückgelegte
  /// Stück ([leihenStueckZurueck]), hebt die rote Münze hervor
  /// ([leihenRoteZurueck]), korrigiert ein „Fertig“ ohne sie
  /// ([leihenRoteFehlt]) und schließt ab ([leihenFertig], [leihenNochmal]).
  /// Jeder Satz kurz genug für die vier Zeilen der Seitenpalte auf dem Fire
  /// HD 10, ohne Vorwurf; Beträge nennt Kosmo in Worten
  /// ([BankRegeln.geldWorte]).
  static const String leihenAnleitung =
      'Kosmo leiht dir Geld! Gib es zurück – plus eine rote Münze: Leihen kostet etwas!';
  static const String leihenNehmen = 'Tippe die Hand und nimm das Geld von Kosmo!';

  /// Das Geld liegt beim Kind: [geliehenCent] in gleich großen Stücken.
  static String leihenGeliehen(int geliehenCent) =>
      'Hier sind ${BankRegeln.geldWorte(geliehenCent)}! Gib alle Stücke zurück – und die rote Münze aus deinem Beutel!';

  /// [anzahl] von [gesamt] geliehenen Stücken liegen wieder bei Kosmo; sind
  /// alle zurück, fehlt nur noch die rote Münze.
  static String leihenStueckZurueck(int anzahl, int gesamt) => anzahl == gesamt
      ? 'Alle $gesamt Stücke sind zurück! Jetzt fehlt nur noch die rote Münze!'
      : 'Schon $anzahl von $gesamt Stücken zurück!';
  static const String leihenRoteZurueck =
      'Die rote Münze ist von deinem eigenen Geld – das kostet das Leihen!';
  static const String leihenRoteFehlt =
      'Da fehlt noch die rote Münze aus deinem Beutel! Geliehenes kommt teurer zurück!';

  /// Alles zurück: [zurueckCent] zurückgegeben, aber nur [geliehenCent]
  /// bekommen – [kostenCent] hat das Leihen gekostet.
  static String leihenFertig(int geliehenCent, int zurueckCent, int kostenCent) =>
      'Juhu! Du hast ${BankRegeln.geldWorte(zurueckCent)} zurückgegeben, aber nur ${BankRegeln.geldWorte(geliehenCent)} bekommen. Leihen kostet ${BankRegeln.geldWorte(kostenCent)}!';
  static const String leihenNochmal = 'Alles auf Anfang! Kosmo leiht dir wieder Geld!';

  /// Ein Ort, dessen Minispiel erst mit einem späteren Paket kommt (AP1:
  /// die beiden anderen Orte des Wunschmonds): Die Kachel ist geschlossen
  /// und Kosmo sagt beim Antippen kindgerecht, dass hier noch zu ist.
  static const String ortNochZu =
      'Hier ist noch zu! Hier baut Kosmo noch. Schau später wieder vorbei!';
}

/// Zusatz-Hinweis aus dem Spielbereich (Issue „Münze nur angetippt: keine
/// Hilfe, dass man ziehen muss“, AP1).
///
/// Ein Zieh-Objekt tief im Spielbereich – z. B. eine Münze – hat keinen
/// Zugriff auf den Textzustand seines Screens. Über diesen Kanal bittet es
/// den sichtbaren [Companion], einen Satz zu zeigen und vorzulesen: Tippt das
/// Kind eine Münze nur an, sagt Kosmo „Halte die Münze fest und zieh sie mit
/// dem Finger!“, ohne dass der Screen einen Fehler zählt oder einen Betrag
/// ändert. Der Zusatz bleibt stehen, bis der Screen selbst einen neuen
/// Hinweis meldet ([Companion.text] oder [Companion.ereignisNr] ändern sich)
/// oder der Kanal zurückgesetzt wird ([zuruecksetzen] – ohne neues Vorlesen).
///
/// Es gibt genau eine Instanz ([instanz]): Ein Tipp auf eine Münze trifft
/// immer den obersten Bildschirm, und nur der Companion der obersten Route
/// übernimmt die Meldung – die eingehängten Routen darunter (Spielwelt, Ort)
/// bleiben stumm. Ein Companion übernimmt zudem nur Meldungen, die nach
/// seinem Erscheinen ausgelöst werden ([folge]) – ein Hinweis aus einem
/// früheren Bildschirm (oder aus einem früheren Test) bleibt wirkungslos.
class KosmoZusatzHinweis extends ChangeNotifier {
  KosmoZusatzHinweis._();

  /// Die eine Instanz der App.
  static final KosmoZusatzHinweis instanz = KosmoZusatzHinweis._();

  String? _text;
  int _folge = 0;

  /// Der zuletzt gemeldete Satz; `null`, wenn keiner (mehr) gilt.
  String? get text => _text;

  /// Zähler der Meldungen: Jeder [zeigen]-Aufruf erhöht ihn. Ein Companion
  /// übernimmt nur Meldungen mit höherer Nummer als bei seinem Erscheinen –
  /// und spricht denselben Satz so auch erneut, wenn das Kind nochmals tippt.
  int get folge => _folge;

  /// Meldet [text] als neuen Hinweis: Der Companion zeigt und spricht ihn.
  void zeigen(String text) {
    _text = text;
    _folge++;
    notifyListeners();
  }

  /// Nimmt den Hinweis zurück: Der Companion zeigt wieder den Hinweis des
  /// Screens, ohne ihn neu vorzulesen. Ohne gültigen Hinweis passiert nichts.
  void zuruecksetzen() {
    if (_text == null) return;
    _text = null;
    notifyListeners();
  }
}

/// Die Begleitfigur „Kosmo“ mit Sprechblase (AK11).
///
/// Kosmo ist eine kleine Münz-Rakete mit Gesicht. Er zeigt jeden Hinweis als
/// kurze Sprechblase mit Text **und** Lautsprecher-Symbol und liest ihn
/// automatisch vor; ein Tipp auf die Blase (oder den Lautsprecher) wiederholt
/// die Sprachausgabe – so verstehen Kinder ohne Lesekenntnisse jede
/// Anleitung (Anforderung 5 und 6).
///
/// Die Sprachausgabe läuft über den [SpeechService]: als Parameter injiziert
/// (Widget-Tests) oder aus dem umliegenden [ServiceScope] geholt
/// (Produktiv-Code und Abnahmetests).
///
/// Animiert ist Kosmo nur **endlich** (~2,4 s pro Hinweis): Endlose
/// Animationen würden `pumpAndSettle` in Tests niemals enden lassen.
///
/// Als Leiste (UI-Überholung 2, Teil 2 – AP3, Entwurf `02_welt_*`) füllt
/// [Companion] die Breite, die der Screen ihr gibt: Kosmo links, die Blase
/// rechts daneben bis zum Rand. Ein Satz, der in eine Zeile passt, steht in
/// einer Zeile; längere brechen an Wortgrenzen um. Ein Element rechts neben
/// der Leiste (Bild-Demo, Spiel-Knopf) legt der Screen in eine `Row` neben
/// die Leiste (`Expanded`) – die Blase nimmt die Breite dazwischen.
///
/// Für Screens mit **reservierter** Kosmo-Fläche ([CompanionFlaeche], Issue
/// „Kosmo überlappt interaktive Elemente“) begrenzt der Aufrufer die Blase:
/// [maxLines] kürzt längere Texte auf dem Bildschirm mit Auslassung, und
/// [blasenHoehe] gibt ihr eine feste, nur aus dem Textstil berechnete Höhe –
/// die Fläche wächst nie mit dem Text und kann nichts verdecken. Ohne diese
/// Parameter verhält sich die Leiste wie bisher (Mindesthöhe [size], kein
/// Umbruchlimit). Die Vorlesefunktion bekommt immer den vollständigen Text.
///
/// Wann Kosmo spricht (Issue „Spielstand sicher speichern …“, AP10 – Kosmo
/// wiederholt denselben Tipp): beim Auftauchen, bei einem Tipp auf die Blase
/// und bei jedem **neuen Ereignis** – ein anderer Text oder, bei gleichem
/// Text, eine neue [ereignisNr]. So hört das Kind einen Tipp auch dann
/// wieder, wenn es denselben Fehler gleich noch einmal macht.
///
/// Zusatz-Hinweise aus dem Spielbereich ([KosmoZusatzHinweis], Issue „Münze
/// nur angetippt“, AP1): Tippt ein Kind eine ziehbare Münze nur an, zeigt und
/// spricht Kosmo den gemeldeten Satz, bis der Screen selbst einen neuen
/// Hinweis meldet ([text] oder [ereignisNr] ändern sich) oder der Kanal
/// zurückgesetzt wird. Der Screen braucht dafür keinen eigenen Zustand; ein
/// Neuaufbau des Elternteils mit unverändertem Hinweis lässt den Zusatz
/// stehen und liest nichts erneut vor.
class Companion extends StatefulWidget {
  const Companion({
    super.key,
    required this.text,
    this.ereignisNr,
    this.sprache,
    this.size = 104,
    this.figurBreite,
    this.maxLines,
    this.blasenHoehe,
    this.abstand = AppSpacing.s4,
    this.richtung = Axis.horizontal,
    this.textStil,
    this.kompakt = false,
  });

  /// Der Hinweistext; er erscheint in der Sprechblase und wird vorgelesen.
  /// In Widget-Tests kann die Anzeige über [CompanionTextOverride] ersetzt
  /// werden – vorgelesen wird dieser Text hier stets.
  final String text;

  /// Nummer des Hinweis-Ereignisses: Die auslösende Stelle zählt jede
  /// Fehler-Situation fortlaufend (0 = noch keine). Ändert sie sich, liest
  /// Kosmo den Hinweis erneut vor, auch wenn [text] derselbe bleibt (AK21).
  /// `null` (Standard) → nur ein neuer Text löst das Vorlesen aus, wie bisher
  /// (Begrüßungen und Anleitungen).
  final int? ereignisNr;

  /// Sprachausgabe; `null` → aus dem [ServiceScope] genommen.
  final SpeechService? sprache;

  /// Größe (Höhe) der Kosmo-Figur in dp; zugleich Mindesthöhe der Blase im
  /// regulären Modus.
  final double size;

  /// Optionale Breite des Raketen-Slots in dp; `null` → quadratisch ([size]).
  final double? figurBreite;

  /// Höchstens so viele Zeilen zeigt die Blase; mehr werden mit „…“
  /// abgekürzt. `null` → kein Limit (Text bricht frei um).
  final int? maxLines;

  /// Feste Höhe (bzw. bei [kompakt] maximale Höhe) der Blase in dp. Muss zu
  /// [maxLines] passen – [blasenHoeheFuer] rechnet sie aus dem Textstil.
  final double? blasenHoehe;

  /// Abstand zwischen Kosmo-Figur und Blase in dp.
  final double abstand;

  /// Anordnung: Kosmo links, Blase rechts (Standard) – oder in der
  /// Seitenpalte Kosmo oben, Blase darunter ([Axis.vertical]).
  final Axis richtung;

  /// Optionaler Textstil des Hinweises; `null` → [kosmoBlasenStil].
  final TextStyle? textStil;

  /// Kompakte Darstellung für die 64-dp-Fußzeile im Phone-Querformat:
  /// vertikal mittig, Blase ab [AppTouch.min] (48 dp) bis [blasenHoehe] hoch,
  /// kompakter Innenabstand und Lautsprecher.
  final bool kompakt;

  @override
  State<Companion> createState() => _CompanionState();
}

/// Textstil des Hinweises in der Sprechblase (Fließtext, halbfett). Die
/// reservierte Fläche rechnet ihre Höhe mit demselben Stil
/// ([blasenHoeheFuer] in `companion_flaeche.dart`).
TextStyle get kosmoBlasenStil =>
    AppText.fliessFett.copyWith(fontWeight: FontWeight.w500);

class _CompanionState extends State<Companion>
    with SingleTickerProviderStateMixin {
  static const Duration _dauer = Duration(milliseconds: 2400);

  late final AnimationController _wippe = AnimationController(
    vsync: this,
    duration: _dauer,
  );
  Timer? _sprichtZurueck;
  bool _spricht = false;
  bool _bereitsVorgestellt = false;

  /// Das Ereignis (Text und Nummer), das Kosmo zuletzt vorgelesen hat –
  /// Vergleichsmaßstab für [_neuesEreignis]. Vor dem ersten Vorlesen ist es
  /// nicht gesetzt; der erste Hinweis läuft über [didChangeDependencies].
  (String, int?)? _zuletztGesprochen;

  /// Der Hinweis des Screens ([Companion.text], [Companion.ereignisNr]), den
  /// dieser Companion zuletzt gesehen hat (ab [initState]): Ein Neuaufbau des
  /// Elternteils mit unverändertem Hinweis ist kein neues Ereignis und löst
  /// auch einen gezeigten Zusatz-Hinweis ([KosmoZusatzHinweis]) nicht ab.
  late (String, int?) _letzterScreenHinweis;

  /// Der gerade gezeigte Zusatz-Hinweis aus dem Spielbereich
  /// ([KosmoZusatzHinweis]); `null` → Kosmo zeigt den Hinweis des Screens.
  String? _zusatzText;

  /// Folgen-Nummer des zuletzt übernommenen Zusatz-Hinweises – beim
  /// Erscheinen der aktuelle Stand, damit ein Hinweis aus einem früheren
  /// Bildschirm (oder Test) wirkungslos bleibt.
  int _geseheneZusatzFolge = KosmoZusatzHinweis.instanz.folge;

  /// Was Kosmo gerade zeigt und spricht: der Zusatz-Hinweis, solange der
  /// Screen keinen neuen Hinweis meldet, sonst seinen eigenen Text.
  String get _aktuellerText => _zusatzText ?? widget.text;

  @override
  void initState() {
    super.initState();
    _letzterScreenHinweis = (widget.text, widget.ereignisNr);
    KosmoZusatzHinweis.instanz.addListener(_beimZusatzHinweis);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Der ServiceScope steht erst hier bereit – der erste Hinweis wird
    // genau einmal vorgelesen, sobald Kosmo auftaucht.
    if (!_bereitsVorgestellt) {
      _bereitsVorgestellt = true;
      _sprechen();
    }
  }

  @override
  void didUpdateWidget(Companion old) {
    super.didUpdateWidget(old);
    final screen = (widget.text, widget.ereignisNr);
    if (screen != _letzterScreenHinweis) {
      // Der Screen meldet einen neuen Hinweis (Text oder Ereignis): Er löst
      // einen gezeigten Zusatz-Hinweis ab und hat wieder das Wort.
      _letzterScreenHinweis = screen;
      _zusatzText = null;
    }
    if (_neuesEreignis) _sprechen();
  }

  @override
  void dispose() {
    KosmoZusatzHinweis.instanz.removeListener(_beimZusatzHinweis);
    _sprichtZurueck?.cancel();
    _wippe.dispose();
    super.dispose();
  }

  SpeechService? get _dienst =>
      widget.sprache ?? ServiceScope.maybeOf(context)?.sprache;

  /// Neues Ereignis seit dem letzten Vorlesen? Entweder ein anderer Text –
  /// oder, bei gleichem Text, eine andere Ereignis-Nummer: dieselbe
  /// Fehler-Situation noch einmal (AP10, AK21). Bleibt beides gleich, schweigt
  /// Kosmo (ein Neuaufbau des Parents ist kein neues Ereignis).
  bool get _neuesEreignis =>
      _zuletztGesprochen != (_aktuellerText, widget.ereignisNr);

  /// Meldung des Zusatz-Kanals ([KosmoZusatzHinweis.instanz]): Eine neue
  /// Meldung (höhere [KosmoZusatzHinweis.folge]) zeigt und spricht Kosmo –
  /// auch denselben Satz noch einmal, wenn das Kind erneut tippt. Ein
  /// Zurücksetzen stellt den Hinweis des Screens wieder her, ohne ihn neu
  /// vorzulesen – auch nicht, wenn der Screen danach mit unverändertem
  /// Hinweis neu aufbaut (in der Bank baut das Einzahlen die Szene sofort
  /// neu).
  ///
  /// Nur der Companion des obersten Bildschirms reagiert: Die Routen darunter
  /// (Spielwelt, Ort) bleiben beim Navigieren eingehängt – ihre Kosmos dürfen
  /// den Hinweis weder mitsprechen noch später beim Zurückkehren zeigen.
  void _beimZusatzHinweis() {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final kanal = KosmoZusatzHinweis.instanz;
    if (kanal.folge != _geseheneZusatzFolge) {
      _geseheneZusatzFolge = kanal.folge;
      final text = kanal.text;
      if (text == null) return;
      _zusatzText = text;
      _sprechen();
      return;
    }
    if (_zusatzText != null && kanal.text == null) {
      // Der Screen-Hinweis gilt wieder. Er wurde vor dem Zusatz bereits
      // vorgelesen (hätte er sich seitdem geändert, hätte [didUpdateWidget]
      // den Zusatz schon verworfen und dieser Zweig griffe nicht) – als
      // zuletzt gesprochen vermerken, damit ein Neuaufbau des Screens mit
      // unverändertem Hinweis ihn nicht noch einmal liest.
      setState(() {
        _zusatzText = null;
        _zuletztGesprochen = (widget.text, widget.ereignisNr);
      });
    }
  }

  void _sprechen() {
    // Sprich den Hinweis vor (AK11). Schlägt der Dienst fehl, bleibt der
    // Text samt Lautsprecher-Symbol trotzdem sichtbar.
    final dienst = _dienst;
    if (dienst != null) unawaited(dienst.speak(_aktuellerText));
    _zuletztGesprochen = (_aktuellerText, widget.ereignisNr);
    _sprichtZurueck?.cancel();
    setState(() => _spricht = true);
    _wippe.forward(from: 0);
    _sprichtZurueck = Timer(_dauer, () {
      if (mounted) setState(() => _spricht = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Nur die Anzeige kann in Widget-Tests überschrieben werden
    // (CompanionTextOverride); Vorlesen und Semantik bleiben beim Quelltext.
    final angezeigt = CompanionTextOverride.von(context) ?? _aktuellerText;
    return Semantics(
      label: 'Kosmo sagt: $_aktuellerText',
      // Die Kosmo-Leiste füllt die Breite, die der Screen ihr gibt: Kosmo
      // links, die Sprechblase rechts daneben bis zum Rand (Entwurf
      // `02_welt_*`, UI-Überholung 2, Teil 2 – AP3). Elemente rechts neben
      // der Leiste (Bild-Demo, Spiel-Knopf) nimmt der aufrufende Screen in
      // einer Row neben der Leiste auf – die Blase bekommt die Breite
      // dazwischen. In der Seitenpalte ([richtung] vertikal) steht Kosmo
      // oben und die Blase füllt die Breite darunter.
      child: LayoutBuilder(
        builder: (context, mass) {
          final figur = _KosmoFigur(
            size: widget.size,
            breite: widget.figurBreite,
            wippe: _wippe,
            spricht: _spricht,
          );
          if (widget.richtung == Axis.vertical) {
            return Column(
              key: const Key('companion'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                figur,
                SizedBox(height: widget.abstand),
                SizedBox(width: double.infinity, child: _blase(angezeigt)),
              ],
            );
          }
          // Ohne Breitengrenze des Elternteils (z. B. in einem FittedBox)
          // gibt es keinen „Rest“ zu füllen; die Blase schrumpft dann auf
          // ihren Text. Alle Screens geben der Leiste eine Breite.
          final fuellend = mass.hasBoundedWidth;
          return Row(
            key: const Key('companion'),
            mainAxisSize: fuellend ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: widget.kompakt
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.end,
            children: [
              figur,
              SizedBox(width: widget.abstand),
              if (fuellend)
                Expanded(child: _blase(angezeigt))
              else
                Flexible(child: _blase(angezeigt)),
            ],
          );
        },
      ),
    );
  }

  Widget _blase(String angezeigt) => _Sprechblase(
    text: angezeigt,
    pulse: _wippe,
    wiederholen: _sprechen,
    minHoehe: widget.size,
    hoehe: widget.blasenHoehe,
    maxLines: widget.maxLines,
    textStil: widget.textStil,
    kompakt: widget.kompakt,
  );
}

/// Kosmo selbst (Münz-Rakete mit Gesicht). Nur die Figur wippt und hüpft
/// beim Sprechen – nicht die Leiste: Die Blase füllt die ganze Breite, eine
/// Drehung um die Leisten-Mitte ließe ihre Enden weit ausschlagen.
class _KosmoFigur extends StatelessWidget {
  const _KosmoFigur({
    required this.size,
    required this.wippe,
    required this.spricht,
    this.breite,
  });

  /// Höhe der Figur in dp.
  final double size;

  /// Optionale Breite des Raketen-Slots in dp (`null` → quadratisch [size]).
  final double? breite;

  /// Endliche Sprech-Animation (0 → 1).
  final Animation<double> wippe;

  /// Spricht Kosmo gerade? Nur dann gibt es Ausschlag.
  final bool spricht;

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary um die Wipp-Animation (Entwurf Abschnitt 6): Kosmo
    // bewegt sich andauernd – ohne Grenze würde bei jedem Frame die ganze
    // Szene dahinter mit neu gezeichnet.
    return SizedBox(
      key: const Key('maskottchen'),
      width: breite ?? size,
      height: size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: wippe,
          builder: (context, kind) {
            // Kosmo wippt beim Sprechen und beruhigt sich dann wieder.
            final t = wippe.value;
            final ausschlag = spricht ? (1 - t) : 0.0;
            final drehung = math.sin(t * math.pi * 4) * 0.10 * ausschlag;
            final hop = math.sin(t * math.pi * 6) * 3.0 * ausschlag;
            return Transform.translate(
              offset: Offset(0, -hop),
              child: Transform.rotate(angle: drehung, child: kind),
            );
          },
          child: RepaintBoundary(
            child: Image.asset(
              'assets/images/kosmo.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sprechblase mit Text und Lautsprecher-Symbol: Tippen wiederholt die
/// Sprachausgabe (Anforderung 6: Anweisung ohne Lesekenntnisse). Während des
/// Vorlesens pulsiert das Lautsprecher-Symbol im Takt der [pulse]-Animation.
///
/// Die Blase füllt die Breite, die die Leiste ihr lässt (AP3), und ist
/// mindestens [minHoehe] hoch – so behält die Leiste ihre Höhe, egal ob der
/// Hinweis eine oder drei Zeilen braucht: Nichts springt, wenn Kosmo einen
/// anderen Text sagt. Der Text bricht an Wortgrenzen um, nur wenn er nicht in
/// eine Zeile passt; abgeschnitten wird nie – außer der Aufrufer begrenzt die
/// Blase (reservierte Fläche, [CompanionFlaeche]): Dann hat sie die feste
/// Höhe [hoehe], der Text höchstens [maxLines] Zeilen mit Auslassung, und
/// die Blase schneidet hart als Sicherheitsnetz (Entwurf Abschnitt 6).
class _Sprechblase extends StatelessWidget {
  const _Sprechblase({
    required this.text,
    required this.pulse,
    required this.wiederholen,
    required this.minHoehe,
    this.hoehe,
    this.maxLines,
    this.textStil,
    this.kompakt = false,
  });

  final String text;
  final Animation<double> pulse;
  final VoidCallback wiederholen;

  /// Mindesthöhe der Blase (Höhe der Kosmo-Figur im regulären Modus).
  final double minHoehe;

  /// Feste Höhe (bzw. bei [kompakt] Maximalhöhe) der Blase; `null` → nur
  /// [minHoehe] als Untergrenze.
  final double? hoehe;

  /// Zeilenlimit des Texts mit Auslassung; `null` → keins.
  final int? maxLines;

  /// Optionaler Textstil des Hinweises; `null` → [kosmoBlasenStil].
  final TextStyle? textStil;

  /// Kompakte Darstellung für die 64-dp-Fußzeile im Phone-Querformat.
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    final begrenzt = maxLines != null;
    final innenPadding = kompakt
        ? const EdgeInsets.fromLTRB(
            AppSpacing.s12,
            AppSpacing.s4,
            AppSpacing.s8,
            AppSpacing.s4,
          )
        : const EdgeInsets.fromLTRB(AppSpacing.s16, 10, 10, 10);
    final lautsprecherPadding = kompakt ? AppSpacing.s4 : AppSpacing.s8;
    final lautsprecherGroesse = kompakt ? 24.0 : 32.0;

    return KeyedSubtree(
      key: const Key('hinweis-leiste'),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: kompakt ? AppTouch.min : (hoehe ?? minHoehe),
          maxHeight: hoehe ?? double.infinity,
        ),
        child: Material(
          key: const Key('companion_sprechblase'),
          color: AppColors.karte,
          clipBehavior: begrenzt ? Clip.hardEdge : Clip.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.karte),
            side: const BorderSide(color: AppColors.glassRand),
          ),
          child: InkWell(
            onTap: wiederholen,
            borderRadius: BorderRadius.circular(AppRadius.karte),
            child: Padding(
              padding: innenPadding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      key: const Key('companion_text'),
                      text,
                      maxLines: maxLines,
                      overflow: begrenzt ? TextOverflow.ellipsis : null,
                      softWrap: true,
                      style: textStil ?? kosmoBlasenStil,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  // Lautsprecher-Symbol pulsiert, während vorgelesen wird.
                  AnimatedBuilder(
                    animation: pulse,
                    builder: (context, kind) {
                      final laeuft = pulse.isAnimating;
                      final skalierung =
                          1.0 +
                          0.15 * math.sin(pulse.value * math.pi * 8).abs();
                      return Transform.scale(
                        scale: laeuft ? skalierung : 1.0,
                        child: kind,
                      );
                    },
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: AppColors.karte,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(lautsprecherPadding),
                        child: SymbolBild(
                          Symbol.lautsprecher,
                          key: const Key('companion_vorlesen'),
                          groesse: lautsprecherGroesse,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
