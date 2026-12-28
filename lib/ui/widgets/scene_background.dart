import 'package:material_ui/material_ui.dart';

import 'weltraum_hintergrund.dart';

/// Hintergrund für Start-Screen und Spielwelt (Weltraum-Szene).
///
/// Behält den Namen und die Parameter der früheren Himmel-Wiese-Szene, damit
/// die Screens unverändert darauf aufbauen; [mitSonne] hat keine Wirkung
/// mehr (die Szene ist jetzt der Weltraum).
class SceneBackground extends StatelessWidget {
  const SceneBackground({super.key, this.child, this.mitSonne = true});

  final Widget? child;
  final bool mitSonne;

  @override
  Widget build(BuildContext context) => WeltraumHintergrund(child: child);
}
