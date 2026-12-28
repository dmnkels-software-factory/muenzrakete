import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Ziel-Box eines Minispiels (UI-Überholung AP2, Entwurf Abschnitt 4).
///
/// `DragTarget` mit den Layout-Regeln des Entwurfs: mindestens
/// [AppTouch.zielBox] (96×96 dp) groß, weißer Kartenfluss mit E1-Schatten
/// und **dickem Farbrand** in der Akzentfarbe des Ziels. Schwebt ein
/// gezogenes Stück darüber, hebt sich der Rand ab (farbige Rückmeldung
/// ohne Lesekenntnisse). Der Inhalt kommt aus [inhalt] und erfährt über
/// das `aktiv`-Flag, ob gerade etwas über der Box schwebt.
///
/// Die Box nimmt jedes gezogene Stück an (freundlich, AK15/AK20): Die
/// **Bewertung** macht das Minispiel in [onNehmen] – falsche Versuche
/// wackeln und werden erklärt, nie bestraft.
class GameDropZone<T extends Object> extends StatelessWidget {
  const GameDropZone({
    super.key,
    required this.onNehmen,
    required this.inhalt,
    this.akzentfarbe = AppColors.blau,
    this.flaeche,
    this.breite,
    this.hoehe,
    this.padding = const EdgeInsets.all(AppSpacing.s12),
  });

  /// Nimmt das losgelassene Stück entgegen (Bewertung durch das Minispiel).
  final void Function(T daten) onNehmen;

  /// Inhalt der Box; `aktiv` = ein Stück schwebt darüber.
  final Widget Function(BuildContext context, bool aktiv) inhalt;

  /// Farbe des dicken Rands (Bereichsfarbe des Ziels).
  final Color akzentfarbe;

  /// Flächenfarbe; Standard Kartenweiß, z. B. Erfolgs-Tönung für belegte
  /// Fächer.
  final Color? flaeche;

  /// Feste Breite (optional; sonst dem Inhalt folgend, mindestens 96 dp).
  final double? breite;

  /// Feste Höhe (optional; sonst dem Inhalt folgend, mindestens 96 dp).
  final double? hoehe;

  /// Innenabstand der Box (Standard 12 dp; im kompakten Phone-Querformat 8 dp).
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DragTarget<T>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => onNehmen(details.data),
      builder: (context, kandidat, abgelehnt) {
        final aktiv = kandidat.isNotEmpty;
        return AnimatedContainer(
          duration: AppMotion.schnell,
          curve: AppMotion.kurve,
          width: breite,
          height: hoehe,
          constraints: const BoxConstraints(
            minWidth: AppTouch.zielBox,
            minHeight: AppTouch.zielBox,
          ),
          padding: padding,
          decoration: BoxDecoration(
            color: flaeche ?? AppColors.karte,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.karte)),
            border: Border.all(
              color: aktiv ? akzentfarbe : akzentfarbe.withValues(alpha: 0.55),
              width: aktiv ? 8 : 5,
            ),
            boxShadow: AppShadows.karte,
          ),
          child: inhalt(context, aktiv),
        );
      },
    );
  }
}
