import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Zieh-Objekt eines Minispiels (UI-Überholung AP2, Entwurf Abschnitt 4).
///
/// Ummantelt Flutters `Draggable` mit den Layout-Regeln des Entwurfs: Das
/// ruhende Stück ist mindestens [AppTouch.ziehObjekt] groß (Entwurf:
/// „Zieh-Objekte mindestens 64 dp“), beim Ziehen wächst es ein wenig
/// (Rückmeldung unter dem Finger) und an seiner Stelle bleibt eine halb-
/// transparente Spur liegen. Der Anker folgt dem Finger
/// (`pointerDragAnchorStrategy`), damit das Stück dort greift, wo das Kind
/// es berührt hat.
///
/// Der Schlüssel liegt auf diesem Widget selbst (z. B.
/// `Key('geldstueck_10')`) – Treffer- und Größenprüfung der UI-Tests finden
/// so genau dieses eine Zieh-Objekt.
///
/// Das Stück reagiert immer nur auf einen Finger zugleich: Setzt ein
/// zweiter Finger auf demselben Stück auf, startet kein zweiter Zieh-Avatar
/// und am Ziel wird genau einmal gezählt (Issue „Spielstand sicher speichern,
/// Fehlerberichte schlanker, Tests schneller“, AP5).
///
/// Ein **Tipp** (Finger hebt ohne Ziehen wieder ab) löst [beimAntippen] aus
/// (Issue „Münze nur angetippt: keine Hilfe, dass man ziehen muss“, AP1): Ein
/// Kind, das eine Münze nur antippt, bekommt so gesagt, dass es sie ziehen
/// muss. Ziehen und Tipp schließen sich aus: Bewegt sich der Finger über die
/// Erkennungsschwelle, beginnt der Zug und kein Tipp; ohne Bewegung gewinnt
/// der Tipp erst beim Abheben. Ohne [beimAntippen] verhält sich das Stück
/// genau wie bisher.
class GameDragItem<T extends Object> extends StatelessWidget {
  const GameDragItem({
    super.key,
    required this.daten,
    required this.kind,
    required this.zug,
    this.label,
    this.minGroesse = AppTouch.ziehObjekt,
    this.beimAntippen,
  });

  /// Was beim Loslassen übergeben wird (z. B. der Cent-Wert einer Münze).
  final T daten;

  /// Ruhendes Stück (mindestens [minGroesse]×[minGroesse] dp).
  final Widget kind;

  /// Vergrößerte Darstellung während des Zugs (Feedback unter dem Finger).
  final Widget zug;

  /// Optionales Label für Screenreader (Bedienung ohne Blickkontakt).
  final String? label;

  /// Mindestkantenlänge in dp (Standard [AppTouch.ziehObjekt] = 64 dp; im
  /// kompakten Phone-Querformat mindestens [AppTouch.min] = 48 dp).
  final double minGroesse;

  /// Optionaler Callback für einen Tipp auf das ruhende Stück (AP1): Löst
  /// aus, sobald der Finger ohne zu ziehen wieder abhebt – etwa um Kosmo
  /// sagen zu lassen, dass man das Stück ziehen muss. Die ganze Fläche ab
  /// [minGroesse] ist Trefffläche, auch neben der runden Münze.
  /// `null` (Standard) → das Stück bleibt unverändert, kein Tipp.
  final VoidCallback? beimAntippen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Draggable<T>(
        data: daten,
        // Nur ein Finger zugleich (Issue „Spielstand sicher speichern …“,
        // AP5): Ohne Grenze startete ein zweiter Finger auf demselben Stück
        // einen zweiten Zieh-Avatar, und beide zählten beim Loslassen über
        // dem Ziel – die 2-€-Münze bezahlte 4 €. Der zweite Finger löst
        // nichts aus (kein Avatar, keine Meldung); nach dem Loslassen ist
        // das Stück wieder ganz normal ziehbar.
        maxSimultaneousDrags: 1,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: zug,
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: kind,
        ),
        child: _tippbar(
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: minGroesse,
              minHeight: minGroesse,
            ),
            child: kind,
          ),
        ),
      ),
    );
  }

  /// Das ruhende Stück, bei [beimAntippen] in einem undurchsichtigen
  /// `GestureDetector` (`HitTestBehavior.opaque` – auch ein Treffer neben
  /// der Grafik, innerhalb der Mindestfläche, zählt). Der Tipp-Knoten liegt
  /// *innerhalb* des `Draggable`: In der Gesture-Arena gewinnt der Tipp nur,
  /// wenn der Finger ohne Bewegung abhebt; überschreitet er die
  /// Erkennungsschwelle, startet der Zug und der Tipp verwirft. Während des
  /// Zugs ignoriert das `Draggable` Zeiger auf dem ruhenden Stück – die Spur
  /// ist nicht tippbar.
  Widget _tippbar(Widget kind) {
    final beimAntippen = this.beimAntippen;
    if (beimAntippen == null) return kind;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: beimAntippen,
      child: kind,
    );
  }
}
