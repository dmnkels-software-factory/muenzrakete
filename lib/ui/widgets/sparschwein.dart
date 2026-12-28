import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/services/service_scope.dart';
import '../../core/services/sound.dart';
import '../theme.dart';
import 'coin.dart';
import 'wackler.dart';

/// Das Sparschwein der Bank als Bild (`assets/images/schwein.png`, Quelle:
/// `docs/design/quellen/schwein.svg`).
///
/// [mitMuenze] ist in der Grafik enthalten (Goldmünze über dem Schlitz).
/// [fuellstand] (0–1) zeigt das Sparguthaben als wachsenden Füllbalken
/// unter dem Schwein (AK22) – ohne Lesekenntnisse als „voller“ erkennbar.
class Sparschwein extends StatelessWidget {
  const Sparschwein({
    super.key,
    this.size = 240,
    this.mitMuenze = true,
    this.fuellstand = 0,
  });

  final double size;
  final bool mitMuenze;

  /// Anteil des Sparziels, der schon im Schwein liegt (0.0–1.0, AK22).
  final double fuellstand;

  @override
  Widget build(BuildContext context) {
    final hoehe = size * 0.72;
    return SizedBox(
      width: size,
      height: hoehe,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/schwein.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          Positioned(
            left: size * 0.30,
            right: size * 0.30,
            bottom: 0,
            height: hoehe * 0.07,
            child: ClipRRect(
              // Key für die Screen-Prüfung (UI-Überholung 2, Teil 2): Der
              // Balken liegt als Stack-Geschwister unter der Schwein-Grafik
              // (bewusste Stapelung im Baustein) – mit eigenem Namen ist das
              // eine dokumentierte Ausnahme statt eines namenlosen Befunds.
              key: const Key('sparschwein_fuellstand'),
              borderRadius: BorderRadius.circular(AppRadius.balken),
              child: Stack(
                children: [
                  const ColoredBox(
                    color: AppColors.bahn,
                    child: SizedBox.expand(),
                  ),
                  FractionallySizedBox(
                    widthFactor: fuellstand.clamp(0.0, 1.0),
                    child: const ColoredBox(
                      color: AppColors.gold,
                      child: SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Das Sparschwein als Drop-Ziel für Münzen (AP7, AK22/AK24).
///
/// Eine hier abgelegte Münze fliegt in einer **Wurf-Parabel** in den Schlitz
/// (Entwurf Abschnitt 4), das Schwein hüpft kurz und das Münz-Klirren spielt.
/// Ob der Wurf zählt, entscheidet [beiEinzahlung]: Liefert sie `false`
/// (z. B. zu große Münze im Sparabenteuer), wackelt das Schwein freundlich
/// und nichts passiert – die Aufruferin erklärt den Fehler (AK25).
///
/// Alle Animationen sind endlich, damit `pumpAndSettle` in Tests endet.
class SparschweinZiel extends StatefulWidget {
  const SparschweinZiel({
    super.key,
    required this.beiEinzahlung,
    this.size = 320,
    this.fuellstand = 0,
  });

  /// Prüft die eingeworfene Münze: `true` = einbehalten, `false` = zurückweisen.
  final bool Function(int cent) beiEinzahlung;

  /// Breite des Schweins in Pixeln.
  final double size;

  /// Anteil des Ziels, der schon drin liegt (0.0–1.0, AK22).
  final double fuellstand;

  @override
  State<SparschweinZiel> createState() => _SparschweinZielState();
}

class _SparschweinZielState extends State<SparschweinZiel>
    with TickerProviderStateMixin {
  /// Wurf-Parabel der fliegenden Münze (endlich, einmal pro Einwurf).
  late final AnimationController _wurf = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  /// Freuden-Hüpfer nach dem Landen der Münze.
  late final AnimationController _hopp = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  /// Münze in der Luft: Wert + Startpunkt (lokal). `null` = keine fliegt.
  int? _flugCent;
  Offset? _flugVon;

  /// Nummer des letzten abgelehnten Wurfs (Wackeln, AK25).
  int _abgelehnt = 0;

  /// Sound-Dienst; erst nach dem ersten Build verfügbar.
  SoundService? _sound;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sound = ServiceScope.maybeOf(context)?.sound;
  }

  @override
  void initState() {
    super.initState();
    _wurf.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      // Gelanden: Klirren, Hüpfer – und die Münze ist im Schwein.
      _sound?.play(SoundEffekt.muenze);
      _hopp.forward(from: 0);
      setState(() {
        _flugCent = null;
        _flugVon = null;
      });
    });
  }

  @override
  void dispose() {
    _wurf.dispose();
    _hopp.dispose();
    super.dispose();
  }

  /// Ziel-Punkt des Wurfs: der Schlitz oben auf dem Schwein (lokal).
  Offset get _schlitz =>
      Offset(widget.size * 0.5, widget.size * 0.72 * 0.34);

  void _einwerfen(int cent, Offset globalVon) {
    if (!widget.beiEinzahlung(cent)) {
      // Freundlich zurückweisen (AK25): wackeln, Münze bleibt beim Absender.
      setState(() => _abgelehnt++);
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    final von = box == null ? Offset.zero : box.globalToLocal(globalVon);
    setState(() {
      _flugCent = cent;
      _flugVon = von;
    });
    _wurf.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final breite = widget.size;
    final hoehe = widget.size * 0.72;
    return DragTarget<int>(
      key: const Key('sparschwein_einzahlen'),
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) =>
          _einwerfen(details.data, details.offset),
      builder: (context, kandidat, abgelehnt) {
        final aktiv = kandidat.isNotEmpty;
        return SizedBox(
          width: breite,
          height: hoehe + 24,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Hüpfer nach dem Landen: kurz größer und zusammengequetscht.
              AnimatedBuilder(
                animation: _hopp,
                builder: (context, kind) {
                  final t = _hopp.value;
                  final hop = math.sin(t * math.pi);
                  return Transform.translate(
                    offset: Offset(0, -10 * hop),
                    child: Transform.scale(
                      scaleX: 1 + 0.05 * hop,
                      scaleY: 1 - 0.07 * hop,
                      alignment: Alignment.bottomCenter,
                      child: kind,
                    ),
                  );
                },
                child: Wackler(
                  nr: _abgelehnt,
                  child: Sparschwein(
                    key: const Key('sparschwein'),
                    size: breite,
                    fuellstand: widget.fuellstand,
                  ),
                ),
              ),
              // Leuchtender Rahmen, während eine Münze über dem Schwein schwebt.
              if (aktiv)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: MRColors.primaer,
                          width: 6,
                        ),
                      ),
                    ),
                  ),
                ),
              // Die fliegende Münze auf ihrer Parabel in den Schlitz.
              if (_flugCent != null && _flugVon != null)
                AnimatedBuilder(
                  animation: _wurf,
                  builder: (context, kind) {
                    final t = _wurf.value;
                    final von = _flugVon!;
                    final bogen = 4 * 90.0 * t * (1 - t);
                    final punkt = Offset(
                      von.dx + (_schlitz.dx - von.dx) * t,
                      von.dy + (_schlitz.dy - von.dy) * t - bogen,
                    );
                    return Positioned(
                      left: punkt.dx - 32,
                      top: punkt.dy - 32,
                      child: Transform.scale(
                        scale: 1 - 0.45 * t,
                        child: kind,
                      ),
                    );
                  },
                  child: GeldStueckWidget(cent: _flugCent!, groesse: 64),
                ),
            ],
          ),
        );
      },
    );
  }
}
