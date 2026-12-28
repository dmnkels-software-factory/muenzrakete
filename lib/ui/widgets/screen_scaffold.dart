import 'package:material_ui/material_ui.dart';

import 'weltraum_hintergrund.dart';

/// Grundgerüst jedes Screens: Material-Fläche, Weltraum-Hintergrund, SafeArea
/// und – als einzige Ausnahme vom „kein Stack für Interaktives“-Regel – ein
/// Slot für modale Overlays (z. B. die Level-Feier).
///
/// Das Gerüst setzt selbst ein transparentes `Scaffold` (UI-Überholung 2,
/// Teil 2 – AP1): Es liefert jedem Text und jedem Icon des Screens einen
/// `Material`-Vorfahren. Ohne diesen fällt Flutter auf seinen Fehlerstil
/// zurück (gelbe doppelte Unterstreichung, „fallback style; consider putting
/// your text in a Material“) – so geschah es bisher in der Spielwelt, die als
/// einziger Screen kein eigenes Scaffold hatte. Screens legen deshalb kein
/// eigenes `Scaffold` mehr darüber; der Screen-Key gehört an [ScreenScaffold]
/// (z. B. `Key('ankleide_screen')`). Der Hintergrund bleibt transparent, weil
/// der Weltraum-Hintergrund ihn vollständig malt.
///
/// Solange [overlay] gesetzt ist, blockiert ein Absorber die Bedienung des
/// Inhalts darunter: Overlays verhalten sich damit wie Dialoge, darunter
/// liegende interaktive Elemente sind garantiert nicht erreichbar und können
/// sich mit ihnen nicht überlappen. Das Overlay muss den ganzen Screen
/// ausfüllen (Wurzel `Positioned.fill`), wie es [LevelUpFeier] tut.
class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({super.key, required this.body, this.overlay});

  /// Screen-Inhalt; die SafeArea (Status-/Navigationsleiste) wird beachtet.
  final Widget body;

  /// Optionales modales Overlay (`Positioned.fill`-Wurzel, z. B.
  /// [LevelUpFeier]).
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final inhalt = WeltraumHintergrund(child: SafeArea(child: body));
    final abdeckung = overlay;
    // Der Inhalt bleibt an derselben Stelle im Baum, ob ein Overlay da ist
    // oder nicht: Erscheint und verschwindet es (Level-Feier, Belohnung),
    // wird nur der Absorber um- und das Overlay ein- und ausgeschaltet.
    // Ein Umbau (Inhalt mal direkt, mal im Stack) baut den ganzen Inhalt
    // samt Zustand neu auf – Kosmo (Companion) liest dann seinen Satz noch
    // einmal vor, über dem Lob aus dem Overlay (Review zu Pull Request #71).
    return Scaffold(
      // Transparent: Den Hintergrund malt der Weltraum-Hintergrund; das
      // Scaffold dient nur als Material-Fläche (DefaultTextStyle, InkWell).
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: AbsorbPointer(absorbing: abdeckung != null, child: inhalt),
          ),
          ?abdeckung,
        ],
      ),
    );
  }
}
