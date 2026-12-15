import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import 'excel_saver.dart';

class ExcelService {
  static final _dateFmt = DateFormat('dd.MM.yyyy');
  static final _dateTimeFmt = DateFormat('dd.MM.yyyy HH:mm');

  static String _sanitizeSheetName(String rawName, Set<String> usedNames) {
    var clean = rawName.replaceAll(RegExp(r'[\\/?*\[\]:]'), '_').trim();
    if (clean.isEmpty) clean = 'Sayfa';
    if (clean.length > 28) clean = clean.substring(0, 28).trim();

    var candidate = clean;
    var counter = 1;
    while (usedNames.contains(candidate.toLowerCase())) {
      candidate = '${clean}_${counter++}';
      if (candidate.length > 31) {
        candidate = candidate.substring(0, 31);
      }
    }
    usedNames.add(candidate.toLowerCase());
    return candidate;
  }

  static String _sanitizeFileName(String rawTitle) {
    final clean = rawTitle
        .replaceAll(RegExp(r'[^a-zA-Z0-9ğüşıöçĞÜŞİÖÇ._ -]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
    final safe = clean.isEmpty ? 'Rapor' : clean;
    return '$safe.xlsx';
  }

  static Future<String> _buildAndSaveWorkbook<T>({
    required String fileTitle,
    required Map<String, List<T>> groups,
    required List<String> headers,
    required List<CellValue> Function(T item) rowMapper,
  }) async {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    final usedNames = <String>{};

    for (final entry in groups.entries) {
      if (entry.value.isEmpty) continue;
      final sheetName = _sanitizeSheetName(entry.key, usedNames);
      final sheet = excel[sheetName];
      sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
      for (final item in entry.value) {
        sheet.appendRow(rowMapper(item));
      }
    }

    if (defaultSheet != null && !usedNames.contains(defaultSheet.toLowerCase())) {
      excel.delete(defaultSheet);
    }

    final encoded = excel.encode();
    if (encoded == null) {
      throw Exception('Excel dosyası oluşturulamadı.');
    }

    return saveAndShareExcelBytes(
      Uint8List.fromList(encoded),
      _sanitizeFileName(fileTitle),
    );
  }

  static Future<String> exportHomeworkReport({
    required String title,
    required Map<String, List<OdevDurumu>> groupedByCourse,
  }) {
    return _buildAndSaveWorkbook<OdevDurumu>(
      fileTitle: title,
      groups: groupedByCourse,
      headers: const [
        'Öğrenci No',
        'Ad Soyad',
        'Bölüm',
        'Sınıf',
        'Ders Adı',
        'Ödev Başlığı',
        'Son Teslim Tarihi',
        'Durum',
        'Teslim Tarihi',
        'Dosya / Link',
        'Öğretmen Notu',
      ],
      rowMapper: (o) => [
        TextCellValue(o.ogrenciNo),
        TextCellValue(o.ogrenciAdi),
        TextCellValue(o.bolum),
        TextCellValue(o.sinif),
        TextCellValue(o.dersAdi),
        TextCellValue(o.odevBasligi),
        TextCellValue(_dateFmt.format(o.sonTeslimTarihi)),
        TextCellValue(o.durum),
        TextCellValue(
          o.teslimTarihi != null ? _dateTimeFmt.format(o.teslimTarihi!) : '-',
        ),
        TextCellValue(o.teslimDosyaVeyaLink.isEmpty ? '-' : o.teslimDosyaVeyaLink),
        TextCellValue(o.ogretmenNotu.isEmpty ? '-' : o.ogretmenNotu),
      ],
    );
  }

  static Future<String> exportEventReport({
    required String title,
    required Map<String, List<EtkinlikKatilim>> groupedByEvent,
  }) {
    return _buildAndSaveWorkbook<EtkinlikKatilim>(
      fileTitle: title,
      groups: groupedByEvent,
      headers: const [
        'Öğrenci No',
        'Ad Soyad',
        'Bölüm',
        'Sınıf',
        'Etkinlik Adı',
        'Kategori',
        'Tarih',
        'Katılım Durumu',
        'Giriş Saati',
        'Çıkış Saati',
        'Açıklama',
      ],
      rowMapper: (e) => [
        TextCellValue(e.ogrenciNo),
        TextCellValue(e.ogrenciAdi),
        TextCellValue(e.bolum),
        TextCellValue(e.sinif),
        TextCellValue(e.etkinlikAdi),
        TextCellValue(e.kategori),
        TextCellValue(_dateFmt.format(e.tarih)),
        TextCellValue(e.durumSummary),
        TextCellValue(
          e.girisZamani != null ? _dateTimeFmt.format(e.girisZamani!) : '-',
        ),
        TextCellValue(
          e.cikisZamani != null ? _dateTimeFmt.format(e.cikisZamani!) : '-',
        ),
        TextCellValue(e.aciklama.isEmpty ? '-' : e.aciklama),
      ],
    );
  }
}
