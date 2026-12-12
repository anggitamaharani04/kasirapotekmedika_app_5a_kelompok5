import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasirapotek_kelompok5/helpers/produk_image_helper.dart';
import 'package:kasirapotek_kelompok5/models/produk.dart';

void main() {
  group('ProdukImageHelper', () {
    test('produkAwalSQLite memakai path aset lokal yang benar untuk OBT-023 dan OBT-025', () {
      final omron = produkAwalSQLite.firstWhere((p) => p.kodeProduk == 'OBT-023');
      final hansaplast = produkAwalSQLite.firstWhere((p) => p.kodeProduk == 'OBT-025');

      expect(omron.gambarUrl, 'assets/images/omron_tensi.png');
      expect(hansaplast.gambarUrl, 'assets/images/hansaplast_kain_elastis.png');
    });

    test('resolvePath menormalkan prefix path aset lokal dengan benar', () {
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: '/assets/images/omron_tensi.png',
          kodeProduk: 'OBT-023',
        ),
        'assets/images/omron_tensi.png',
      );
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: 'assets/assets/images/hansaplast_kain_elastis.png',
          kodeProduk: 'OBT-025',
        ),
        'assets/images/hansaplast_kain_elastis.png',
      );
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: r'assets\images\omron_tensi.png',
          kodeProduk: 'OBT-023',
        ),
        'assets/images/omron_tensi.png',
      );
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: 'images/hansaplast_kain_elastis.png',
          kodeProduk: 'OBT-025',
        ),
        'assets/images/hansaplast_kain_elastis.png',
      );
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: 'omron_tensi.png',
          kodeProduk: 'OBT-023',
        ),
        'assets/images/omron_tensi.png',
      );
    });

    test('resolvePath tidak menimpa OBT-023/OBT-025 dengan link HTTP lama', () {
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: 'https://images.unsplash.com/photo-1631815588090-d4bfec5b1ccb',
          kodeProduk: 'OBT-023',
        ),
        'assets/images/omron_tensi.png',
      );
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: 'https://images.unsplash.com/photo-1603398938378-e54eab446dde',
          kodeProduk: 'OBT-025',
        ),
        'assets/images/hansaplast_kain_elastis.png',
      );
    });

    test('resolvePath tetap mempertahankan foto data:image hasil upload kamera/galeri', () {
      const dataUri = 'data:image/jpeg;base64,/9j/4AAQSkZJRg==';
      expect(
        ProdukImageHelper.resolvePath(
          gambarUrl: dataUri,
          kodeProduk: 'OBT-023',
        ),
        dataUri,
      );
    });

    testWidgets('buildImage merender Image.asset untuk OBT-023 dan OBT-025', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SizedBox(
                  height: 100,
                  width: 100,
                  child: ProdukImageHelper.buildImage(
                    gambarUrl: 'assets/images/omron_tensi.png',
                    kodeProduk: 'OBT-023',
                    namaProduk: 'Omron Tensimeter',
                  ),
                ),
                SizedBox(
                  height: 100,
                  width: 100,
                  child: ProdukImageHelper.buildImage(
                    gambarUrl: 'assets/images/hansaplast_kain_elastis.png',
                    kodeProduk: 'OBT-025',
                    namaProduk: 'Hansaplast Kain Elastis',
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final imageWidgets = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(imageWidgets.length, 2);
      expect((imageWidgets[0].image as AssetImage).assetName, 'assets/images/omron_tensi.png');
      expect(
        (imageWidgets[1].image as AssetImage).assetName,
        'assets/images/hansaplast_kain_elastis.png',
      );
    });
  });
}
