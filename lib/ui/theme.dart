import 'package:material_ui/material_ui.dart';

import '../core/welten/welt_id.dart';

/// Zentrales Design-System von MünzRakete (UI-Überholung, Entwurf Abschnitt 3–5).
///
/// Alle Design-Werte der App stehen hier: Farben, Abstände, Eckenradien,
/// Schatten-Ebenen, Typografie und die Touch-Minima. Screens und Widgets
/// importieren ausschließlich diese Konstanten – auch die UI-Tests
/// (Hit-Test-, Rect- und 48-dp-Prüfung) nutzen dieselbe Quelle, damit
/// Gestaltung und Prüfung nicht auseinanderlaufen können.
///
/// Schriftart: Poppins (400/500/700, OFL-Lizenz) ist unter `assets/fonts/`
/// gebündelt. Die Typografie-Skala ist vollständig über [AppText] definiert.
///
/// Gestalt (UI-Überholung 2, Entwurf in `docs/design/entwuerfe/`): dunkler
/// Weltraum-Hintergrund mit Verlauf, halbtransparente „Glas“-Flächen,
/// farbige Bereichskarten und weiße Haupt-Buttons.
class AppColors {
  AppColors._();

  /// Tiefer Weltraum-Ton; der Screen-Hintergrund ([WeltraumHintergrund])
  /// legt Verläufe und Sterne darüber.
  static const Color hintergrund = Color(0xFF1A1250);

  /// Glas-Fläche (weiß, ~14 % deckend) auf dem dunklen Hintergrund.
  static const Color karte = Color(0x24FFFFFF);

  /// Primärfarbe (Violett) – weißer Text darauf hat ≥ 4,5:1 Kontrast.
  static const Color primaer = Color(0xFF6A4CFF);

  /// Gedrückte/dunklere Variante der Primärfarbe (Bodenstreifen,_pressed).
  static const Color primaerDunkel = Color(0xFF4B2FD0);

  /// Helle Primärvariante; Text darauf in [primaerTextDunkel].
  static const Color primaerHell = Color(0xFF7CF2C8);

  /// Dunkle Schrift auf [primaerHell] und [gold].
  static const Color primaerTextDunkel = Color(0xFF0E3B26);

  /// Bereichsfarbe Minispiele (blau).
  static const Color blau = Color(0xFF3A6BFF);

  /// Bereichsfarbe Charakter (violett).
  static const Color violett = Color(0xFF7B4DFF);

  /// Bereichsfarbe Bank/Sparschwein (rosa).
  static const Color rosa = Color(0xFFFF4F93);

  /// Bereichsfarbe Belohnungen (gold); Text darauf in [textAufGold].
  static const Color gold = Color(0xFFFFB21E);

  /// Dunkle Schrift auf [gold].
  static const Color textAufGold = Color(0xFF4A3200);

  /// Weiße Haupt-Aktion (Button-Fläche) und ihre Schriftfarbe (Korallrot).
  static const Color aktion = Color(0xFFFFFFFF);
  static const Color aktionText = Color(0xFFD9432F);

  /// Dunkler Bodenstreifen unter Haupt-Buttons.
  static const Color aktionBoden = Color(0x40781E14);

  /// Hauchdünner heller Rand der Glas-Flächen.
  static const Color glassRand = Color(0x2EFFFFFF);

  /// Gedämpfter Text (Hinweise, Beschriftungen).
  static const Color textGedaempft = Color(0xBFFFFFFF);

  /// Farbverlauf des Weltraum-Hintergrunds (oben links → unten rechts).
  static const Color weltraumOben = Color(0xFF2B1A7A);
  static const Color weltraumUnten = Color(0xFF1A1250);
  static const Color weltraumLicht = Color(0xFF6A4CFF);
  static const Color weltraumGlut = Color(0xFFFF5FA2);

  /// Sparziel-Orange der Hero-Karte.
  static const List<Color> heldenVerlauf = [
    Color(0xFFFFB547),
    Color(0xFFFF7A45),
    Color(0xFFF2557A),
  ];

  /// Digitale Anzeige (Kasse, Kontostand): dunkle Fläche, mintgrüne Ziffern.
  static const Color anzeigeFlaeche = Color(0xFF0F2A2A);
  static const Color anzeigeText = Color(0xFF8FFFD0);

  /// Fehlerfarbe.
  static const Color fehler = Color(0xFFFF7A7A);

  /// Textfarbe.
  static const Color text = Color(0xFFFFFFFF);

  /// Bahn (leerer Hintergrund) von Fortschrittsbalken – warmes Sand,
  /// deutlicher abgesetzt als [hintergrund] (seit AP4 Bank-Sparziel, seit
  /// AP6 auch XP-Balken im HUD; vorher Literal im HUD).
  static const Color bahn = Color(0x38FFFFFF);

  /// Abdunklung modaler Overlays (Feiern) über dem Screen.
  static const Color scrim = Color(0xCC140C3A);

  /// Reihenfolge der Bereichsfarben für Orts- und Spiel-Kacheln (grün ist
  /// die App-Marke [primaer] und bleibt der Hauptaktion vorbehalten).
  static const List<Color> bereiche = [blau, violett, rosa, gold];

  /// Bereichsfarbe zum Index (zyklisch).
  static Color bereich(int index) => bereiche[index % bereiche.length];

  /// Leere Segmente des Planeten-Fortschrittsrings (Issue „Sechs neue
  /// Welten …“, AP4; Entwurf Abschnitt 5).
  static const Color ringLeer = Color(0xFF2A3A5C);

  /// Planetenfarben für die sieben Welten in fester Reihenfolge (Entwurf
  /// Abschnitt 5). Welt 1 behält die Weltraum-Akzentfarbe.
  static const Color planetWelt1 = primaerHell;
  static const Color planetWunschmond = Color(0xFFC77DFF);
  static const Color planetBrauchwas = Color(0xFFFF9F45);
  static const Color planetSchnaepchenStern = Color(0xFFFFD166);
  static const Color planetFleissStern = Color(0xFFFF6B6B);
  static const Color planetZinsinsel = Color(0xFF4ADE80);
  static const Color planetHerzstern = Color(0xFFFF7EB6);

  /// Planetenfarbe zur [welt].
  static Color planetFarbe(WeltId welt) => switch (welt) {
    WeltId.welt1 => planetWelt1,
    WeltId.wunschmond => planetWunschmond,
    WeltId.brauchwas => planetBrauchwas,
    WeltId.schnaepchenStern => planetSchnaepchenStern,
    WeltId.fleissStern => planetFleissStern,
    WeltId.zinsinsel => planetZinsinsel,
    WeltId.herzstern => planetHerzstern,
  };
}

/// Abstände (4er-Raster, Entwurf Abschnitt 5).
class AppSpacing {
  AppSpacing._();

  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;
}

/// Eckenradien (Entwurf Abschnitt 5).
class AppRadius {
  AppRadius._();

  /// Chips.
  static const double chip = 12;

  /// Buttons.
  static const double button = 16;

  /// Auswahl-Chips als Pille (UI-Überholung 2, Teil 2 – AP6, Entwurf
  /// `01_charakter_*`): halbe Höhe eines Chips ([AppTouch.min]), damit die
  /// Seiten rund geschlossen sind.
  static const double pille = 24;

  /// Karten.
  static const double karte = 24;

  /// Große Panels.
  static const double panel = 32;

  /// Schmaler Fortschrittsbalken (XP-Balken im HUD): halbe Balkenhöhe,
  /// wirkt als Pille. Keine fünfte Flächen-Ecke, sondern die Rundung des
  /// 12 dp hohen Balkens (seit AP6 Token, vorher Literal im HUD).
  static const double balken = 6;
}

/// Schatten-Ebenen: genau drei (Entwurf Abschnitt 5). Haupt-Buttons tragen
/// statt eines schweren Schattens einen dunkleren Bodenstreifen
/// („Candy-Button“, siehe [PrimaryCtaButton]).
class AppShadows {
  AppShadows._();

  /// E1 – Karte.
  static const List<BoxShadow> karte = [
    BoxShadow(color: Color(0x40080428), offset: Offset(0, 8), blurRadius: 20),
  ];

  /// E2 – Dialog/Overlay.
  static const List<BoxShadow> dialog = [
    BoxShadow(color: Color(0x66080428), offset: Offset(0, 16), blurRadius: 40),
  ];
}

/// Typografie-Skala (Entwurf Abschnitt 5): Display 40, Titel 28, Karte 20,
/// Fließtext 18, Hinweis 14 – Zeilenhöhe 1,3; für Kinder bestimmter Text
/// bleibt ≥ 16 pt.
class AppText {
  AppText._();

  /// Gebündelte Schrift Poppins (`assets/fonts/`).
  static const String fontFamily = 'Poppins';

  static const double hoehe = 1.3;

  static const TextStyle display = TextStyle(
    fontSize: 40,
    height: hoehe,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  static const TextStyle titel = TextStyle(
    fontSize: 28,
    height: hoehe,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  static const TextStyle karte = TextStyle(
    fontSize: 20,
    height: hoehe,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Zahl ab der dritten Altersstufe (Issue „Sechs neue Welten mit 18
  /// Minispielen“, Entwurf Abschnitt 5 – Typografie: „Zahlen (ab Stufe 3)
  /// 40–56 sp“): Preis- und Tages-Ziffern neben den Münz-Reihen, damit
  /// ältere Kinder den Betrag auf einen Blick lesen (Sichtprüfung zu PR #37:
  /// 20 sp waren zu klein). 40 sp fett wie [display], eigener Token, damit
  /// die Ziffern nicht an eine Überschrift gekoppelt sind.
  static const TextStyle zahl = TextStyle(
    fontSize: 40,
    height: hoehe,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  static const TextStyle fliess = TextStyle(
    fontSize: 18,
    height: hoehe,
    fontWeight: FontWeight.w400,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  static const TextStyle fliessFett = TextStyle(
    fontSize: 18,
    height: hoehe,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  static const TextStyle hinweis = TextStyle(
    fontSize: 14,
    height: hoehe,
    fontWeight: FontWeight.w400,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Name einer Ortskachel der Spielwelt (UI-Überholung 2, Teil 2 – AP2,
  /// Entwurf `02_welt_*`): steht in einer Zeile über die volle Kachelbreite.
  /// Reicht die Breite nicht, verkleinert `AutoScaleText` die Schrift bis
  /// [kachelNameMin], statt das Wort umzubrechen.
  static const TextStyle kachelName = TextStyle(
    fontSize: 22,
    height: hoehe,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Mindestgröße des Kachelnamens (Spezifikation: die Entwürfe nutzen 22–26
  /// dp; 18 dp bleibt auf den Ziel-Tablets auch für leseschwächere Kinder
  /// gut lesbar, ohne dass der Name bei 800 dp Breite mehrzeilig wird).
  static const double kachelNameMin = 18;

  /// Mindestgröße der Unterzeile ([hinweis], 14 dp) bei Platzmangel; die
  /// Texte bleiben kurz genug für alle Prüfgrößen.
  static const double kachelUnterzeileMin = 12;

  /// Titel in der kompakten Kopfzeile im Phone-Querformat (UI-Überholung 2,
  /// Teil 3 – AP1, Entwurf Abschnitt 4): 22 sp fett, einzeilig.
  static const TextStyle kopfTitelKompakt = TextStyle(
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Aufgabentext in der Kopfzeile eines Minispiels (UI-Überholung 2, Teil 3
  /// – AP1, Entwurf Abschnitt 4 und 5): 15 sp, höchstens zwei Zeilen, ohne
  /// Auslassung („…“).
  static const TextStyle aufgabe = TextStyle(
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Hinweistext der kompakten Hinweis-Leiste im Phone-Querformat (UI-Überholung
  /// 2, Teil 3 – AP1/AP3, Entwurf Abschnitt 5): 16 sp weiß; mit Zeilenhöhe 1,15
  /// passen bis zu drei Zeilen (55,2 dp + 8 dp Padding = 63,2 dp) vollständig
  /// und ohne „…“ in die 64-dp-Fußzeile.
  static const TextStyle hinweisLeiste = TextStyle(
    fontSize: 16,
    height: 1.15,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Titel des kompakten Ergebnis-Dialogs im Phone-Querformat (UI-Überholung 2,
  /// Teil 3 – AP2, Entwurf Abschnitt 4): 24 sp fett, einzeilig.
  static const TextStyle dialogTitelKompakt = TextStyle(
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );

  /// Zahl der Erwachsenen-Sperre (Issue „Eltern-Bereich mit
  /// Erwachsenen-Sperre …“, AP1, Entwurf Abschnitt 5): Aufgabe „17 × 14“ und
  /// getippte Eingabe sehr groß – 72 sp fett; auf dem Tablet rund 72–96
  /// logische Pixel, auf dem flachen Phone-Querformat skaliert der Screen
  /// die Zahl mit `FittedBox` (nur Verkleinerung) auf die Höhe.
  static const TextStyle sperreZahl = TextStyle(
    fontSize: 72,
    height: 1.15,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    fontFamily: fontFamily,
  );
}

/// Layout-Maße der Ortskacheln (UI-Überholung 2, Teil 2 – AP2, Entwurf
/// `02_welt_*`) – weder Abstand noch Touch-Minimum, deshalb eigene Klasse.
class AppKachel {
  AppKachel._();

  /// Mindesthöhe einer Kachel in dp. Wird der Platz knapp (viele Orte in der
  /// Registry), behalten die Kacheln dieses Maß und das Raster scrollt –
  /// statt Name, Unterzeile und Grafik zusammenzudrücken oder die Abstände
  /// zwischen den Blöcken zu schrumpfen.
  static const double minHoehe = 140;

  /// Mindesthöhe einer Kachel im kompakten Phone-Querformat (dp): Innenabstand
  /// 2 × 12 dp, Name (22 dp × Zeilenhöhe), 2 dp, Unterzeile (14 dp ×
  /// Zeilenhöhe) und das Fortschritts-Abzeichen (36 dp: Häkchen, 2 dp,
  /// Sterne) – darunter überlappt das Abzeichen die Unterzeile bzw. die
  /// Kachel läuft über. Die Spielwelt hält die Planeten-Reihe so klein, dass
  /// die Kacheln dieses Maß behalten (Issue „Planeten ohne sichtbare Namen,
  /// Auswahl kaum erkennbar“, AP1).
  static double get minHoeheKompakt =>
      2 * AppSpacing.s12 +
      AppText.kachelName.fontSize! * AppText.hoehe +
      2 +
      AppText.hinweis.fontSize! * AppText.hoehe +
      36;

  /// Grafik der Kachel unten rechts: Anteil an der Innenbreite der Kachel,
  /// den sie höchstens einnimmt.
  static const double grafikBreite = 0.65;

  /// Anteil der Fläche unter der Unterzeile, den die Grafik höchstens
  /// einnimmt (die Szene füllt davon so viel, wie ihr Seitenverhältnis
  /// erlaubt).
  static const double grafikHoehe = 0.85;
}

/// Layout-Maße der Garderobe (UI-Überholung 2, Teil 2 – AP7, Entwurf
/// `10_ankleide_*`) – weder Abstand noch Touch-Minimum, deshalb eigene Klasse.
class AppGarderobe {
  AppGarderobe._();

  /// Spalten der Kopf-Reihe („Ohne“, „Zauberhut“, „Kappe“, „Sternbrille“):
  /// alle vier in einer Zeile, so breit die Karte ist; sonst in zwei
  /// Spalten (Querformat auf 1280 dp).
  static const int spaltenVoll = 4;
  static const int spaltenSchmal = 2;

  /// Mindestbreite einer Kachel, damit vier in einer Reihe stehen: Darunter
  /// würden Name („Sternbrille“) und Status („zum Anziehen antippen“) in
  /// der Kachel dreizeilig.
  static const double kachelMinBreite = 150;

  /// Rand (dp) der aktiv ausgewählten Kachel; nicht aktive Kacheln haben
  /// die halbe Stärke. Geht in die Innenbreite einer Kachel ein, wenn der
  /// Kopf-Ausschnitt im Hochformat mit der Kachelbreite wächst.
  static const double kachelRand = 2;

  /// Kopf-Vorschau einer Kachel: sichtbarer Ausschnitt ([kopfVorschau]) und
  /// Größe, in der die Figuren-Ebenen dafür gelegt werden ([kopfMassstab]).
  /// Die Figur steht oben im Bild – mit dem Ausschnitt füllen Hut, Kappe,
  /// Brille und Kopf die Fläche, der Körper bleibt draußen (Entwurf).
  /// [kopfVorschau] ist das feste Maß der Querformat-Kacheln und die
  /// Untergrenze im Hochformat; dort wächst der Ausschnitt mit der Kachel-
  /// Breite bis [kopfVorschauMax] (Review AP10: die Liste der Kopf-Reihe
  /// wird mit ihren Kacheln deutlich größer). Der Figuren-Maßstab dazu
  /// steht in [kopfMassstabFuer].
  static const double kopfVorschau = 64;
  static const double kopfMassstab = 112;

  /// Größter Kopf-Ausschnitt einer Kachel im Hochformat: Die Kacheln der
  /// Kopf-Reihe sind in den Prüfgrößen 175–275 dp breit; der Ausschnitt
  /// füllt ihre Innenbreite (wie im Entwurf `10_ankleide_hoch`, rund 130 dp
  /// bei 168 dp Kachel), höchstens aber 240 dp – auf noch breiteren
  /// Geräten bleiben die Kacheln sonst unhandlich groß.
  static const double kopfVorschauMax = 240;

  /// Figuren-Maßstab für einen Kopf-Ausschnitt der Kantenlänge
  /// [vorschau]: gleiches Verhältnis wie beim festen Maß (112 zu 64), damit
  /// der Ausschnitt bei jeder Größe genau Kopf und Kopf-Teil zeigt.
  static double kopfMassstabFuer(double vorschau) =>
      vorschau * kopfMassstab / kopfVorschau;

  /// Höhe der Status-Zeile unter dem Namen: zwei Zeilen Fließtext. „Zum
  /// Anziehen antippen“ bricht in der schmalsten Kachel (800 dp, vier
  /// Spalten) an der Wortgrenze um; alle Kacheln einer Reihe bleiben gleich
  /// hoch, egal ob ihr Status eine oder zwei Zeilen braucht.
  static const double statusHoehe = 2 * 18 * AppText.hoehe;

  /// Große Vorschau („So siehst du aus!“): Die Figur wächst mit ihrer Karte
  /// zwischen diesem Minimum (bisheriges Maß) und Maximum. Im Hochformat
  /// bekommt die Karte den Anteil [vorschauFlex] der Fläche über der
  /// Kosmo-Leiste, im Querformat die halbe Breite bei voller Höhe.
  static const double vorschauMin = 300;
  static const double vorschauMax = 760;

  /// Teilung der Fläche über der Kosmo-Leiste im Hochformat (Entwurf
  /// `10_ankleide_hoch`, Abschnitt 4: „Flex 2:3“): Die Vorschau-Karte
  /// („So siehst du aus!“) bekommt zwei Fünftel, die Auswahl-Karte mit der
  /// Kopf-Reihe drei Fünftel der Höhe – beide füllen sie vollständig, mit
  /// 12 dp dazwischen. Zuvor nahm die Vorschau alles bis auf die Höhe des
  /// Inhalts der Reihe (rund 3,7 : 1, kleine Kacheln).
  static const int vorschauFlex = 2;
  static const int listeFlex = 3;
}

/// Maße der Fortschritts-Rakete (Issue „Sechs neue Welten …“, AP6, R5;
/// Entwurf Abschnitt 4: „die Rakete, ca. 220 dp hoch“) – weder Abstand noch
/// Touch-Minimum, deshalb eigene Klasse.
class AppRakete {
  AppRakete._();

  /// Höchsthöhe der Rakete in der Übersicht (dp); ist die Karte am Platz
  /// niedriger, schrumpft sie mit dem Innenabstand.
  static const double hoehe = 220;

  /// Höhe der Rakete in der Abschluss-Feier (dp).
  static const double feierHoehe = 240;

  /// Breitenverhältnis der Ebenen (320 × 640 px) zur Höhe.
  static const double breitenVerhaeltnis = 0.5;

  /// Größe der Ebenen-Grafiken in Pixeln: die Obergrenze der Dekodierung.
  static const int bildBreite = 320;
  static const int bildHoehe = 640;
}

/// Maße der Planeten-Karte in der Planeten-Leiste der Spielwelt (Issue
/// „Planeten ohne sichtbare Namen, Auswahl kaum erkennbar“, AP1) – weder
/// Abstand noch Touch-Minimum, deshalb eigene Klasse.
class AppPlanet {
  AppPlanet._();

  /// Durchmesser des Fortschrittsrings eines nicht gewählten Planeten (dp).
  static const double ringGroesse = 64;

  /// Durchmesser des Fortschrittsrings des gewählten Planeten (dp): größer
  /// als die übrigen Ringe, damit die Wahl auf einen Blick erkennbar ist.
  static const double ringGroesseGewaehlt = 72;

  /// Breite des hellen Rahmens um den gewählten Planeten (dp).
  static const double rahmenBreiteGewaehlt = 4;
}

/// Touch-Minima (Owner-Entscheidung „Variante A“): 48×48 dp werden hart
/// geprüft, 56 dp sind Design-Ziel für Haupt-Buttons.
class AppTouch {
  AppTouch._();

  /// Hart geprüfte Mindestgröße jedes interaktiven Elements.
  static const double min = 48.0;

  /// Design-Ziel für Haupt-Buttons (nicht hart geprüft).
  static const double comfort = 56.0;

  /// Mindestgröße von Zieh-Objekten in Minispielen (Entwurf Abschnitt 4).
  static const double ziehObjekt = 64.0;

  /// Mindestgröße von Ziel-Boxen in Minispielen (Entwurf Abschnitt 4).
  static const double zielBox = 96.0;
}

/// Bewegung (Entwurf Abschnitt 5): 150–250 ms, easeOutCubic; Entry-Animationen
/// ≤ 300 ms und nur transform/opacity (dadurch deterministische Goldens).
class AppMotion {
  AppMotion._();

  static const Duration schnell = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration entry = Duration(milliseconds: 220);

  static const Curve kurve = Curves.easeOutCubic;
}

/// Zentrales Theme der App (Material 3) – gebaut ausschließlich aus den
/// App-Tokens. Alle Screens rendern unter diesem ThemeData; eigene
/// Design-Konstanten in Screens sind nicht erlaubt (Anforderung 2).
ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      brightness: Brightness.dark,
      seedColor: AppColors.primaer,
      primary: AppColors.primaer,
      secondary: AppColors.blau,
      error: AppColors.fehler,
      surface: AppColors.karte,
    ),
    scaffoldBackgroundColor: AppColors.hintergrund,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
      fontFamily: AppText.fontFamily,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.aktion,
        foregroundColor: AppColors.aktionText,
        minimumSize: Size(64, AppTouch.comfort),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s24,
          vertical: AppSpacing.s12,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
        ),
        textStyle: AppText.fliessFett.copyWith(color: AppColors.aktionText),
        elevation: 0,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppTouch.min),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Alt-Tokens des Prototyp-Stands (v0.1.0) – Entscheidung AP6 (QA-Abschluss).
//
// Die fünf Screen-Gruppen der UI-Überholung (Spielwelt, Minispiele,
// Charakter/Garderobe, Bank, Belohnungen) sind abgeschlossen und nutzen
// ausschließlich die App-Tokens oben. Diese Klassen hier bleiben für:
//
// 1. die Screens außerhalb der fünf Gruppen – Charaktererstellung/Start und
//    die Orte Geldstadt/Einkaufsladen mit dem alten OrtRahmen. Die
//    Spezifikation hat sie bewusst ausgeklammert („Nicht im Umfang“) und
//    einem Nachtrag zugewiesen (offener Punkt 3); dort werden sie nach
//    denselben Regeln umgestellt und dann verschwinden diese Nutzungen.
// 2. Farben, die zur Spielgrafik passen. Die Grafiken selbst sind Assets
//    (assets/images, Quellen in docs/design/quellen); in der App wird nichts
//    im Code gezeichnet, und Symbole kommen ausschließlich über
//    `SymbolBild` aus assets/images/symbole.
//
// Beide Klassen stehen damit weiterhin zentral in dieser Datei (Anforderung
// 2: keine Design-Konstanten in Screens). Sie zu löschen wäre eine
// Umstellung der Nachtrag-Screens vor ihrer Überholung und ist nicht Teil
// von AP6.
// ---------------------------------------------------------------------------

/// Farben des Prototyp-Stands (v0.1.0) – siehe Kommentarblock oben.
class MRColors {
  MRColors._();

  // Szene
  static const Color himmel = Color(0xFFBDE8FF);
  static const Color wiese = Color(0xFF7ED957);
  static const Color sonne = Color(0xFFFFD447);

  // Markenfarben
  static const Color primaer = Color(0xFFFF7A45);
  static const Color primaerGedrueckt = Color(0xFFE8622E);
  static const Color sekundaer = Color(0xFF4FC3F7);
  static const Color erfolg = Color(0xFF66BB6A);

  // Münzen und Scheine
  static const Color kupfer = Color(0xFFC97B4A);
  static const Color kupferDunkel = Color(0xFFA85F35);
  static const Color gold = Color(0xFFE3C05A);
  static const Color goldDunkel = Color(0xFFB8913C);

  // Text und Flächen
  static const Color tinte = Color(0xFF33475B);
  static const Color papier = Color(0xFFFFF9EF);
}

/// Formen des Prototyp-Stands (v0.1.0).
class MRFormen {
  MRFormen._();

  static const double karte = 24;
  static const double button = 20;
  static const double klein = 12;
  static const double kontur = 3;
  static const Size buttonGroesse = Size(96, 96);
}
