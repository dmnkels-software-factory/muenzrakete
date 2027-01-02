/// Schwierigkeit der Minispiele der Zinsinsel (Welt 6) nach Alter (Issue
/// „Sechs neue Welten mit 18 Minispielen“, AP13, AP14 und AP15; Werte aus
/// Tabelle 1 der Spezifikation, Spalte 1–3 über `tabelle_stufe.dart`).
///
/// Reine Daten ohne UI: Die Spiele lesen beim Start die Werte ihrer Stufe aus
/// dem [SchwierigkeitsProfil] des Kindes und kennen selbst keine Zahlen.
library;

import '../money/money.dart';
import '../state/alter_stufe.dart';
import '../state/game_state.dart';

/// Werte der Bäumchen-Bank für eine Altersstufe (Tabelle 1, Zeile
/// „Bäumchen-Bank“; AP13).
///
/// Das Kind legt [angelegtCent] in die Erde der Bäumchen-Bank, lässt
/// [spardauer] Spieltage vergehen (Tag-Schalter) und erntet dann [zinsenCent]
/// als Früchte: Das angelegte Geld ist um die Zinsen gewachsen. Mehr Stufe
/// heißt größerer Betrag, längere Spardauer und mehr Zinsen – die Regel (Geld
/// wächst mit der Zeit) bleibt dieselbe. Bis Stufe 2 bleiben alle Beträge
/// ganze Euro in zählbaren Stücken („gezählt, nicht gerechnet“).
class BankWerte {
  const BankWerte({
    required this.angelegtCent,
    required this.spardauer,
    required this.zinsenCent,
  });

  /// Der angelegte Betrag (Cent): 5 / 10 / 20 €.
  final int angelegtCent;

  /// Spardauer in Spieltagen: 3 / 4 / 5.
  final int spardauer;

  /// Zinsen nach der Spardauer (Cent): 1 / 2 / 4 €.
  final int zinsenCent;

  /// Das Geld nach der Spardauer: Angelegtes plus Zinsen (Cent).
  int get gewachsenCent => angelegtCent + zinsenCent;

  @override
  bool operator ==(Object other) =>
      other is BankWerte &&
      other.angelegtCent == angelegtCent &&
      other.spardauer == spardauer &&
      other.zinsenCent == zinsenCent;

  @override
  int get hashCode => Object.hash(angelegtCent, spardauer, zinsenCent);

  @override
  String toString() =>
      'BankWerte($angelegtCent Cent angelegt, $spardauer Tage, '
      '+$zinsenCent Cent Zinsen)';
}

/// Bäumchen-Bank-Regeln: die Werte je Altersstufe, das Wachstum des
/// Bäumchens und die Sterne.
abstract final class BankRegeln {
  BankRegeln._();

  /// Tabelle 1, Zeile „Bäumchen-Bank“: Stufe 1 „5 € anlegen, 3 Tage,
  /// +1 € Zinsen“, Stufe 2 „10 €, 4 Tage, +2 €“, Stufe 3 „20 €, 5 Tage,
  /// +4 €“.
  static const Map<Altersstufe, BankWerte> werte = {
    Altersstufe.jahr6bis7: BankWerte(
      angelegtCent: 500,
      spardauer: 3,
      zinsenCent: 100,
    ),
    Altersstufe.jahr8bis9: BankWerte(
      angelegtCent: 1000,
      spardauer: 4,
      zinsenCent: 200,
    ),
    Altersstufe.jahr10: BankWerte(
      angelegtCent: 2000,
      spardauer: 5,
      zinsenCent: 400,
    ),
  };

  /// Die Bank-Werte der Stufe von [stufe].
  static BankWerte fuer(Altersstufe stufe) => werte[stufe]!;

  /// Die Stücke, in denen das Kind [cent] in die Erde legt (Tabelle 1,
  /// „gezählt, nicht gerechnet“): In den Stufen 1–2 ([einEuroStuecke]) jeder
  /// ganze Euro als eigenes 1-€-Stück – fünf bzw. zehn Tipps –, ab Stufe 3
  /// die Standard-Stückelung (größtes Stück zuerst), wie sie das Kind auch
  /// auf den Preis-Schildern sieht ([MuenzReihe]).
  static List<int> anlegeStuecke(int cent, {required bool einEuroStuecke}) =>
      einEuroStuecke ? Geld.stueckelnZaehlbar(cent) : Geld.stueckeln(cent);

  /// Zahl der Wachstumsstufen des Bäumchens (0 Setzling … [letzteStufe] mit
  /// Früchten); die Bilder heißen `baeumchen_<stufe>.png`.
  static const int letzteStufe = 3;

  /// Die Wachstumsstufe des Bäumchens nach [tag] vergangen Tagen einer
  /// Spardauer von [spardauer]: 0 vor dem ersten Tag, mit den Tagen wächst
  /// es über die Stufen 1 und 2, und erst nach der ganzen Spardauer hängen
  /// die Früchte (Stufe 3) – die Zinsen kommen am Ende, nicht früher.
  static int wachstumsStufe(int tag, int spardauer) {
    if (tag >= spardauer) return letzteStufe;
    if (tag <= 0) return 0;
    final fortschritt = tag * 2 / spardauer;
    return fortschritt.ceil().clamp(1, letzteStufe - 1);
  }

  /// Sterne nach der Regel des Spielstands (`GameState.sterneFuerFehler`):
  /// Wer geduldig alle Tage warten lässt, erntet mit 3 Sternen; jedes zu
  /// frühe Ernten kostet Sterne wie ein Fehler in den anderen Spielen.
  static int sterneFuerFehler(int fehler) => GameState.sterneFuerFehler(fehler);

  /// Ein Geldbetrag in Worten für Kosmo: ganze Euro als „2 Euro“, halbe als
  /// „1 Euro 50 Cent“, unter einem Euro als „50 Cent“.
  static String geldWorte(int cent) {
    final euro = cent ~/ 100;
    final rest = cent % 100;
    if (rest == 0) return '$euro Euro';
    if (euro == 0) return '$rest Cent';
    return '$euro Euro $rest Cent';
  }
}

/// Werte von „Leihen kostet etwas“ für eine Altersstufe (Tabelle 1, Zeile
/// „Leihen kostet etwas“; AP14): Kosmo leiht [geliehenCent], das Kind gibt
/// [zurueckCent] zurück – die Differenz ist der Preis des Leihens.
class LeihWerte {
  const LeihWerte({required this.geliehenCent, required this.zurueckCent});

  /// Geliehener Betrag (Cent): 5 / 5 / 10 €.
  final int geliehenCent;

  /// Zurückzugebender Betrag (Cent): 6 / 6 / 12 €.
  final int zurueckCent;

  /// Was das Leihen kostet (Cent).
  int get kostenCent => zurueckCent - geliehenCent;

  @override
  bool operator ==(Object other) =>
      other is LeihWerte &&
      other.geliehenCent == geliehenCent &&
      other.zurueckCent == zurueckCent;

  @override
  int get hashCode => Object.hash(geliehenCent, zurueckCent);

  @override
  String toString() =>
      'LeihWerte($geliehenCent Cent geliehen, $zurueckCent Cent zurück)';
}

/// Leihen-Regeln: die Werte je Altersstufe.
abstract final class LeihRegeln {
  LeihRegeln._();

  /// Tabelle 1, Zeile „Leihen kostet etwas“: Stufe 1 „5 € leihen, 6 €
  /// zurück“, Stufe 2 „5 €, 6 €“, Stufe 3 „10 €, 12 €“.
  static const Map<Altersstufe, LeihWerte> werte = {
    Altersstufe.jahr6bis7: LeihWerte(geliehenCent: 500, zurueckCent: 600),
    Altersstufe.jahr8bis9: LeihWerte(geliehenCent: 500, zurueckCent: 600),
    Altersstufe.jahr10: LeihWerte(geliehenCent: 1000, zurueckCent: 1200),
  };

  /// Die Leih-Werte der Stufe von [stufe].
  static LeihWerte fuer(Altersstufe stufe) => werte[stufe]!;
}

/// Werte von „Erst sparen oder gleich leihen“ für eine Altersstufe (Tabelle
/// 1, Zeile „Erst sparen oder gleich leihen“; AP15): Sparen heißt
/// [wartezeitTage] Tage warten, Leihen heißt den Wunsch sofort, aber für
/// [mehrpreisCent] mehr.
class SparLeihWerte {
  const SparLeihWerte({
    required this.wartezeitTage,
    required this.mehrpreisCent,
  });

  /// Tage, die das Kind beim Sparen wartet: 3 / 4 / 5.
  final int wartezeitTage;

  /// Mehrpreis des Leihens (Cent): 1 / 1 / 2 €.
  final int mehrpreisCent;

  @override
  bool operator ==(Object other) =>
      other is SparLeihWerte &&
      other.wartezeitTage == wartezeitTage &&
      other.mehrpreisCent == mehrpreisCent;

  @override
  int get hashCode => Object.hash(wartezeitTage, mehrpreisCent);

  @override
  String toString() =>
      'SparLeihWerte($wartezeitTage Tage warten oder '
      '+$mehrpreisCent Cent Mehrpreis)';
}

/// Spar-oder-Leih-Regeln: die Werte je Altersstufe.
abstract final class SparLeihRegeln {
  SparLeihRegeln._();

  /// Tabelle 1, Zeile „Erst sparen oder gleich leihen“: Stufe 1 „3 Tage
  /// sparen oder 1 € Mehrpreis“, Stufe 2 „4 Tage, 1 €“, Stufe 3 „5 Tage,
  /// 2 €“.
  static const Map<Altersstufe, SparLeihWerte> werte = {
    Altersstufe.jahr6bis7: SparLeihWerte(wartezeitTage: 3, mehrpreisCent: 100),
    Altersstufe.jahr8bis9: SparLeihWerte(wartezeitTage: 4, mehrpreisCent: 100),
    Altersstufe.jahr10: SparLeihWerte(wartezeitTage: 5, mehrpreisCent: 200),
  };

  /// Die Spar-oder-Leih-Werte der Stufe von [stufe].
  static SparLeihWerte fuer(Altersstufe stufe) => werte[stufe]!;
}
