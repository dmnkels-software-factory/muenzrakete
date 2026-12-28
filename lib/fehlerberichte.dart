import 'package:sentry_flutter/sentry_flutter.dart';

/// Fehlerberichte an den Fehlerdienst des Projekts (Sentry) – alles zu
/// diesem Thema liegt in dieser einen Datei; der Rest der App ruft nur
/// [starteApp] und [meldeFehler] auf.
///
/// Ob die App meldet, entscheidet allein der Bauschlüssel (gelesen in
/// `main.dart`): Nur ein Schlüssel, der mit
/// `https://` beginnt, ist „aktiv“. Ohne aktiven Schlüssel (Tests, lokale
/// Bauten, Platzhalter aus dem Bau-Befehl) startet die App genau wie bisher
/// und Sentry wird nicht initialisiert.
///
/// Datenschutz (Zielgruppe sind Kinder): Den Weg zum Fehlerdienst finden nur
/// Absturz- und Fehlerberichte mit technischen Daten – keine
/// Sitzungsverfolgung (keine Sitzungsmeldung beim App-Start), keine Nutzer-,
/// Geräte- oder Installations-Kennung, keine personenbezogenen Daten, keine
/// Screenshots, keine View-Hierarchie, kein Performance-Tracing, kein
/// Session Replay, kein Nutzerfeedback. Breadcrumbs lassen nur Navigation
/// und Fehler durch, keine Texte aus der Oberfläche. Das Alter des Kindes
/// steht in keinem Fehlerbericht: Die App setzt es nie als Tag oder Kontext,
/// und der Filter [filterFehlerbericht] (als `beforeSend`) entfernt solche
/// Felder zusätzlich vor dem Senden (Issue „Sechs neue Welten …“, R9).
///
/// Die native Android-Seite des Pakets wird nirgends selbst aktiviert: Das
/// App-Manifest enthält kein Meta-Data des Fehlerdienstes und die
/// Gradle-Dateien kein Sentry-Plugin; das Paket initialisiert das native SDK
/// nur über die hier gesetzten Dart-Optionen (Issue „Spielstand sicher
/// speichern, …“, AP4).

/// Wahr nur bei einem Schlüssel, der mit `https://` beginnt; leerer Schlüssel
/// und der Platzhalter aus dem Bau-Befehl sind „aus“.
bool fehlerberichteAktiv(String dsn) => dsn.startsWith('https://');

/// Setzt die Datenschutz-Optionen auf [options]: Umgebung aus dem Bau, keine
/// personenbezogenen Daten, keine Sitzungsverfolgung, keine Screenshots,
/// keine View-Hierarchie, kein Tracing und der Breadcrumb-Filter
/// [filterBreadcrumb].
///
/// Sitzungsverfolgung aus (`enableAutoSessionTracking = false`): Der
/// Paket-Standard ist an und schickt bei jedem App-Start eine
/// Sitzungsmeldung an den Fehlerdienst – für eine Kinder-App soll nur ein
/// Absturz- oder Fehlerbericht den Weg dorthin finden. Das Paket reicht die
/// Option an sein natives Android-SDK weiter (SDK-Verhalten), eine eigene
/// native Aktivierung gibt es nicht (siehe Dateikopf).
///
/// Keine Nutzer-ID: Die App setzt nirgends einen Nutzer (die Nutzer-
/// Schnittstelle des Pakets bleibt ungenutzt, es gibt keine Nutzer-Kennung),
/// und `sendDefaultPii` ist aus – nur mit ihm würde das Paket eine Geräte-
/// bzw. Installations-Kennung mitsenden. Die Absturz- und Fehlerberichte
/// selbst bleiben voll erhalten.
///
/// Session Replay und Nutzerfeedback bleiben auf dem Paket-Standard (aus);
/// sie werden hier bewusst nicht konfiguriert. Die Widget-Interaktions-
/// Breadcrumbs des Pakets schaltet die Funktion zusätzlich ab: Das Paket
/// trägt dort Widget-Beschriftungen („label“) ein – solche Texte aus der
/// Oberfläche sollen gar nicht erst aufgezeichnet werden, nicht nur vom
/// Filter verworfen werden.
void konfiguriereSentryOptions(
  SentryFlutterOptions options, {
  required String umgebung,
}) {
  options.environment = umgebung;
  options.sendDefaultPii = false;
  options.enableAutoSessionTracking = false;
  options.attachScreenshot = false;
  options.attachViewHierarchy = false;
  options.tracesSampleRate = 0;
  options.enableUserInteractionBreadcrumbs = false;
  options.beforeBreadcrumb = (crumb, _) => filterBreadcrumb(crumb);
  // Das Alter des Kindes verlässt das Gerät nie (R9, AP2): vor dem Senden
  // fallen Tags, Kontexte und Extras mit Alter-Schlüssel weg.
  options.beforeSend = (event, hint) => filterFehlerbericht(event);
}

/// Breadcrumb-Filter: Lässt nur Breadcrumbs der Kategorie `navigation` sowie
/// der Stufen `error`/`fatal` durch. Alles andere (Klicks, Konsole, Netzwerk,
/// Lebenszyklus – und damit jede Aufzeichnung mit Texten aus der
/// Oberfläche) verwirft der Filter, indem er `null` liefert.
Breadcrumb? filterBreadcrumb(Breadcrumb? crumb) {
  if (crumb == null) return null;
  if (crumb.category == 'navigation') return crumb;
  final stufe = crumb.level?.name;
  if (stufe == 'error' || stufe == 'fatal') return crumb;
  return null;
}

/// Schlüssel (normalisiert, siehe [istAlterSchluessel]), unter denen das
/// Alter oder die Altersgruppe des Kindes in einem Fehlerbericht stehen
/// könnte (Issue „Sechs neue Welten …“, R9; Entwurf Abschnitt 3).
const Set<String> _alterSchluessel = {
  'alter',
  'altersgruppe',
  'altergruppe',
  'age',
  'agegroup',
};

/// Erkennt einen Alter-Schlüssel unabhängig von Groß-/Kleinschreibung und
/// Trennzeichen: `Alter`, `ALT`, `age_group`, `Age-Group`, `altersGruppe`
/// treffen alle zu.
bool istAlterSchluessel(String schluessel) => _alterSchluessel.contains(
  schluessel.toLowerCase().replaceAll(RegExp(r'[\s_-]'), ''),
);

/// Fehlerbericht-Filter für das Alter (R9, AP2): Entfernt vor dem Senden
/// alle Tags, Kontexte, Extras und Nutzerdaten-Felder, deren Schlüssel das
/// Alter oder die Altersgruppe nennt ([istAlterSchluessel]). Die App setzt
/// solche Felder nie – der Filter ist die zweite Schicht, damit das Alter
/// auch über einen künftigen Aufruf (z. B. `Sentry.captureContext`) nie das
/// Gerät verlässt. Alles andere am Ereignis bleibt unverändert; `null`
/// bleibt `null` (kein Ereignis).
SentryEvent? filterFehlerbericht(SentryEvent? event) {
  if (event == null) return null;
  _entferneAlterSchluessel(event.tags);
  _entferneAlterSchluessel(event.contexts);
  // „Extras“ sind im Paket veraltet (zugunsten strukturierter Kontexte),
  // können aber noch gesetzt werden – auch dort darf das Alter nicht stehen.
  // ignore: deprecated_member_use
  _entferneAlterSchluessel(event.extra);
  _entferneAlterSchluessel(event.user?.data);
  return event;
}

void _entferneAlterSchluessel(Map<dynamic, dynamic>? felder) {
  if (felder == null || felder.isEmpty) return;
  for (final schluessel in felder.keys.toList()) {
    if (schluessel is String && istAlterSchluessel(schluessel)) {
      felder.remove(schluessel);
    }
  }
}

/// Meldet einen bewusst abgefangenen Fehler an den Fehlerdienst, damit er
/// nicht unbemerkt bleibt. Ohne aktiven Bauschlüssel (Sentry nicht
/// initialisiert) passiert nichts. Reicht nur Fehler und Stacktrace weiter,
/// keine Kontextdaten.
///
/// Aufruf an den Fangstellen: Fehler mit Stacktrace fangen (die Klausel mit
/// zwei Parametern `e` und `st`) und dann
/// `unawaited(meldeFehler(e, stapel: st))` – ohne `await`, damit das Warten
/// auf den Versand das Spiel nie verlangsamt.
///
/// Fangstellen unter `lib/` (AP2), jede läuft bewusst weiter und meldet:
/// - `core/services/asset_sound.dart` (2): `_cacheVorladen` – ohne Vorladen
///   weiterlaufen; `play` – stumm weiterspielen
/// - `core/services/persistence.dart` (4): `_leseSpielstand` – `null` liefern
///   (beim Laden wird dann die Sicherung versucht, beim Speichern bleibt die
///   Sicherung unangetastet); `load` – `null` liefern; `clear` – weiterlaufen;
///   `_schreibenAtomar` – protokolliert nur und reicht weiter (siehe unten)
/// - `core/services/tts_speech.dart` (5): `_initialisieren` – keine Stimme;
///   `speak` (Player für vorgerenderte Sätze) – Systemstimme übernimmt;
///   `speak` (äußerer Fang) – stumm weiter; `stop`; `_kosmoStoppen`
/// - `core/state/game_state.dart` (2): `_speichern` – Spiel läuft weiter;
///   `laden` – Standard-Spielstand liefern (der Ladebildschirm wird immer
///   verlassen; Issue „Spielstand sicher speichern“, AP3)
///
/// Einzige Ausnahme: `DateiPersistenz._schreibenAtomar` (der Schreibvorgang
/// hinter `save`/`speichern`) fängt nur zum Protokollieren und reicht den
/// Fehler mit `rethrow` weiter – er wird nicht verschluckt, sondern über die
/// Warteschlange dem Aufrufer (`GameState._speichern`) gereicht, der ihn
/// meldet.
/// Der Unit-Test `test/fehlerberichte_test.dart` prüft diese Liste gegen den
/// Quellcode: jede neue Fangstelle muss melden oder weiterreichen.
Future<void> meldeFehler(Object fehler, {StackTrace? stapel}) async {
  if (!Sentry.isEnabled) return;
  await Sentry.captureException(fehler, stackTrace: stapel);
}

/// Startet die App – ohne aktiven Schlüssel direkt über [appStarten], mit
/// aktivem Schlüssel über den `appRunner` von [SentryFlutter.init]:
/// [appStarten] (und damit `runApp`) läuft erst, wenn der Fehlerdienst
/// bereit ist, also vor dem ersten Frame.
Future<void> starteApp({
  required String dsn,
  required String umgebung,
  required void Function() appStarten,
}) async {
  if (!fehlerberichteAktiv(dsn)) {
    appStarten();
    return;
  }
  await SentryFlutter.init((options) {
    options.dsn = dsn;
    konfiguriereSentryOptions(options, umgebung: umgebung);
  }, appRunner: () => appStarten());
}
