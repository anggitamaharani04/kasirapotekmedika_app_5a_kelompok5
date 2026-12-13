import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasirapotek_kelompok5/models/pelanggan.dart';
import 'package:kasirapotek_kelompok5/pages/kelola_pelanggan_page.dart';

void main() {
  group('KelolaPelangganPage Google Maps helpers', () {
    test(
      'parseKoordinatInput mendukung format "lat, lng", "/lat,lng", dan "@lat,lng"',
      () {
        final plain = KelolaPelangganPage.parseKoordinatInput(
          '-3.298280, 114.588820',
        );
        expect(plain, isNotNull);
        expect(plain!.lat, closeTo(-3.298280, 0.000001));
        expect(plain.lng, closeTo(114.588820, 0.000001));

        final fromPath = KelolaPelangganPage.parseKoordinatInput(
          'https://www.google.com/maps/search/-3.301234,114.591234',
        );
        expect(fromPath, isNotNull);
        expect(fromPath!.lat, closeTo(-3.301234, 0.000001));
        expect(fromPath.lng, closeTo(114.591234, 0.000001));

        final fromMapsLink = KelolaPelangganPage.parseKoordinatInput(
          'https://www.google.com/maps/place/Banjarmasin/@-3.319437,114.590755,15z/data=!3m1!4b1',
        );
        expect(fromMapsLink, isNotNull);
        expect(fromMapsLink!.lat, closeTo(-3.319437, 0.000001));
        expect(fromMapsLink.lng, closeTo(114.590755, 0.000001));

        expect(KelolaPelangganPage.parseKoordinatInput('95.0, 114.0'), isNull);
        expect(KelolaPelangganPage.parseKoordinatInput('tidak valid'), isNull);
      },
    );

    test('buildGoogleMapsSearchUri mendukung koordinat dan alamat', () {
      final byCoords = KelolaPelangganPage.buildGoogleMapsSearchUri(
        lat: -3.29828,
        lng: 114.58882,
        alamat: 'Jl. Hasan Basri',
      );
      expect(byCoords.toString(), contains('query=-3.29828,114.58882'));

      final byAddress = KelolaPelangganPage.buildGoogleMapsSearchUri(
        alamat: 'Jl. Hasan Basri No. 12, Banjarmasin',
      );
      expect(
        byAddress.toString(),
        contains('query=Jl.%20Hasan%20Basri%20No.%2012%2C%20Banjarmasin'),
      );

      final emptyUri = KelolaPelangganPage.buildGoogleMapsSearchUri();
      expect(emptyUri.toString(), 'https://www.google.com/maps');
    });

    test(
      'buildGoogleMapsNavigationUri menangani lokasi kosong dan koordinat valid',
      () {
        const tanpaLokasi = Pelanggan(
          kodePelanggan: 'CUST-1',
          namaPelanggan: 'Ani',
          nomorWa: '08123456',
          alamat: 'Banjarmasin',
          createdAt: '2026-12-13',
        );
        expect(
          KelolaPelangganPage.buildGoogleMapsNavigationUri(tanpaLokasi),
          isNull,
        );

        const denganLokasi = Pelanggan(
          kodePelanggan: 'CUST-2',
          namaPelanggan: 'Budi',
          nomorWa: '08123456',
          alamat: 'Banjarmasin',
          latitude: -3.29828,
          longitude: 114.58882,
          createdAt: '2026-12-13',
        );
        final navUri = KelolaPelangganPage.buildGoogleMapsNavigationUri(
          denganLokasi,
        );
        expect(navUri, isNotNull);
        expect(navUri.toString(), contains('destination=-3.29828,114.58882'));
      },
    );
  });

  testWidgets(
    'Tombol Tempel Koordinat membaca Clipboard, mengekstrak koordinat, menampilkan notifikasi, dan dialog menutup bersih',
    (tester) async {
      String clipboardText = 'teks bukan koordinat';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': clipboardText};
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.pumpWidget(const MaterialApp(home: KelolaPelangganPage()));
      await tester.pump();

      await tester.tap(find.text('Tambah Pelanggan'));
      await tester.pumpAndSettle();

      final tempelBtn = find.text('Tempel Koordinat');
      expect(tempelBtn, findsOneWidget);

      // 1. Uji clipboard tidak valid -> notifikasi gagal
      await tester.ensureVisible(tempelBtn);
      await tester.tap(tempelBtn);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Format koordinat di clipboard tidak valid'),
        findsOneWidget,
      );

      // 2. Uji clipboard valid (@lat,lng) -> isi koordinat & notifikasi berhasil
      clipboardText =
          'https://www.google.com/maps/place/Tes/@-3.298280,114.588820,17z';
      await tester.tap(tempelBtn);
      await tester.pumpAndSettle();

      expect(find.text('-3.298280, 114.588820'), findsOneWidget);
      expect(
        find.text('Titik aktif: -3.298280, 114.588820'),
        findsOneWidget,
      );
      expect(
        find.text('Koordinat berhasil ditempel: -3.298280, 114.588820'),
        findsOneWidget,
      );

      // 3. Isi field wajib dan simpan -> dialog menutup bersih tanpa assertion
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Ibu Sari');
      await tester.enterText(fields.at(1), '08123456789');
      await tester.enterText(fields.at(2), 'Jl. Merdeka No. 10');
      await tester.pump();

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
