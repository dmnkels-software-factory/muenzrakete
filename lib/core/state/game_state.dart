import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../fehlerberichte.dart';
import '../fortschritt/freischaltung_regeln.dart';
import '../safe_json.dart';
import '../services/persistence.dart';
import '../welten/welt1_orte.dart';
import '../welten/welt_id.dart';
import 'alter_stufe.dart';
import 'character.dart';
import 'ort_fortschritt.dart';
import 'outfit.dart';

/// Hebt einen Spielstand um eine Version: Eingabe ist der Stand, wie ihn die
/// Version [von] geschrieben hat, Ausgabe der Stand in der Version
/// [von] + 1 (Issue „Spielstand sicher speichern“, AP3). Die Tabelle
/// [GameState.migrationen] führt je Version den Schritt; der erste ist die
/// Übernahme der Welt-Struktur (Issue „Sechs neue Welten …“, AP1).
typedef StandMigration = Map<String, Object?> Function(
  Map<String, Object?> stand,
);

/// Zentraler Spielzustand (Entwurf Abschnitt 3).
///
/// Alle Änderungen laufen über Methoden: validieren, ändern,
/// `notifyListeners()` und sofort speichern (Anforderung 13). Geldbeträge
/// sind immer **Cent** als `int`, nie Komma-Werte.
///
/// Belohnungen laufen über [gibBelohnung] (AP5), Einzahlen ins Sparschwein
/// über [zahleEin] und [insSparschweinLegen] (AP7); Outfit-Freischaltung und
/// -Ankleiden über die `outfit*`-Methoden (AP8). Seit Issue „Sechs neue
/// Welten …“ (AP1) trägt der Stand die Welt-Struktur: [fortschritt] je Welt
/// und Ort (geschrieben über [ortGeschafft]) und das [alter] des Kindes
/// (AP2: gesetzt über [alterSetzen], bei [charakterErstellen] ohne Angabe
/// [standardAlter]; `null` nur bei einem Altstand von vor dem Issue). Seit
/// Issue „Eltern-Bereich mit Erwachsenen-Sperre, Ton-Schalter und Alter
/// fehlt“ (AP2) trägt er die Schalter [soundAn] und [spracheAn] (gesetzt
/// über [setSoundAn] und [setSpracheAn] aus der Eltern-Seite).
///
/// AP6 (R3, R5): Wird mit einer Belohnung oder einem gemeldeten Ort eine Welt
/// vollständig, merkt der Stand die Welt in [weltenUngefeiert] vor – wie der
/// Level-Aufstieg wartet die Feier dann in der Übersicht, auch über einen
/// Neustart; [weltGefeiert] schließt sie ab. Die Raketenteile selbst werden
/// nie gespeichert, sie ergeben sich aus dem Fortschritt (`RaketenRegeln`).
class GameState extends ChangeNotifier {
  GameState({
    this.persistenz,
    this.character,
    this.taschengeldCent = _startTaschengeldCent,
    this.sparschweinCent = 0,
    this.sparzielCent = _startSparzielCent,
    this.sterne = 0,
    this.xp = 0,
    this.levelAufstiegAusstehend = false,
    this.sparzielUngefeiert = false,
    Set<String>? outfitFrei,
    Set<String>? outfitAngelegt,
    Map<WeltId, Map<String, OrtFortschritt>>? fortschritt,
    this.alter,
    Set<WeltId>? weltenUngefeiert,
    this.soundAn = true,
    this.spracheAn = true,
  }) : outfitFrei = outfitFrei ?? <String>{},
       // Invariante von Anfang an: höchstens ein Teil je Kategorie (AP7).
       outfitAngelegt = einTeilJeKategorie(outfitAngelegt ?? <String>{}),
       fortschritt = fortschritt ?? <WeltId, Map<String, OrtFortschritt>>{},
       weltenUngefeiert = weltenUngefeiert ?? <WeltId>{};

  /// Start-Taschengeld 2,00 € (Annahme der Spezifikation).
  static const int _startTaschengeldCent = 200;

  /// Sparziel 5,00 € (Entwurf: Balancing).
  static const int _startSparzielCent = 500;

  /// Schritt, in dem das Sparziel nach jeder Feier steigt: 5,00 € (Issue
  /// „Sparziel bleibt nach der Feier bei 5 €“, AP1). [_sparzielAnheben] hebt
  /// das Ziel so lange um diesen Schritt, bis es über dem Stand liegt –
  /// 11,40 € bei 5,00 € Ziel werden 15,00 €. Größer als 0, damit die Schleife
  /// immer endet.
  static const int _sparzielSchrittCent = 500;

  /// XP je Level-Aufstieg (Entwurf: Level 2 bei 100 XP, dann je +100).
  static const int xpJeLevel = 100;

  /// Version des Spielstand-Formats, die diese App schreibt (Feld `version`
  /// der Datei). Ändert sich die Form des Spielstands, steigt sie und es
  /// kommt ein Eintrag in [migrationen] dazu.
  ///
  /// Version 3 (Issue „Sechs neue Welten …“, AP6): neu `weltenUngefeiert`
  /// (Welten, deren Abschluss-Feier noch aussteht). Version 2 (AP1): neu
  /// `fortschritt` je Welt und Ort sowie `alter`. Version 1 ist das Format
  /// bis zur UI-Überholung 2.
  static const int aktuelleSpielstandVersion = 3;

  /// Die älteste Version, die diese App kennt: Spielstände ganz ohne
  /// `version`-Feld (geschrieben vor Issue „Spielstand sicher speichern“)
  /// gelten als diese Version und durchlaufen damit alle Migrationsschritte.
  static const int aeltesteSpielstandVersion = 1;

  /// Migrationen älterer Spielstände auf die aktuelle Version: Schlüssel ist
  /// die Version, **von** der aus die Funktion auf die nächste Version hebt.
  /// Ein Stand ohne passenden Schritt wird unverändert geladen (fehlende
  /// Felder bekommen ihre Standardwerte, unbekannte werden ignoriert).
  ///
  /// Schritt 1 → 2 (Issue „Sechs neue Welten …“, AP1): [uebernimmAltenStand]
  /// – ein Stand ohne Welt-Struktur bekommt seinen Fortschritt in der
  /// ersten Welt, siehe dort.
  ///
  /// Schritt 2 → 3 (AP6): [ergaenzeWeltenFeier] – fehlt `weltenUngefeiert`,
  /// wird es als leere Liste ergänzt (ein alter Stand kennt keine
  /// Abschluss-Feier; seine Raketenteile ergeben sich aus dem Fortschritt).
  static const Map<int, StandMigration> migrationen = {
    1: uebernimmAltenStand,
    2: ergaenzeWeltenFeier,
  };

  /// Ergänzt `weltenUngefeiert` in einem Stand der Version 2 (AP6): Fehlt
  /// das Feld, kommt eine leere Liste; ein vorhandener Eintrag bleibt.
  static Map<String, Object?> ergaenzeWeltenFeier(Map<String, Object?> stand) {
    if (stand.containsKey('weltenUngefeiert')) return stand;
    return {...stand, 'weltenUngefeiert': const <String>[]};
  }

  /// Spielstand-Version der Datei: der gespeicherte Wert oder – fehlt das
  /// Feld (ganz alte Spielstände) oder ist es keine Zahl – die älteste
  /// bekannte Version, damit solche Stände alle Migrationsschritte
  /// durchlaufen.
  static int versionAusJson(Map<String, Object?> json) =>
      alsInt(json, 'version', standard: aeltesteSpielstandVersion);

  /// Hebt einen Spielstand über [schritte] (produktiv [migrationen]) auf die
  /// aktuelle Version: Von der gespeicherten Version an wird jeder Schritt
  /// ausgeführt, für den es einen Eintrag gibt. Ein Stand einer **neueren**
  /// Version (die diese App nicht kennt) bleibt unverändert – er wird mit den
  /// Feldern geladen, die diese Version kennt, die übrigen werden ignoriert.
  /// Ein Fehler in einem Migrationsschritt geht an den Aufrufer ([laden] fängt
  /// ihn).
  static Map<String, Object?> migriereSpielstand(
    Map<String, Object?> json, {
    Map<int, StandMigration> schritte = migrationen,
  }) {
    var daten = json;
    final version = versionAusJson(json);
    for (var von = version; von < aktuelleSpielstandVersion; von++) {
      final schritt = schritte[von];
      if (schritt != null) daten = schritt(daten);
    }
    return daten;
  }

  /// Hat der Stand (als JSON) schon eine Welt-Struktur, ist das Feld
  /// `fortschritt` ein Objekt.
  static bool hatWeltStruktur(Map<String, Object?> stand) =>
      stand['fortschritt'] is Map;

  /// Übernahme eines Spielstands ohne Welt-Struktur (Issue „Sechs neue
  /// Welten …“, AP1; R8, Entwurf Abschnitt 3 „Migration“): Die bisherige
  /// Welt (Geldstadt, Einkaufsladen, Bank) wird die erste Welt, und die
  /// bereits gespielten Minispiele zählen als geschafft. Alles andere –
  /// Charakter, Geld, Sterne, XP, Spar-Flags, Outfits – bleibt unverändert.
  ///
  /// **Welche Orte gelten als geschafft?** Der alte Stand hat nicht
  /// aufgezeichnet, *welches* Minispiel gespielt wurde – nur *dass* eins
  /// gespielt wurde (XP oder Sterne größer null; beides gibt es nur für
  /// abgeschlossene Minispiele). Die Regel „bereits gespielte Minispiele
  /// zählen als geschafft“ lässt sich deshalb nur insgesamt erfüllen: Hat
  /// das Kind gespielt, stehen alle drei Orte der ersten Welt auf geschafft
  /// (Entwurf: 1 Stern als Platzhalter, da der alte Stand keine Sterne je
  /// Ort kennt); hat es noch nicht gespielt, bleibt alles offen. So verliert
  /// kein Kind sichtbaren Fortschritt – ein Häkchen zu viel an einem Ort
  /// schadet nicht: Der Ort bleibt spielbar, und die echten Sterne stehen
  /// oben weiter da. Umgedreht (nichts als geschafft markieren) zeigte
  /// einem Kind mit fünf Sternen eine leere erste Welt.
  ///
  /// Ein Stand, der schon eine Welt-Struktur trägt, kommt unverändert
  /// zurück (idempotent). Das [alter] bleibt `null` – die Abfrage folgt mit
  /// AP2 –, und nichts daraus verlässt das Gerät.
  static Map<String, Object?> uebernimmAltenStand(Map<String, Object?> stand) {
    if (hatWeltStruktur(stand)) return stand;
    return {...stand, 'fortschritt': fortschrittAusAltstand(stand)};
  }

  /// Der Fortschritt (`fortschritt`-Feld) aus einem alten Stand: In der
  /// ersten Welt alle drei Orte geschafft (1 Stern), wenn das Kind schon
  /// gespielt hat – sonst ein leerer Fortschritt.
  static Map<String, Object?> fortschrittAusAltstand(
    Map<String, Object?> stand,
  ) {
    final gespielt = alsInt(stand, 'xp') > 0 || alsInt(stand, 'sterne') > 0;
    if (!gespielt) return const <String, Object?>{};
    return {
      Welt1Orte.welt.name: {
        for (final ort in Welt1Orte.alle)
          ort: const OrtFortschritt(geschafft: true, sterne: 1).toJson(),
      },
    };
  }

  /// Persistenz-Schicht; `null` in reinen Modell-Tests.
  final PersistenceService? persistenz;

  /// Der Charakter des Kindes – `null`, solange noch keiner erstellt ist.
  /// Änderungen nur über [charakterErstellen] (dort wird gespeichert).
  Character? character;

  /// Ist schon ein Spielstand angelegt? (Anforderung 1: ohne Spielstand
  /// führt der erste Start direkt in die Charaktererstellung.)
  bool get spielstandVorhanden => character != null;

  int taschengeldCent;
  int sparschweinCent;

  /// Das aktuelle Sparziel in Cent: Start 5,00 € ([_startSparzielCent]); nach
  /// jeder Feier liegt es in Schritten von [_sparzielSchrittCent] über dem
  /// Stand ([sparzielGefeiert], Issue „Sparziel bleibt nach der Feier bei
  /// 5 €“, AP1). Es liegt immer strikt über dem Stand, solange kein neues
  /// Ziel erreicht ist. Alte Spielstände über dem Ziel hebt [laden] beim
  /// Laden genauso an, wenn ihr Ziel schon gefeiert war (AP2).
  int sparzielCent;
  int sterne;
  int xp;

  /// Freigeschaltete und angelegte Outfit-Teile (IDs, siehe [OutfitTeil]).
  /// `outfitFrei` sammelt **zusätzlich** freigeschaltete Teile (z. B. für
  /// spätere Geschenke); die Basisteile schalten sich über Level und Sterne
  /// frei ([outfitFreigeschaltet], AK29).
  Set<String> outfitFrei;
  Set<String> outfitAngelegt;

  /// Ist ein Level-Aufstieg noch ungefeiert (AK28)? Die Flag bleibt über den
  /// Belohnungs-Moment hinaus stehen, bis das Kind die Feier bestätigt –
  /// auch über einen App-Neustart hinweg.
  bool levelAufstiegAusstehend;

  /// Ist das Sparziel frisch erreicht, aber noch nicht gefeiert (AK23)?
  /// Wird auch gesetzt, wenn das Ziel außerhalb der Bank überschritten wird
  /// (z. B. durch eine Sparabenteuer-Runde) – die Bank feiert es dann beim
  /// nächsten Betreten. Da [sparzielGefeiert] das Ziel nach der Feier anhebt
  /// (Issue „Sparziel bleibt nach der Feier bei 5 €“, AP1), feiert jedes neue
  /// Ziel genau einmal.
  bool sparzielUngefeiert;

  /// Fortschritt je Welt und Ort (Issue „Sechs neue Welten …“, R1, R8):
  /// Welt → Orts-ID → [OrtFortschritt]. Nur Orte mit einem Eintrag stehen
  /// in der Map; ein fehlender Eintrag heißt „noch nicht gespielt“. Die
  /// erste Welt führt die IDs aus `Welt1Orte`. Ob eine Welt komplett ist
  /// oder die nächste frei wird, rechnen spätere Pakete daraus aus – es wird
  /// nichts abgeleitetes gespeichert.
  final Map<WeltId, Map<String, OrtFortschritt>> fortschritt;

  /// Alter des Kindes (6–10) oder `null`, solange es nicht angegeben wurde
  /// (R6). Steht nur im lokalen Spielstand und kommt nie in einen
  /// Fehlerbericht (R9: der Filter in `lib/fehlerberichte.dart` entfernt
  /// die Schlüssel vor dem Senden; der Spielstand wird nie angehängt).
  /// Änderungen nur über [alterSetzen] (dort wird gespeichert); Stufe und
  /// Schwierigkeitswerte liefert `alter_stufe.dart` – für ein startendes
  /// Minispiel gebündelt in [schwierigkeit].
  int? alter;

  /// Schwierigkeitswerte, mit denen ein Minispiel startet (Issue „Sechs
  /// neue Welten …“, R7, AP3): immer aus dem **aktuellen** [alter]
  /// abgeleitet (`schwierigkeitsProfil`), nie gespeichert. Ein Minispiel
  /// liest diesen Wert, wenn es startet; eine Altersänderung ([alterSetzen],
  /// AP3) liefert damit ab dem nächsten Spielstart sofort die neuen Werte –
  /// ein laufendes Spiel behält seine Werte bis zum Ende.
  SchwierigkeitsProfil get schwierigkeit => schwierigkeitsProfil(alter);

  /// Welten, deren Abschluss-Feier noch aussteht (Issue „Sechs neue Welten
  /// …“, AP6, R3): Wird eine Welt mit dem letzten Ort vollständig, kommt
  /// sie hier hinein ([gibBelohnung], [ortGeschafft] – siehe
  /// [_ortEintragen]); die Übersicht feiert sie beim nächsten Betreten,
  /// [weltGefeiert] nimmt sie wieder heraus. Wie der
  /// Level-Aufstieg übersteht die Flag einen Neustart. Nur ein Übergang
  /// feiert: Ein Stand, der eine Welt schon vollständig vorweist, ohne die
  /// Flag zu tragen, feiert nicht nach.
  final Set<WeltId> weltenUngefeiert;

  /// Spielen die Soundeffekte? (Issue „Eltern-Bereich mit Erwachsenen-Sperre,
  /// Ton-Schalter und Alter fehlt“, AP2, AK6–AK8.) Standard `true`; `false`
  /// lässt `SchaltbarerSoundService.play` nichts tun – die Sound-Schnittstelle
  /// hat nur `play` und kein `stop` (im Unterschied zu [SpeechService]).
  /// Änderungen nur über [setSoundAn] (dort wird gespeichert) – aus der
  /// Eltern-Seite hinter der Erwachsenen-Sperre.
  bool soundAn;

  /// Läuft die Sprachausgabe (Kosmo)? Wie [soundAn]: Standard `true`, `false`
  /// lässt `SchaltbarerSpeechService.speak` nichts tun; Änderungen nur über
  /// [setSpracheAn].
  bool spracheAn;

  /// Die Welt, deren Feier als Nächstes aussteht – `null`, wenn keine. Es
  /// ist immer die erste vollständig geschaffte Welt in Reihenfolge.
  WeltId? get weltFeierAusstehend {
    for (final welt in WeltId.values) {
      if (weltenUngefeiert.contains(welt) &&
          FreischaltungsRegeln.weltAbgeschlossen(this, welt)) {
        return welt;
      }
    }
    return null;
  }

  /// Schließt die Feier der [welt] ab (AP6: nach Ende der Animation oder dem
  /// Antippen) und sichert sofort.
  Future<void> weltGefeiert(WeltId welt) async {
    if (!weltenUngefeiert.remove(welt)) return;
    notifyListeners();
    await _speichern();
  }

  /// Level aus XP abgeleitet: Level 1 ab 0, Level 2 ab 100 XP, …
  int get level => 1 + xp ~/ xpJeLevel;

  /// Sternevergabe nach Fehlversuchen (Entwurf: Balancing): 3 Sterne ohne
  /// Fehler, 2 bei ein bis zwei Fehlversuchen, 1 ab drei. Es gibt nie null
  /// Sterne – jedes abgeschlossene Minispiel wird belohnt (Anforderung 14).
  static int sterneFuerFehler(int fehler) {
    if (fehler <= 0) return 3;
    if (fehler <= 2) return 2;
    return 1;
  }

  /// Belohnt ein abgeschlossenes Minispiel (AK16, Anforderung 10): XP,
  /// Taschengeld und Sterne wandern sofort in den Spielstand, die Zuhörer
  /// werden benachrichtigt (Animation in der UI) und alles wird sofort
  /// gesichert (Anforderung 13).
  ///
  /// Mit [welt] und [ort] meldet der Aufruf zugleich den Fortschritt des
  /// Orts (Issue „Sechs neue Welten …“, AP1, siehe [ortGeschafft]): Der Ort
  /// gilt ab dann als geschafft, [sterneGewinn] ist sein Ergebnis. Beides
  /// passiert in **einem** Speichervorgang – ein abgeschlossenes Minispiel
  /// bleibt für die Datei ein einziger Schreibvorgang. Wird die Welt damit
  /// vollständig, merkt der Stand ihre Feier vor (AP6, siehe
  /// [_ortEintragen]) – im selben Speichervorgang.
  Future<void> gibBelohnung({
    required int xpGewinn,
    required int centGewinn,
    required int sterneGewinn,
    WeltId? welt,
    String? ort,
  }) async {
    final levelDavor = level;
    if (welt != null && ort != null) _ortEintragen(welt, ort, sterneGewinn);
    xp += xpGewinn;
    taschengeldCent += centGewinn;
    sterne += sterneGewinn;
    // Level-Aufstieg merken (AK28): Die Feier in der Spielwelt wartet, bis
    // das Kind dort ankommt – das Belohnungs-Overlay des Minispiels feiert
    // zuerst ungestört.
    if (level > levelDavor) levelAufstiegAusstehend = true;
    notifyListeners();
    await _speichern();
  }

  /// Fortschritt am [ort] der [welt] – [OrtFortschritt.nichts] (offen),
  /// wenn dort noch nicht gespielt wurde.
  OrtFortschritt ortFortschritt(WeltId welt, String ort) =>
      fortschritt[welt]?[ort] ?? OrtFortschritt.nichts;

  /// Trägt das Ergebnis [sterne] für den [ort] der [welt] ein (ohne
  /// Benachrichtigen und Speichern – das macht der Aufrufer): Der Ort gilt
  /// als mindestens einmal geschafft (R2), die bessere Sternzahl bleibt.
  void _ortEintragen(WeltId welt, String ort, int sterne) {
    final bisher = ortFortschritt(welt, ort);
    final neu = bisher.mitErgebnis(sterne);
    if (neu == bisher) return;
    // Abschluss-Feier merken (AP6, R3): Nur der Übergang – war die Welt
    // davor nicht vollständig und ist es jetzt, feiert die Übersicht sie.
    // Ein besseres Ergebnis an einer schon vollen Welt feiert nicht erneut.
    final warKomplett = FreischaltungsRegeln.weltAbgeschlossen(this, welt);
    fortschritt.putIfAbsent(welt, () => <String, OrtFortschritt>{})[ort] = neu;
    if (!warKomplett && FreischaltungsRegeln.weltAbgeschlossen(this, welt)) {
      weltenUngefeiert.add(welt);
    }
  }

  /// Meldet einen Ort als geschafft (Issue „Sechs neue Welten …“, AP1): Er
  /// gilt ab jetzt als mindestens einmal geschafft (R2), [sterne] ist das
  /// Ergebnis des Durchlaufs – die bessere Sternzahl bleibt stehen. Die
  /// Zuhörer werden benachrichtigt und der Stand sofort gesichert
  /// (Anforderung 13). Die Minispiele der ersten Welt melden ihren Ort über
  /// die Belohnung ([gibBelohnung] mit `welt` und `ort`), damit ein
  /// Abschluss ein einziger Speichervorgang bleibt; diese Methode ist für
  /// alles, was einen Ort ohne Belohnung einträgt.
  Future<void> ortGeschafft(
    WeltId welt,
    String ort, {
    required int sterne,
  }) async {
    final bisher = ortFortschritt(welt, ort);
    _ortEintragen(welt, ort, sterne);
    if (bisher == ortFortschritt(welt, ort)) return;
    notifyListeners();
    await _speichern();
  }

  /// Ist das Sparziel erreicht (AK23)? Der Fortschrittsbalken der Bank und
  /// die Feier lesen dieses Flag.
  bool get sparzielErreicht => sparschweinCent >= sparzielCent;

  /// Zahlt eigenes Taschengeld ins Sparschwein ein (AK24, Anforderung 9): Der
  /// Betrag wandert sofort vom Taschengeld ins Sparschwein, die Zuhörer
  /// werden benachrichtigt (Kontostand aktualisiert sich sofort) und alles
  /// wird gesichert (Anforderung 13). Nicht positive oder zu große Beträge
  /// werden ignoriert – die UI bietet nur Münzen an, die das Kind besitzt.
  Future<void> zahleEin(int cent) async {
    if (cent <= 0 || cent > taschengeldCent) return;
    final erreichtDavor = sparzielErreicht;
    taschengeldCent -= cent;
    sparschweinCent += cent;
    if (!erreichtDavor && sparzielErreicht) sparzielUngefeiert = true;
    notifyListeners();
    await _speichern();
  }

  /// Legt gespartes Spielgeld einer Sparabenteuer-Runde ins Sparschwein
  /// (AK22, AK26, Entwurf: „eingezahltes Geld bleibt zusätzlich im Schwein“).
  /// Vom Taschengeld wird nichts abgezogen – die Runden-Münzen sind Spielgeld.
  Future<void> insSparschweinLegen(int cent) async {
    if (cent <= 0) return;
    final erreichtDavor = sparzielErreicht;
    sparschweinCent += cent;
    // Wird das echte Sparziel hier überschritten, feiert die Bank beim
    // nächsten Betreten (AK23) – die Runde selbst feiert ihr Runden-Ziel.
    if (!erreichtDavor && sparzielErreicht) sparzielUngefeiert = true;
    notifyListeners();
    await _speichern();
  }

  /// Bestätigt die Sparziel-Feier (AK23): Erst der „Juhu!“-Button nimmt die
  /// Flag zurück – vorher bleibt die Feier auch über einen Neustart stehen.
  ///
  /// Seit Issue „Sparziel bleibt nach der Feier bei 5 €“ (AP1) startet mit der
  /// Feier ein neues, höheres Ziel: [sparzielCent] wird in Schritten von
  /// [_sparzielSchrittCent] über den Stand angehoben ([_sparzielAnheben]) und
  /// im selben Speichervorgang mit der Flag gesichert. Das nächste Erreichen
  /// des Ziels feiert damit wieder ([zahleEin], [insSparschweinLegen]).
  Future<void> sparzielGefeiert() async {
    sparzielUngefeiert = false;
    _sparzielAnheben();
    notifyListeners();
    await _speichern();
  }

  /// Hebt das Sparziel in Schritten von [_sparzielSchrittCent] an, bis es
  /// **über** dem aktuellen Stand liegt:
  /// `while (sparzielCent <= sparschweinCent) sparzielCent += Schritt;`.
  /// Liegt der Stand genau auf dem Ziel, hebt auch das an (15,00 € bei
  /// 15,00 € Ziel werden 20,00 €). Ohne Speichern und Benachrichtigen – das
  /// machen die Aufrufer ([sparzielGefeiert] nach der Feier, [laden] für
  /// alte Spielstände, AP2). Idempotent: Liegt das Ziel schon über dem
  /// Stand, ändert sich nichts.
  void _sparzielAnheben() {
    while (sparzielCent <= sparschweinCent) {
      sparzielCent += _sparzielSchrittCent;
    }
  }

  /// Bestätigt die Level-Up-Feier (AK28).
  Future<void> levelAufstiegGefeiert() async {
    levelAufstiegAusstehend = false;
    notifyListeners();
    await _speichern();
  }

  /// Schaltet die Soundeffekte an oder aus (Issue „Eltern-Bereich …“, AP2,
  /// AK6–AK8): Das Feld steht sofort (der Schalter-Wrapper der Dienste liest
  /// es bei jedem Aufruf), die Zuhörer werden benachrichtigt und der Stand
  /// wird gesichert – wie [levelAufstiegGefeiert]. Der Wert überlebt damit
  /// den Neustart.
  Future<void> setSoundAn(bool an) async {
    soundAn = an;
    notifyListeners();
    await _speichern();
  }

  /// Schaltet die Sprachausgabe an oder aus (AP2, AK6–AK8) – wie
  /// [setSoundAn].
  Future<void> setSpracheAn(bool an) async {
    spracheAn = an;
    notifyListeners();
    await _speichern();
  }

  /// Angezogene Outfit-Teile als Aufzählung (für den Charakter-Renderer).
  Set<OutfitTeil> get angezogeneOutfits =>
      outfitAngelegt.map(OutfitTeil.ausId).whereType<OutfitTeil>().toSet();

  /// Ist dieses Outfit-Teil freigeschaltet (AK29)? Abgeleitet aus Level und
  /// Sternen – oder zusätzlich im Spielstand freigeschaltet.
  bool outfitFreigeschaltet(OutfitTeil teil) =>
      outfitFrei.contains(teil.id) ||
      teil.freigeschaltet(level: level, sterne: sterne);

  /// Ist dieses Outfit-Teil aktuell angezogen (AK30)?
  bool outfitAngezogen(OutfitTeil teil) => outfitAngelegt.contains(teil.id);

  /// Das angezogene Teil der Kategorie [kategorie] – `null`, wenn keins
  /// angezogen ist (in der Garderobe die Auswahl „Ohne“). Es gibt höchstens
  /// eines: Teile einer Kategorie schließen sich gegeseitig aus (AP7).
  OutfitTeil? outfitDerKategorie(OutfitKategorie kategorie) {
    for (final id in outfitAngelegt) {
      final teil = OutfitTeil.ausId(id);
      if (teil != null && teil.kategorie == kategorie) return teil;
    }
    return null;
  }

  /// Legt ein Outfit-Teil an (AK30) und sichert sofort (Anforderung 13).
  /// Gesperrte Teile werden ignoriert – die UI zeigt sie nur eingeschränkt.
  ///
  /// Teile derselben Kategorie schließen sich gegeseitig aus (UI-Überholung 2,
  /// Teil 2 – AP7): Wählt das Kind einen Zauberhut, während es die Kappe
  /// trägt, wird die Kappe ausgezogen. Auf dem Kopf sitzt nie mehr als ein
  /// Teil – Hut und Kappe überlagern sich nicht mehr.
  Future<void> outfitAnlegen(OutfitTeil teil) async {
    if (!outfitFreigeschaltet(teil) || outfitAngezogen(teil)) return;
    outfitAngelegt.removeWhere(
      (id) =>
          id != teil.id && OutfitTeil.ausId(id)?.kategorie == teil.kategorie,
    );
    outfitAngelegt.add(teil.id);
    notifyListeners();
    await _speichern();
  }

  /// Zieht ein Outfit-Teil aus und sichert sofort.
  Future<void> outfitAblegen(OutfitTeil teil) async {
    if (!outfitAngezogen(teil)) return;
    outfitAngelegt.remove(teil.id);
    notifyListeners();
    await _speichern();
  }

  /// Zieht alle Teile der Kategorie [kategorie] aus – in der Garderobe die
  /// Auswahl „Ohne“ (AP7). Ist nichts angezogen, passiert nichts.
  Future<void> outfitKategorieAblegen(OutfitKategorie kategorie) async {
    if (outfitDerKategorie(kategorie) == null) return;
    outfitAngelegt.removeWhere(
      (id) => OutfitTeil.ausId(id)?.kategorie == kategorie,
    );
    notifyListeners();
    await _speichern();
  }

  /// Reduziert angezogene Teile auf **eines je Kategorie** (AP7): Alte
  /// Spielstände (vor der Kopf-Exklusivität) können Hut, Kappe und Brille
  /// gleichzeitig angezogen haben. Bleiben soll das **zuletzt angezogene**
  /// Teil – das letzte der Kategorie in der Liste, denn `outfitAngelegt`
  /// führt die Reihenfolge des Anziehens (ein erneut angezogenes Teil steht
  /// hinten). Unbekannte IDs (Teile einer künftigen Version) bleiben
  /// unangetastet, wie überall im Spielstand.
  static Set<String> einTeilJeKategorie(Set<String> angezogen) {
    // Das letzte Teil je Kategorie gewinnt.
    final behalten = <OutfitKategorie, String>{};
    for (final id in angezogen) {
      final kategorie = OutfitTeil.ausId(id)?.kategorie;
      if (kategorie != null) behalten[kategorie] = id;
    }
    final ergebnis = <String>{};
    for (final id in angezogen) {
      final teil = OutfitTeil.ausId(id);
      if (teil == null || behalten[teil.kategorie] == id) ergebnis.add(id);
    }
    return ergebnis;
  }

  /// Legt den Spielstand mit dem gestalteten Charakter an (AK7) und sichert
  /// ihn sofort. Ruft das Kind die Methode erneut auf, wird nur der Charakter
  /// aktualisiert – Geld, Fortschritt und Alter bleiben unverändert.
  ///
  /// Der angelegte Stand ist immer vollständig (Issue „Sechs neue Welten …“,
  /// R6): Steht noch kein [alter] im Stand, bekommt er [standardAlter]. In
  /// der App fragt der Start das Alter vor dem Anlegen (nicht wegklickbar,
  /// [alterSetzen]) – die Wahl bleibt erhalten. Die Vorgabe greift nur, wenn
  /// der Stand ohne Angabe angelegt wird, und sorgt dafür, dass
  /// `alter == null` eindeutig einen Altstand von vor dem Issue meint, den
  /// der Start einmalig fragt ([MuenzRaketeApp.startRouteFuer]).
  Future<void> charakterErstellen(Character neu) async {
    character = neu;
    alter ??= standardAlter;
    notifyListeners();
    await _speichern();
  }

  /// Setzt das Alter des Kindes (Issue „Sechs neue Welten …“, AP2, R6) und
  /// sichert sofort (Anforderung 13): Der Alterspicker der Charaktererstellung
  /// und die einmalige Abfrage bei alten Spielständen rufen nur diese Methode.
  /// Nur gültige Alter ([istGueltigesAlter], 6–10) werden übernommen – alles
  /// andere (auch ein unbeabsichtigtes `null`) ignoriert die Methode, damit
  /// ein einmal angegebenes Alter nie verloren geht. Ein unveränderter Wert
  /// wird nicht erneut gespeichert.
  Future<void> alterSetzen(int alter) async {
    if (!istGueltigesAlter(alter) || alter == this.alter) return;
    this.alter = alter;
    notifyListeners();
    await _speichern();
  }

  /// Serialisierung für die persistierte JSON-Datei.
  Map<String, Object?> toJson() => {
    'version': aktuelleSpielstandVersion,
    'character': character?.toJson(),
    'taschengeldCent': taschengeldCent,
    'sparschweinCent': sparschweinCent,
    'sparzielCent': sparzielCent,
    'sterne': sterne,
    'xp': xp,
    'levelAufstiegAusstehend': levelAufstiegAusstehend,
    'sparzielUngefeiert': sparzielUngefeiert,
    'outfitFrei': outfitFrei.toList(),
    'outfitAngelegt': outfitAngelegt.toList(),
    'fortschritt': {
      for (final eintrag in fortschritt.entries)
        eintrag.key.name: {
          for (final ort in eintrag.value.entries) ort.key: ort.value.toJson(),
        },
    },
    'alter': alter,
    'weltenUngefeiert': [for (final welt in weltenUngefeiert) welt.name],
    'soundAn': soundAn,
    'spracheAn': spracheAn,
  };

  /// Liest das Feld `weltenUngefeiert`: eine Liste von Welt-Schlüsseln
  /// ([WeltId.name]); wirft nie – fehlt das Feld oder ist es keine Liste,
  /// ist keine Feier ausstehend, unbekannte Schlüssel fallen weg.
  static Set<WeltId> _weltenUngefeiertAusJson(Map<String, Object?> json) {
    final liste = json['weltenUngefeiert'];
    if (liste is! List) return <WeltId>{};
    return {
      for (final eintrag in liste)
        if (weltIdAusSchluessel(eintrag) case final WeltId welt) welt,
    };
  }

  /// Liest das Feld `fortschritt` (Welt → Ort → Eintrag); wirft nie: Welten
  /// und Orte, die diese Version nicht kennt, und Einträge mit falschem Typ
  /// fallen weg – der Rest bleibt.
  static Map<WeltId, Map<String, OrtFortschritt>> _fortschrittAusJson(
    Map<String, Object?> json,
  ) {
    final welten = alsMap(json, 'fortschritt');
    if (welten == null) return <WeltId, Map<String, OrtFortschritt>>{};
    final ergebnis = <WeltId, Map<String, OrtFortschritt>>{};
    for (final eintrag in welten.entries) {
      final welt = weltIdAusSchluessel(eintrag.key);
      if (welt == null) continue;
      final orte = eintrag.value;
      if (orte is! Map) continue;
      final ortEintraege = <String, OrtFortschritt>{};
      for (final ort in orte.entries) {
        final ortId = ort.key;
        if (ortId is! String) continue;
        final fortschritt = OrtFortschritt.ausJson(ort.value);
        if (fortschritt.geschafft) ortEintraege[ortId] = fortschritt;
      }
      if (ortEintraege.isNotEmpty) ergebnis[welt] = ortEintraege;
    }
    return ergebnis;
  }

  /// Liest das Feld `alter`: eine ganze Zahl oder `null` (fehlt, `null`
  /// oder kein Text/keine Zahl). Ein Wert mit falschem Typ wird wie überall
  /// protokolliert (nur Name und Typ) und gilt als nicht angegeben.
  static int? _alterAusJson(Map<String, Object?> json) {
    final wert = json['alter'];
    if (wert == null || wert is int) return wert as int?;
    debugPrint(
      'Spielstand: Feld „alter“ ist ${wert.runtimeType} – '
      'gilt als nicht angegeben.',
    );
    return null;
  }

  /// Baut den Zustand aus einer gespeicherten JSON-Map. Wirft nie (Issue
  /// „Spielstand sicher speichern“, AP3): Fehlende Felder (ältere
  /// Spielstände) und Felder mit unerwartetem Typ (z. B. Münzen als Text
  /// statt Zahl) fallen auf die Standardwerte des Felds – Zahlen und Listen
  /// auf 0 bzw. leer, Taschengeld und Sparziel auf ihre Startwerte, der
  /// Charakter auf den Standard-Astronauten. Defekte Felder werden vorher
  /// protokolliert. Das Feld `version` wertet [laden] aus.
  factory GameState.ausJson(
    Map<String, Object?> json, {
    PersistenceService? persistenz,
  }) {
    // Fehlt der Charakter (ganz alter Stand) oder ist er ausdrücklich `null`
    // (die App schreibt so „noch keiner erstellt“), beginnt die Erstellung;
    // ein kaputtes Feld dagegen ergibt den Standard-Astronauten, damit das
    // Kind mit seinem Fortschritt im Spiel landet.
    final Character? character;
    if (!json.containsKey('character') || json['character'] == null) {
      character = null;
    } else {
      final characterJson = alsMap(json, 'character');
      character = characterJson == null
          ? const Character()
          : Character.ausJson(characterJson);
    }
    return GameState(
      persistenz: persistenz,
      character: character,
      taschengeldCent: alsInt(
        json,
        'taschengeldCent',
        standard: _startTaschengeldCent,
      ),
      sparschweinCent: alsInt(json, 'sparschweinCent'),
      sparzielCent: alsInt(json, 'sparzielCent', standard: _startSparzielCent),
      sterne: alsInt(json, 'sterne'),
      xp: alsInt(json, 'xp'),
      levelAufstiegAusstehend: alsBool(json, 'levelAufstiegAusstehend'),
      sparzielUngefeiert: alsBool(json, 'sparzielUngefeiert'),
      outfitFrei: alsStringListe(json, 'outfitFrei').toSet(),
      outfitAngelegt: alsStringListe(json, 'outfitAngelegt').toSet(),
      fortschritt: _fortschrittAusJson(json),
      alter: _alterAusJson(json),
      weltenUngefeiert: _weltenUngefeiertAusJson(json),
      // Ton- und Sprach-Schalter (Issue „Eltern-Bereich …“, AP2): Ein Stand
      // ohne die Felder (vor AP2) lädt mit „an“. Gelesen wird wie überall
      // über den Helfer – `json['soundAn'] as bool? ?? true` hätte bei einem
      // Feld mit falschem Typ das Laden abreißen lassen; so gilt wie bei
      // den anderen Feldern: falscher Typ → Standardwert „an“.
      soundAn: alsBool(json, 'soundAn', standard: true),
      spracheAn: alsBool(json, 'spracheAn', standard: true),
    );
  }

  /// Lädt den Spielstand aus [persistenz] (Anforderung 1): ohne gespeicherten
  /// Stand beginnt das Kind bei null, mit gespeichertem Stand geht es direkt
  /// in die Spielwelt weiter.
  ///
  /// Liefert immer einen Stand und lässt den Ladebildschirm in jedem Fall
  /// hinter sich (Issue „Spielstand sicher speichern“, AP3): Die Persistenz
  /// fällt bei einer unlesbaren Hauptdatei auf die Sicherung zurück
  /// (DateiPersistenz, AP1), [ausJson] verzeiht fehlerhafte Felder, und
  /// scheitert trotzdem etwas (z. B. ein Migrationsschritt oder die
  /// Persistenz selbst wirft), beginnt die App mit dem Standard-Spielstand –
  /// regulärer Erststart mit Charaktererstellung statt Endlos-Ladebildschirm.
  ///
  /// Das Feld `version` wird ausgewertet: Fehlt es, gilt die älteste
  /// bekannte Version; eine kleinere Version durchläuft die
  /// Migrationstabelle [migrationen] (Schritt 1 → 2: Übernahme in die
  /// Welt-Struktur, Issue „Sechs neue Welten …“, AP1), eine größere wird mit
  /// den Feldern geladen, die diese Version kennt.
  ///
  /// Übernahme alter Spielstände (AP1): Ein Stand ohne Welt-Struktur bekommt
  /// seinen Fortschritt in der ersten Welt (siehe [uebernimmAltenStand]) –
  /// im Speicher; das Laden selbst schreibt nicht (Start ohne
  /// Schreibvorgang, keine Sicherungsdatei nur wegen des Startens). Die
  /// neue Form steht ab dem nächsten Speichern in der Datei; bis dahin
  /// wiederholt der nächste Start die Übernahme mit demselben Ergebnis.
  ///
  /// Migration alter Spielstände (AP7 der UI-Überholung 2): Hatte der Stand
  /// mehrere Teile einer Kategorie angezogen, behält der geladene Stand nur
  /// das zuletzt angezogene (siehe [einTeilJeKategorie]); diese Reduktion
  /// wird hier dauerhaft gesichert.
  ///
  /// Anhebung alter Spielstände über dem Sparziel (Issue „Sparziel bleibt
  /// nach der Feier bei 5 €“, AP2, K6/K7): Vor AP1 ließ die Feier das Ziel
  /// für immer bei 5,00 €, der Stand stieg darüber („11,40 € / 5,00 €“),
  /// ohne dass je wieder gefeiert wurde. Liegt der geladene Stand **über
  /// dem Ziel** (`sparschweinCent >= sparzielCent`) und war das Ziel **schon
  /// gefeiert** (`sparzielUngefeiert == false`), hebt das Laden das Ziel mit
  /// derselben Schleife wie [sparzielGefeiert] an ([_sparzielAnheben]:
  /// 11,40 € bei 5,00 € → 15,00 €) und sichert es. Ein noch ungefeiertes
  /// Ziel (`sparzielUngefeiert == true`) bleibt unverändert, damit die
  /// ausstehende Feier erhalten bleibt – sie hebt das Ziel dann (AP1). Die
  /// Anhebung ist idempotent: Erneutes Laden ändert nichts und schreibt
  /// nicht. Beide Korrekturen (Outfit-Reduktion, Sparziel) teilen sich
  /// einen Speichervorgang.
  static Future<GameState> laden(PersistenceService persistenz) async {
    try {
      final daten = await persistenz.load();
      if (daten == null) return GameState(persistenz: persistenz);
      final stand = GameState.ausJson(
        migriereSpielstand(daten),
        persistenz: persistenz,
      );
      // Reduktion alter Spielstände (AP7) dauerhaft sichern – ohne erneute
      // Protokollierung eines defekten Felds (das hat ausJson schon getan).
      final angezogen = daten['outfitAngelegt'];
      final outfitReduziert =
          angezogen is List &&
          angezogen.whereType<String>().toSet().length !=
              stand.outfitAngelegt.length;
      // Sparziel (AP2, K6/K7): Nur ein schon gefeiertes Ziel über dem Stand
      // wird angehoben – [sparzielErreicht] ist `sparschweinCent >=
      // sparzielCent`. Weil das Ziel dann nicht über dem Stand liegt, läuft
      // die Schleife mindestens einmal: Das Ziel ändert sich sicher.
      final sparzielAnheben =
          stand.sparzielErreicht && !stand.sparzielUngefeiert;
      if (sparzielAnheben) stand._sparzielAnheben();
      if (outfitReduziert || sparzielAnheben) {
        await stand._speichern();
      }
      return stand;
    } catch (e, st) {
      // Laden darf die App nie auf dem Ladebildschirm festhalten: weiter mit
      // dem Standard-Spielstand, den Fehler aber melden.
      debugPrint('Spielstand konnte nicht geladen werden: $e');
      unawaited(meldeFehler(e, stapel: st));
      return GameState(persistenz: persistenz);
    }
  }

  Future<void> _speichern() async {
    final p = persistenz;
    if (p == null) return;
    try {
      // Der Stand wird erst gelesen, wenn der Schreibvorgang an der Reihe
      // ist (Warteschlange der Datei-Persistenz, AP2 „Speichern
      // serialisieren“): Reihen sich mehrere Änderungen direkt
      // hintereinander ein, ohne dass der Aufrufer wartet, steht am Ende
      // trotzdem der neueste Stand in der Datei.
      await p.speichern(() => toJson());
    } catch (e, st) {
      // Speichern darf das Spiel nie abstürzen lassen (z. B. voller Speicher).
      debugPrint('Spielstand konnte nicht gespeichert werden: $e');
      // Melden, damit der Fehler nicht unbemerkt bleibt (die Datei-Persistenz
      // reicht ihn hierher weiter, statt ihn selbst zu melden).
      unawaited(meldeFehler(e, stapel: st));
    }
  }
}

/// Stellt den [GameState] über den Widget-Baum bereit (Entwurf: Zustand per
/// `InheritedNotifier`, ohne Zusatzabhängigkeit).
class ZustandScope extends InheritedNotifier<GameState> {
  const ZustandScope({
    super.key,
    required GameState spielstand,
    required super.child,
  }) : super(notifier: spielstand);

  /// Der Zustand für diesen Teilbaum; wirft, wenn kein Scope über dem
  /// Aufrufer liegt (sollte nur in Tests passieren).
  static GameState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ZustandScope>();
    assert(scope != null, 'Kein ZustandScope über dem Widget gefunden');
    return scope!.notifier!;
  }

  /// Wie [of], aber liefert `null` statt zu werfen.
  static GameState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ZustandScope>()?.notifier;
}
