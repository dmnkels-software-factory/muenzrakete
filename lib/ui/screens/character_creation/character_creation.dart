import 'package:material_ui/material_ui.dart';

import '../../../core/services/sound.dart';
import '../../../core/state/character.dart';
import '../../theme.dart';
import '../../widgets/character_view.dart';
import '../../widgets/symbol_bild.dart';

/// Bedienfeld der Charaktererstellung (Entwurf `01_charakter_*`).
///
/// Die große Live-Vorschau steht im Querformat links, im Hochformat oben;
/// daneben bzw. darunter die Auswahl-Karte „Erstelle deinen Charakter“ mit
/// zwei Chip-Gruppen – „Frisur“ (Kurz, Lang, Locken, Zöpfe) und „Gesicht“
/// (Rund, Oval, Eckig) – und den zwei Farbpaletten (Haare, Anzug). Jede
/// Auswahl ist sofort in der Vorschau sichtbar (AK6); bestätigt wird draußen
/// auf dem großen Raketen-Start-Button des Start-Screens (AK7).
///
/// UI-Überholung 2, Teil 2 – AP6 (Kriterium 9): Die Pfeil-Karussells mit
/// ihrem fest 250 dp breiten Anzeige-Feld („Gesicht: Rundes G…“) sind durch
/// Auswahl-Chips ersetzt – jede Option steht damit vollständig lesbar als
/// eigener Chip da (Key `frisur_chip_<Option>` bzw. `gesicht_chip_<Option>`),
/// der aktive Chip ist gefüllt (Spezifikation, Anforderung 9). Chips sind
/// Pillen von mindestens [AppTouch.min] Höhe und passen sich ihrer Schrift
/// an: Sie schneiden nie ab und brechen nie um.
///
/// Aufbau nach Entwurf: Im Querformat stehen Vorschau- und Auswahl-Karte
/// gleich hoch nebeneinander, im Hochformat gleich breit übereinander. Auf
/// knappem Raum (kleinere Test-Oberflächen) skaliert das Panel stufenlos
/// herunter, statt zu überlaufen.
class CharacterCreationPanel extends StatelessWidget {
  const CharacterCreationPanel({
    super.key,
    required this.entwurf,
    required this.onGeaendert,
    required this.sound,
  });

  /// Der aktuell angeschaute Charakter (noch nicht gespeichert).
  final Character entwurf;
  final ValueChanged<Character> onGeaendert;
  final SoundService sound;

  /// Abstand zwischen Vorschau- und Auswahl-Karte.
  static const double _kartenAbstand = AppSpacing.s24;

  /// Rahmen der Vorschau-Figur (Breite × Höhe) und Größe der Figur darin.
  static const double _rahmenBreite = 260;
  static const double _rahmenHoehe = 280;
  static const double _figurGroesse = 250;
  static const double _podestBreite = 200;
  static const double _podestHoehe = 40;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, raum) {
        // Hochformat (mehr Höhe als Breite): Karten übereinander, sonst
        // nebeneinander (Entwurf 01_charakter_hoch / 01_charakter_quer).
        final hoch = raum.maxHeight > raum.maxWidth;
        final Widget inhalt = hoch
            ? IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _vorschauKarte(fuelltHoehe: false),
                    const SizedBox(height: _kartenAbstand),
                    _auswahlKarte(),
                  ],
                ),
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _vorschauKarte(fuelltHoehe: true),
                    const SizedBox(width: _kartenAbstand),
                    _auswahlKarte(),
                  ],
                ),
              );
        return FittedBox(fit: BoxFit.scaleDown, child: inhalt);
      },
    );
  }

  /// Große Live-Vorschau auf einem Leuchtpodest. Mit [fuelltHoehe] bekommt
  /// der Figuren-Rahmen die Höhe, die die Karte neben der Auswahl-Karte
  /// zusätzlich hat (Querformat); die Figur bleibt in ihrer Größe und sitzt
  /// mittig.
  Widget _vorschauKarte({required bool fuelltHoehe}) {
    final rahmen = Center(
      child: SizedBox(
        width: _rahmenBreite,
        height: _rahmenHoehe,
        // Das Leuchtpodest (Asset) liegt unter den Füßen der Figur im
        // Figuren-Rahmen – Deko der Vorschau-Karte, kein eigenes Feld
        // (bewusste Stapelung innerhalb der Vorschau-Karte, Ausnahme von
        // Kriterium 4). Als Dekorationsbild, nicht als eigenes Bild-Element.
        child: Stack(
          fit: StackFit.expand,
          children: [
          const Align(
            alignment: Alignment.bottomCenter,
            child: _Leuchtpodest(
              breite: _podestBreite,
              hoehe: _podestHoehe,
            ),
          ),
            Padding(
              padding: const EdgeInsets.only(top: _rahmenHoehe - _figurGroesse),
              child: CharacterView(
                key: const Key('charakter_vorschau'),
                character: entwurf,
                size: _figurGroesse,
              ),
            ),
          ],
        ),
      ),
    );
    return DecoratedBox(
      key: const Key('charakter_vorschau_karte'),
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.glassRand),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('So siehst du aus!', style: AppText.karte),
            const SizedBox(height: AppSpacing.s8),
            if (fuelltHoehe) Expanded(child: rahmen) else rahmen,
          ],
        ),
      ),
    );
  }

  /// Auswahl-Karte „Erstelle deinen Charakter“: Chip-Gruppen Frisur und
  /// Gesicht, Farbpaletten Haare und Anzug.
  Widget _auswahlKarte() {
    return DecoratedBox(
      key: const Key('charakter_auswahl_karte'),
      decoration: BoxDecoration(
        color: AppColors.karte,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.glassRand),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Erstelle deinen Charakter', style: AppText.titel),
            const SizedBox(height: AppSpacing.s16),
            _chipGruppe(
              piktogramm: Symbol.schere,
              label: 'Frisur',
              keyPraefix: 'frisur_chip',
              optionen: Frisur.values,
              gewaehlt: entwurf.frisur,
              kurzLabel: (Frisur f) => f.kurzLabel,
              semantikLabel: (Frisur f) => f.label,
              onGewaehlt: (frisur) =>
                  _waehlen(entwurf.copyWith(frisur: frisur)),
            ),
            const SizedBox(height: AppSpacing.s16),
            _chipGruppe(
              piktogramm: Symbol.gesicht,
              label: 'Gesicht',
              keyPraefix: 'gesicht_chip',
              optionen: Gesichtsform.values,
              gewaehlt: entwurf.gesichtsform,
              kurzLabel: (Gesichtsform g) => g.kurzLabel,
              semantikLabel: (Gesichtsform g) => g.label,
              onGewaehlt: (gesichtsform) =>
                  _waehlen(entwurf.copyWith(gesichtsform: gesichtsform)),
            ),
            const SizedBox(height: AppSpacing.s16),
            _palette(
              piktogramm: Symbol.pinsel,
              label: 'Haarfarbe',
              farben: haarfarben,
              gewaehlt: entwurf.haarfarbe,
              keyPraefix: 'haarfarbe',
              onGewaehlt: (farbe) =>
                  _waehlen(entwurf.copyWith(haarfarbe: farbe)),
            ),
            const SizedBox(height: AppSpacing.s16),
            _palette(
              piktogramm: Symbol.kleidung,
              label: 'Anzug',
              farben: anzugfarben,
              gewaehlt: entwurf.anzugfarbe,
              keyPraefix: 'anzugfarbe',
              onGewaehlt: (farbe) =>
                  _waehlen(entwurf.copyWith(anzugfarbe: farbe)),
            ),
          ],
        ),
      ),
    );
  }

  void _waehlen(Character neu) {
    sound.play(SoundEffekt.klick);
    onGeaendert(neu);
  }

  /// Eine Chip-Gruppe: Kopfzeile (Piktogramm + Name) und darunter je Option
  /// ein Chip (`<keyPraefix>_<Option.name>`) in einer Reihe, der aktive
  /// gefüllt. Die Reihe richtet sich nach ihren Chips (Hauptsache minimal);
  /// die Karten breiten sich unter ihr aus.
  Widget _chipGruppe<T extends Enum>({
    required Symbol piktogramm,
    required String label,
    required String keyPraefix,
    required List<T> optionen,
    required T gewaehlt,
    required String Function(T) kurzLabel,
    required String Function(T) semantikLabel,
    required ValueChanged<T> onGewaehlt,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _gruppenKopf(piktogramm, label),
        const SizedBox(height: AppSpacing.s8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in optionen) ...[
              if (option != optionen.first)
                const SizedBox(width: AppSpacing.s12),
              _AuswahlChip(
                key: Key('${keyPraefix}_${option.name}'),
                label: kurzLabel(option),
                semantikLabel: semantikLabel(option),
                gewaehlt: option == gewaehlt,
                onTap: () => onGewaehlt(option),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Kopfzeile einer Gruppe: Piktogramm neben dem Namen.
  Widget _gruppenKopf(Symbol piktogramm, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SymbolBild(piktogramm, groesse: 26),
        const SizedBox(width: AppSpacing.s8),
        Text(label, style: AppText.fliessFett),
      ],
    );
  }

  /// Eine Farbpalette aus großen Farbpunkten; der gewählte Punkt hat einen Ring.
  Widget _palette({
    required Symbol piktogramm,
    required String label,
    required List<Color> farben,
    required Color gewaehlt,
    required String keyPraefix,
    required ValueChanged<Color> onGewaehlt,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _gruppenKopf(piktogramm, label),
        const SizedBox(height: AppSpacing.s8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < farben.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s8),
              _farbPunkt(farben[i], i, gewaehlt, keyPraefix, onGewaehlt),
            ],
          ],
        ),
      ],
    );
  }

  Widget _farbPunkt(
    Color farbe,
    int index,
    Color gewaehlt,
    String keyPraefix,
    ValueChanged<Color> onGewaehlt,
  ) {
    final istGewaehlt = farbe == gewaehlt;
    return Semantics(
      button: true,
      label: 'Farbe wählen',
      selected: istGewaehlt,
      child: InkWell(
        key: Key('${keyPraefix}_$index'),
        onTap: () => onGewaehlt(farbe),
        customBorder: const CircleBorder(),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: farbe,
            border: Border.all(
              color: istGewaehlt ? Colors.white : AppColors.glassRand,
              width: istGewaehlt ? 5 : 2,
            ),
            boxShadow: istGewaehlt
                ? [
                    BoxShadow(
                      color: farbe.withValues(alpha: 0.55),
                      blurRadius: 10,
                      spreadRadius: 3,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}

/// Auswahl-Chip einer Option (Entwurf `01_charakter_*`): Pille mit mindestens
/// [AppTouch.min] Höhe; der aktive Chip ist gefüllt ([AppColors.aktion],
/// Schrift in [AppColors.primaer]), die übrigen sind Glas-Flächen mit Rand.
/// Der Chip richtet sich nach seiner Schrift (eine Zeile, nie Ellipse).
/// Semantics tragen den ausführlichen Namen ([semantikLabel]), sichtbar steht
/// das Kurzlabel.
class _AuswahlChip extends StatelessWidget {
  const _AuswahlChip({
    super.key,
    required this.label,
    required this.semantikLabel,
    required this.gewaehlt,
    required this.onTap,
  });

  /// Sichtbare Beschriftung (Kurzlabel der Option).
  final String label;

  /// Ausführlicher Name für Semantics und Sprachausgabe.
  final String semantikLabel;

  /// `true` → aktiv (gefüllt).
  final bool gewaehlt;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ecken = BorderRadius.circular(AppRadius.pille);
    return Semantics(
      button: true,
      selected: gewaehlt,
      child: Material(
        color: gewaehlt ? AppColors.aktion : AppColors.karte,
        borderRadius: ecken,
        child: InkWell(
          onTap: onTap,
          borderRadius: ecken,
          child: Container(
            height: AppTouch.min,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
            decoration: BoxDecoration(
              borderRadius: ecken,
              border: gewaehlt ? null : Border.all(color: AppColors.glassRand),
            ),
            // `Center` mit `widthFactor` schrumpft auf die Schriftbreite
            // (ein `Align` ohne Faktor würde in der Gruppe auf volle Breite
            // wachsen); die Höhe kommt von der Box.
            child: Center(
              widthFactor: 1.0,
              child: Text(
                label,
                semanticsLabel: semantikLabel,
                maxLines: 1,
                softWrap: false,
                style: AppText.fliessFett.copyWith(
                  color: gewaehlt ? AppColors.primaer : AppColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Leuchtpodest unter den Füßen der Vorschau-Figur (Asset `podest.png`).
///
/// Als Dekorationsbild geladen es der Test-Runner außerhalb der Fake-Async-
/// Uhr und ohne eigenes `Image`-Element im Baum – deshalb wird es beim ersten
/// Aufbau vorgeladen ([precacheImage]). So steht es schon im ersten gemalten
/// Bild (kein Aufpoppen auf dem Gerät, keine halbfertige Fläche in
/// Goldens, die den echten Einstieg `main()` verwenden).
class _Leuchtpodest extends StatefulWidget {
  const _Leuchtpodest({required this.breite, required this.hoehe});

  final double breite;
  final double hoehe;

  @override
  State<_Leuchtpodest> createState() => _LeuchtpodestState();
}

class _LeuchtpodestState extends State<_Leuchtpodest> {
  bool _vorGeladen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vorGeladen) return;
    _vorGeladen = true;
    precacheImage(const AssetImage('assets/images/podest.png'), context);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('charakter_podest'),
      width: widget.breite,
      height: widget.hoehe,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/podest.png'),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
