import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muenzrakete/core/state/character.dart';
import 'package:muenzrakete/core/state/outfit.dart';
import 'package:muenzrakete/ui/widgets/character_view.dart';

import '../abnahme/ui_kit.dart' show assetPfadVon;

/// Die 61 Charakter-Ebenen (Issue „Neue Bilder übernehmen“, AP3 und AP4).
///
/// - K9: gleiche Dateinamen, jede Datei ein PNG mit 600×840 Pixeln.
/// - K10: In jeder Kombination aus Frisur, Kopfform, Haarfarbe, Anzug und
///   Zubehör gibt es alle Ebenen, sie liegen deckungsgleich übereinander, und
///   das Gesicht liegt über der vorderen Haarebene.
/// - K13: Die Dateien sind byte-identisch zu den freigegebenen Vorlagen.
/// - K14: Der Vorlagenordner ist weg, und die README verweist nicht darauf.
void main() {
  test('K9/K13: Alle 61 Ebenen sind die freigegebenen PNGs in 600×840', () {
    final dateien = {
      for (final datei
          in Directory('assets/images/charakter').listSync().whereType<File>())
        datei.uri.pathSegments.last.replaceAll('.png', ''): datei,
    };
    expect(dateien.keys.toSet(), _pruefsummen.keys.toSet());
    expect(dateien, hasLength(61));
    for (final MapEntry(key: name, value: datei) in dateien.entries) {
      final bytes = datei.readAsBytesSync();
      expect(bytes.sublist(1, 4), 'PNG'.codeUnits, reason: name);
      final kopf = ByteData.sublistView(bytes);
      expect(
        (kopf.getUint32(16), kopf.getUint32(20)),
        (600, 840),
        reason: name,
      );
      expect('${sha256.convert(bytes)}', _pruefsummen[name], reason: name);
    }
  });

  testWidgets('K9: Jede Ebene liegt im Bündel und lässt sich dekodieren', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final name in _pruefsummen.keys) {
        final daten = await rootBundle.load('assets/images/charakter/$name.png');
        final bild = await decodeImageFromList(daten.buffer.asUint8List());
        expect((bild.width, bild.height), (600, 840), reason: name);
        bild.dispose();
      }
    });
  });

  testWidgets(
    'K10: Jede Kombination stapelt vorhandene Ebenen deckungsgleich, das '
    'Gesicht über den vorderen Haaren',
    (tester) async {
      final gesehen = <String>{};
      var anzahl = 0;
      for (final frisur in Frisur.values) {
        for (final kopf in Gesichtsform.values) {
          for (final haar in haarfarben) {
            for (final anzug in anzugfarben) {
              for (final outfits in _zubehoer) {
                await tester.pumpWidget(
                  Center(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: CharacterView(
                        character: Character(
                          frisur: frisur,
                          gesichtsform: kopf,
                          haarfarbe: haar,
                          anzugfarbe: anzug,
                        ),
                        outfits: outfits,
                      ),
                    ),
                  ),
                );
                final wo = '$frisur, $kopf, $haar, $anzug, $outfits';
                final bilder = find.byType(Image).evaluate().toList();
                final ebenen = [
                  for (final bild in bilder)
                    assetPfadVon(bild).split('/').last.replaceAll('.png', ''),
                ];
                expect(_pruefsummen.keys, containsAll(ebenen), reason: wo);
                final flaeche = tester.getRect(find.byWidget(bilder.first.widget));
                for (final bild in bilder) {
                  expect(
                    tester.getRect(find.byWidget(bild.widget)),
                    flaeche,
                    reason: wo,
                  );
                }
                final h = haarfarben.indexOf(haar);
                final a = anzugfarben.indexOf(anzug);
                expect(ebenen, [
                  if (frisur != Frisur.kurz) 'hinten_${frisur.name}_$h',
                  'koerper_$a',
                  if (frisur == Frisur.zipfel) 'knoepfe_$a',
                  'kopf_${kopf.name}',
                  'vorn_${frisur.name}_$h',
                  'gesicht',
                  if (outfits.contains(OutfitTeil.brille)) 'brille',
                  if (outfits.contains(OutfitTeil.kappe)) 'kappe',
                  if (outfits.contains(OutfitTeil.hut)) 'hut',
                ], reason: wo);
                gesehen.addAll(ebenen);
                anzahl++;
              }
            }
          }
        }
      }
      expect(anzahl, 4 * 3 * 6 * 6 * _zubehoer.length);
      expect(gesehen, _pruefsummen.keys.toSet(), reason: 'keine Ebene verwaist');
    },
  );

  test('K14: Der Vorlagenordner ist entfernt, die README verweist nicht darauf', () {
    expect(Directory('design/neue-bilder').existsSync(), isFalse);
    expect(
      File('README.md').readAsStringSync(),
      isNot(contains('design/neue-bilder')),
    );
  });
}

/// Zubehör: ohne, jedes Teil einzeln und die Brille mit Kappe oder Hut.
const _zubehoer = <Set<OutfitTeil>>[
  {},
  {OutfitTeil.brille},
  {OutfitTeil.kappe},
  {OutfitTeil.hut},
  {OutfitTeil.brille, OutfitTeil.kappe},
  {OutfitTeil.brille, OutfitTeil.hut},
];

/// SHA-256 der freigegebenen Vorlagen je Ebene.
const _pruefsummen = {
  'brille': '095762ab6e46b60d747e70b7ed858c634e95d4a147adf6635c5390c71a2af45f',
  'gesicht': 'c369deb211a7ea3a791d8e8939cd685f02a1facaaee0065f8cb4024093eacf52',
  'hinten_lang_0': 'db191ac9780473d02d11d2eb75f3a5775ae7e5d4436747974c2b1406f868b438',
  'hinten_lang_1': 'c1c09757acc3dda9d29cbef1b9193ba08ca3a2338628f17f488b4dc4d35ad2c3',
  'hinten_lang_2': '4d907d196301906d853e12db9d0c421e03dc8e44891b02dbf8ed488ea87a6415',
  'hinten_lang_3': 'a9e1a0e979194d830a5ea851f0b9f2a6e029474ef0ca9c00da3c8d4cb9dae08a',
  'hinten_lang_4': 'b3b902786f9fcc28ee2e5338760e527c2d3bf5829c7c7d9f28fbc736c8596657',
  'hinten_lang_5': '53b6b8fa4902bce84dc5085fa35bf7ffdff8289bdb56bf1fae5adebf8eee9fe3',
  'hinten_locken_0': '2091432ca63c268fb2f55497deb33c86fef4ee6d5b0064e223ac9f75d357c814',
  'hinten_locken_1': '874fed989a04f563ac96740345ce84c0e5db12b5c99a0e2779c140b2af906e88',
  'hinten_locken_2': '5fe0e4cd7013a631da12366d28b366a03313a87a74c3c8f2395109b8c67d92b5',
  'hinten_locken_3': '25c6f2007336be700a5b11638959deae53708e85d5439e6866c0889eaac2c556',
  'hinten_locken_4': '2dd0d3fbe8ec808ca08993fefa14400433822546ca49ec29cd1c187ac5da2dd0',
  'hinten_locken_5': '057b476defa942015801d638595f6d6bad005f1565d5152ceba3bc57e35dd927',
  'hinten_zipfel_0': '2edff13550f17b91c5bb56b34c1766c3e8e9b6f52889d6cb25de598716c72336',
  'hinten_zipfel_1': 'e694994b17424915e9d61a9d2282622b17d17ce542f4626dfb24d5fd213cdc16',
  'hinten_zipfel_2': '8b5a33e000b593923c5c29b469d4249dd54dd67c2b0a264fdb4ddc90e84c55d8',
  'hinten_zipfel_3': '00662d36cc90f3b715bb5fd1d9faf0b8557d953544e099aaeb60c9fb4488bbcb',
  'hinten_zipfel_4': 'f9e7a97357952d318d119d9ada86d16536b9b8dc287d567f470706b20c58e6f2',
  'hinten_zipfel_5': 'fcfc17b65d3622994a402c16bd52a91207f430f393504d5076186027c715ac30',
  'hut': '9407561c3774251924c5e4195f4c2063b344135035a5c87a279012af7da9d14e',
  'kappe': '75e24bfb03f3268a1cc8d6790194fc6a78bd805e9d971886851c25681ac2407f',
  'knoepfe_0': '76810a7ea6f1beb5c351c57722376bf5cbbed061da26913a7089f713e1377346',
  'knoepfe_1': 'c23b0c0e14bb183f9786ee0873cb426f588e8c4d2ddb40350fa49ce8c83ed267',
  'knoepfe_2': '1acbbfdc47b6c6671201b304145197a02f394ad2c6455f0b07511b78bb791001',
  'knoepfe_3': '32b0d08356a6248704721d0b7240a213fbecf34bb50dbc9cf17d98164e2e4ef0',
  'knoepfe_4': 'ea1c2573b19f02eacfe30653f4911034a70123b98a134b47e3dd2cf88e414c0e',
  'knoepfe_5': '3593609c3f38cc3a740942542bbd61d4a9178606b2544db6a6e0a95a9b4dafb4',
  'koerper_0': '81e62d25e833db422522c7954b9f311af1a896d0ff165dd2b3d2f7ea5d5b1b36',
  'koerper_1': '40cb5f537c9c4404077216e476b70602a4f3bdb2a8165fd0cfeb5f28ca0fe76c',
  'koerper_2': '4ef64471adba7ea58e2be7ee619f9ba8cd02e7fd51f7d8a41e3a48176cad3b40',
  'koerper_3': 'c5748684ee2f625ce9adabcba150166d5944d8f12df4d51f33a93a0d7105ee26',
  'koerper_4': '22f2d8fbd77bc4ef51b8b69c12d72fc1dd01514b5d2f7bb6d98ec8084d51741b',
  'koerper_5': 'f68b1a0e619038bbe75b4a50cb99739a2ea203da94f8b12d3dbcf73278b3a7ee',
  'kopf_eckig': '5201b1e0a190e7b635522b33f39d32b5515c3870744c599d0bbbc922dceb3a85',
  'kopf_oval': 'a0a94e38175798d2899e5cce9b113746625a63c29c15328581bc52b0fdcb882a',
  'kopf_rund': '29f95ef9ad4289f5f0d11c4c0dc3d4d9ad9d9eed5481f912ddd8c750e7d3b709',
  'vorn_kurz_0': '6f0459f981b6d222c9a4b1bbd090c3abd7fd04130de16c8044e9a02f47cec871',
  'vorn_kurz_1': '0290fb32cbd8a0d1e1f13f38579513e091d582f4858d649fdeadbc36373935e0',
  'vorn_kurz_2': '7bc6c96a0012d1476390765e24812e3ae0113e4fb3fbe56662334d4e85476dcc',
  'vorn_kurz_3': '20227bde88c26f00b6a35fa737762ae8209e91ec52cb4deca9edff9a1cdcddd5',
  'vorn_kurz_4': '5ea729fedab4e2700ec90f237ad6b54c7235289f97de122d3b2e75893dba2a37',
  'vorn_kurz_5': 'd307a9b9ad3cb5ca4f78f5d19dbf1af3fb86819946004ca02e25d6132f614abd',
  'vorn_lang_0': 'ad7bafad515dc9aa77b40f404014920cfcc13eca20324a428a981c678669baa5',
  'vorn_lang_1': '86eb58fa6b88c9183b17752e1d6749059e408ada16c443c5c2973656180c7ade',
  'vorn_lang_2': '5d763ccc4be9bfed32f0ced7e631b8b2cea724d8045eddd45fd13eb839f40138',
  'vorn_lang_3': '20563771f081729b00383408c3d7e5ecb39eaf50ffff7de149ef7a12a0c60488',
  'vorn_lang_4': '183d0ddfcf65a708957ded1f2ac695e9732b72508fb4cc67caf5d5ad4382d1f1',
  'vorn_lang_5': '14da1121b93f88279a10f36ad1d493f43c858b2fb33d3c51c5222e93fb8c4068',
  'vorn_locken_0': '25c161cc2a1d3226a6f8113e677ad201b2037fa306a0f8639c163bc353f50e9b',
  'vorn_locken_1': '8b73874e617d085c9a0f7543e49b655130379b90acc7a7335c809ab13657aa64',
  'vorn_locken_2': 'f62a5b1417fce744e464d3b421f88714abf58076cf2e9b37ad15df04e2a3e840',
  'vorn_locken_3': '28ee9866d6c07a357d079b6da19e115dc082774d1501bf691c00298850f9ad04',
  'vorn_locken_4': '71a9fe2dd6dd31ba75de9816551226e0e56b6128963ce6ef51044398130daa9e',
  'vorn_locken_5': 'c44cc353862c10c9831dee9cad39dc74fa00db1dadcaf38de42ebef5e31230e7',
  'vorn_zipfel_0': '31f65625d519b7cdccf445e0f379267082afefde697df42ccd50a4136804da08',
  'vorn_zipfel_1': 'b387a3bd1935b43e60652d7690d7d40afa633e571a621521c2a982572646c887',
  'vorn_zipfel_2': 'a1a4562d7b828872264ec3bcf87702716798af046a223e54f81f646b5ab025f6',
  'vorn_zipfel_3': '876a1d8a54431d5560da1644e0f371274a853a5a7fad4a166eb97adf6654d499',
  'vorn_zipfel_4': 'f3966e53cb6428edd0784e85826029e3211b243e94cd7853389dc035d1f9e6b4',
  'vorn_zipfel_5': '2390faa6c22c190536cc07171fb805a9f85a3d80ace0b6223b81beb8b1b64867',
};
