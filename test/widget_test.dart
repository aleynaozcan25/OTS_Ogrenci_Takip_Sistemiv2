import 'package:flutter_test/flutter_test.dart';
import 'package:ogrenci_takip_flutter/data/curriculum.dart';
import 'package:ogrenci_takip_flutter/main.dart';
import 'package:ogrenci_takip_flutter/models/models.dart';

void main() {
  testWidgets('Login ekranı temel bileşenleri render eder',
      (WidgetTester tester) async {
    await tester.pumpWidget(const OgrenciTakipApp());

    expect(find.text('Öğrenci Takip Sistemi'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsWidgets);
    expect(find.text('Kayıt Ol'), findsOneWidget);
  });

  test('Ogrenci.fromJson iç içe ödev ve etkinlik listelerini doğru okur', () {
    final ogr = Ogrenci.fromJson({
      'id': 5,
      'ogrenci_no': '2024001',
      'ad': 'Ali',
      'soyad': 'Yılmaz',
      'bolum': 'Bilgisayar Programcılığı',
      'sinif': '1. Sınıf',
      'odev_durumlari': [
        {
          'id': 11,
          'ogrenci_id': 5,
          'ders_adi': 'Mobil Uygulama Geliştirme',
          'odev_basligi': 'Flutter İlk Ekran',
          'son_teslim_tarihi': '2026-12-20T00:00:00Z',
          'durum': 'İncelemede',
          'teslim_dosya_veya_link': 'https://example.com/odev.pdf',
          'ogretmen_notu': '',
        },
      ],
      'etkinlik_katilimlari': [
        {
          'id': 21,
          'ogrenci_id': 5,
          'etkinlik_adi': 'Kariyer Günleri',
          'kategori': 'Seminer / Konferans',
          'tarih': '2026-12-15T10:00:00Z',
          'katildi_mi': false,
          'giris_zamani': '2026-12-15T10:05:00Z',
          'cikis_zamani': null,
          'aciklama': 'Giriş yapıldı',
        },
      ],
    });

    expect(ogr.fullName, 'Ali Yılmaz');
    expect(ogr.odevler.length, 1);
    expect(ogr.odevler.first.teslimEdildiMi, isTrue);
    expect(ogr.odevler.first.ogrenciAdi, 'Ali Yılmaz');
    expect(ogr.etkinlikler.length, 1);
    expect(ogr.etkinlikler.first.isInProgress, isTrue);
    expect(ogr.etkinlikler.first.durumSummary, 'Etkinlikte (Giriş Yapıldı)');
  });

  test('Tüm bölümlerin müfredat dersleri tanımlı', () {
    expect(CurriculumData.bolumDersleri.length, 6);
    for (final bolum in CurriculumData.bolumDersleri.keys) {
      expect(CurriculumData.getDersler(bolum), isNotEmpty);
    }
  });
}
