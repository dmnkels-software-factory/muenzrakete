import 'package:material_ui/material_ui.dart';

import '../../core/state/ort_fortschritt.dart';
import '../theme.dart';
import 'auto_scale_text.dart';
import 'planeten_karte.dart' show PlanetenKarte;
import 'spiel_geruest.dart';
import 'symbol_bild.dart';

/// Orts-Kachel der Spielwelt-Übersicht: Grafik in der Akzentfarbe des
/// Bereichs plus Name und Unterzeile – Wegfindung ohne Lesekenntnisse über
/// Farbe + Bild (Entwurf Abschnitt 4).
///
/// Aufbau nach dem freigegebenen Entwurf `02_welt_*` (UI-Überholung 2,
/// Teil 2 – AP2): Der Name steht in einer Zeile oben links über die volle
/// Kachelbreite, darunter eine kurze [unterzeile], die Grafik unten rechts.
/// Der Name bricht nie mitten im Wort um und wird nie abgeschnitten – reicht
/// die Breite nicht, verkleinert [AutoScaleText] die Schrift bis zur
/// Mindestgröße ([AppText.kachelNameMin]). Die Grafik nimmt den Platz unter
/// den Texten ein (höchstens [AppKachel.grafikBreite] der Innenbreite und
/// [AppKachel.grafikHoehe] der Resthöhe) und skaliert mit der Kachel, weil
/// das Raster der Spielwelt die Fläche bis zur Kosmo-Leiste füllt.
///
/// Die Kachel ist mindestens 48×48 dp (deutlich größer gewählt), der
/// Entry-Fade bleibt unter 300 ms und nutzt nur opacity/transform
/// (deterministische Goldens).
///
/// Noch zu (Issue „Sechs neue Welten mit 18 Minispielen“, AP1): Ein Ort, dessen
/// Minispiel erst mit einem späteren Paket kommt, steht abgedunkelt mit
/// Schloss statt Häkchen in der Kachel ([gesperrt]) – ohne Lesen erkennbar,
/// wie bei den gesperrten Planeten; [gesperrtHinweis] geht in die Semantik.
class AreaTile extends StatelessWidget {
  const AreaTile({
    super.key,
    required this.name,
    required this.piktogramm,
    required this.akzentfarbe,
    this.unterzeile = '',
    this.fortschritt,
    this.gesperrt = false,
    this.gesperrtHinweis,
    this.onTap,
  });

  /// Name des Bereichs (Text ist immer zusätzlich da).
  final String name;

  /// Kurze Unterzeile unter dem Namen (z. B. „Münzen sortieren“); leer →
  /// keine Zeile, die Grafik bekommt den Platz.
  final String unterzeile;

  /// Grafik des Bereichs (unten rechts).
  final Widget piktogramm;

  /// Akzentfarbe des Bereichs (z. B. [AppColors.bereich]).
  final Color akzentfarbe;

  /// Fortschritt an diesem Ort (Issue „Sechs neue Welten …“, AP4): Ist der
  /// Ort geschafft, zeigt die Kachel oben rechts ein Häkchen und die
  /// erreichten Sterne (1–3) ohne Text.
  final OrtFortschritt? fortschritt;

  /// Ist der Ort noch zu (Minispiel folgt später)? Dann zeigt die Kachel
  /// ein Schloss und bleibt abgedunkelt.
  final bool gesperrt;

  /// Kosmos Hinweis für die Semantik der gesperrten Kachel.
  final String? gesperrtHinweis;

  /// Aktion beim Antippen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.entry,
      curve: AppMotion.kurve,
      builder: (context, t, kind) => Opacity(
        // Noch zu: abgedunkelt wie ein gesperrter Planet.
        opacity: t * (gesperrt ? PlanetenKarte.gesperrtOpazitaet : 1),
        child: Transform.translate(
          offset: Offset(0, AppSpacing.s12 * (1 - t)),
          child: kind,
        ),
      ),
      child: _DruckKachel(
        name: name,
        unterzeile: unterzeile,
        piktogramm: piktogramm,
        akzentfarbe: akzentfarbe,
        fortschritt: fortschritt,
        gesperrt: gesperrt,
        gesperrtHinweis: gesperrtHinweis,
        onTap: onTap,
      ),
    );
  }
}

/// Klickbare Karte mit Druck-Rückmeldung (Scale 0,96 für 100 ms).
class _DruckKachel extends StatefulWidget {
  const _DruckKachel({
    required this.name,
    required this.unterzeile,
    required this.piktogramm,
    required this.akzentfarbe,
    this.fortschritt,
    this.gesperrt = false,
    this.gesperrtHinweis,
    this.onTap,
  });

  final String name;
  final String unterzeile;
  final Widget piktogramm;
  final Color akzentfarbe;
  final OrtFortschritt? fortschritt;
  final bool gesperrt;
  final String? gesperrtHinweis;
  final VoidCallback? onTap;

  @override
  State<_DruckKachel> createState() => _DruckKachelState();
}

class _DruckKachelState extends State<_DruckKachel> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final kompakt = SpielGeruest.istKompakt(context);
    final geschafft = widget.fortschritt?.geschafft ?? false;
    final sterne = widget.fortschritt?.sterne ?? 0;
    final basisLabel = widget.unterzeile.isEmpty
        ? widget.name
        : '${widget.name}, ${widget.unterzeile}';
    final semantikLabel = widget.gesperrt
        ? '$basisLabel: noch zu.'
              '${widget.gesperrtHinweis == null ? '' : ' ${widget.gesperrtHinweis}'}'
        : (geschafft
              ? '$basisLabel, geschafft, $sterne von ${OrtFortschritt.maxSterne} Sternen'
              : basisLabel);
    // Noch zu: Schloss oben rechts statt Häkchen (oder allein, wenn noch
    // nichts geschafft ist).
    final Widget? schloss = widget.gesperrt
        ? SymbolBild(
            Symbol.schloss,
            key: const Key('ort_schloss'),
            groesse: kompakt ? 20 : 26,
          )
        : null;

    final kopfTexte = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Name in einer Zeile über die verfügbare Breite – die Grafik steht
        // darunter.
        AutoScaleText(
          key: const Key('kachel_name'),
          widget.name,
          style: AppText.kachelName,
          mindestGroesse: kompakt ? 15 : AppText.kachelNameMin,
        ),
        if (widget.unterzeile.isNotEmpty) ...[
          SizedBox(height: kompakt ? 2 : AppSpacing.s4),
          AutoScaleText(
            key: const Key('kachel_unterzeile'),
            widget.unterzeile,
            style: AppText.hinweis,
            mindestGroesse: AppText.kachelUnterzeileMin,
          ),
        ],
      ],
    );

    return Semantics(
      button: true,
      label: semantikLabel,
      child: Listener(
        onPointerDown: (_) => setState(() => _gedrueckt = true),
        onPointerUp: (_) => setState(() => _gedrueckt = false),
        onPointerCancel: (_) => setState(() => _gedrueckt = false),
        child: AnimatedScale(
          scale: _gedrueckt ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: AppMotion.kurve,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(widget.akzentfarbe, Colors.white, 0.22)!,
                  widget.akzentfarbe,
                ],
              ),
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.karte),
              ),
              boxShadow: AppShadows.karte,
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.karte),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onTap,
                  child: Padding(
                    padding: EdgeInsets.all(
                      kompakt ? AppSpacing.s12 : AppSpacing.s16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((geschafft || schloss != null) && !kompakt)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: kopfTexte),
                              const SizedBox(width: AppSpacing.s8),
                              schloss ?? _OrtFortschrittBadge(sterne: sterne),
                            ],
                          )
                        else
                          kopfTexte,
                        // Restfläche: Grafik unten rechts (füllt sie so weit,
                        // wie ihr Seitenverhältnis es erlaubt). Im kompakten
                        // Phone-Querformat steht das Fortschritts-Abzeichen
                        // unten links neben der Grafik, damit der Ortsname
                        // oben die volle Kachelbreite behält.
                        Expanded(
                          child: kompakt && geschafft
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _OrtFortschrittBadge(
                                      sterne: sterne,
                                      kompakt: true,
                                    ),
                                    const SizedBox(width: AppSpacing.s4),
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.bottomRight,
                                        child: FractionallySizedBox(
                                          key: const Key('kachel_grafik'),
                                          widthFactor: 0.9,
                                          heightFactor: AppKachel.grafikHoehe,
                                          child: FittedBox(
                                            fit: BoxFit.contain,
                                            alignment: Alignment.bottomRight,
                                            clipBehavior: Clip.none,
                                            child: widget.piktogramm,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Align(
                                  alignment: Alignment.bottomRight,
                                  child: FractionallySizedBox(
                                    key: const Key('kachel_grafik'),
                                    widthFactor: AppKachel.grafikBreite,
                                    heightFactor: AppKachel.grafikHoehe,
                                    child: FittedBox(
                                      fit: BoxFit.contain,
                                      alignment: Alignment.bottomRight,
                                      clipBehavior: Clip.none,
                                      child: widget.piktogramm,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fortschritts-Abzeichen einer geschafften Ortskachel (Issue „Sechs neue
/// Welten …“, AP4, R1): oben das grüne Häkchen, darunter die erreichten
/// Sterne (1–3) als gefüllte bzw. leere Sterne – ohne Lesen erkennbar.
class _OrtFortschrittBadge extends StatelessWidget {
  const _OrtFortschrittBadge({required this.sterne, this.kompakt = false});

  final int sterne;
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    final ohneAnimation = MediaQuery.disableAnimationsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: kompakt
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.7, end: 1.0),
          duration: ohneAnimation
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: AppMotion.kurve,
          builder: (context, skala, kind) =>
              Transform.scale(scale: skala, child: kind),
          child: SymbolBild(
            Symbol.haken,
            key: const Key('ort_haken'),
            groesse: kompakt ? 20 : 26,
          ),
        ),
        SizedBox(height: kompakt ? 2 : AppSpacing.s4),
        Row(
          key: const Key('ort_sterne'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < OrtFortschritt.maxSterne; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s4 / 2),
              SymbolBild(
                i < sterne ? Symbol.stern : Symbol.sternLeer,
                key: Key(
                  i < sterne ? 'ort_stern_voll_$i' : 'ort_stern_leer_$i',
                ),
                groesse: kompakt ? 14 : 18,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
