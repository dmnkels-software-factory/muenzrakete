/// Spalte der Tabelle 1 der Spezifikation (Issue „Sechs neue Welten mit 18
/// Minispielen“) zur Altersstufe der App.
///
/// Tabelle 1 nennt vier Stufen (1 = jüngste), die App kennt aber – wie die
/// bisherigen Minispiele (`welt1_schwierigkeit.dart`) – **drei** Altersstufen
/// (`Altersstufe`): 6–7, 8–9 und 10 Jahre. Die Spalten 1–3 der Tabelle passen
/// auf diese Stufen und halten die Betragsgrenzen der bestehenden Profile
/// (1–5 €, 1–10 €, 1–20 €); die vierte Spalte (1–50 €) hat in der App keine
/// Entsprechung, weil es kein viertes Alter gibt. Alle neuen Welten lesen ihre
/// Werte über diese Zuordnung – ändert die Spezifikation die Abbildung, steht
/// sie nur hier.
library;

import '../state/alter_stufe.dart';

/// Die Spalte der Tabelle 1, die für [stufe] gilt (1, 2 oder 3).
int tabellenStufe(Altersstufe stufe) => switch (stufe) {
  Altersstufe.jahr6bis7 => 1,
  Altersstufe.jahr8bis9 => 2,
  Altersstufe.jahr10 => 3,
};
