import 'package:material_ui/material_ui.dart';

/// Die MünzRakete „Kosmo“ als Bild (Logo auf dem Start-Screen, Begleiter,
/// Level-Feier). Die Grafik liegt als PNG unter `assets/images/kosmo.png`
/// (Quelle: `docs/design/quellen/kosmo.svg`).
///
/// [grad] dreht die Rakete leicht (Bogenmaß). [mitFlamme] bleibt als
/// Parameter erhalten; die Flamme ist Teil der Grafik.
class Rakete extends StatelessWidget {
  const Rakete({
    super.key,
    this.size = 120,
    this.grad = -0.32,
    this.mitFlamme = true,
  });

  final double size;
  final double grad;
  final bool mitFlamme;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Transform.rotate(
        angle: grad * 0.5,
        child: Image.asset(
          'assets/images/kosmo.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
