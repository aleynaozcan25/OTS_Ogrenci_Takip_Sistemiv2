import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/models.dart';

class AuthResult {
  final Kullanici kullanici;
  final Ogrenci? ogrenci;
  AuthResult({required this.kullanici, this.ogrenci});
}

class SupabaseService {
  static SupabaseClient get _db => Supabase.instance.client;

  // ================= GİRİŞ & KAYIT =================

  static Future<AuthResult> login(
    String usernameInput,
    String passwordInput,
  ) async {
    final username = usernameInput.trim();
    final password = passwordInput.trim();

    if (username.isEmpty || password.isEmpty) {
      throw Exception(
        'Lütfen kullanıcı adı / öğrenci no ve şifre alanlarını doldurun.',
      );
    }

    final usersRaw = await _db
        .from('kullanicilar')
        .select()
        .ilike('kullanici_adi', username);

    Kullanici? matchedUser;
    for (final row in usersRaw) {
      final candidate = Kullanici.fromJson(row);
      if (candidate.sifre == password) {
        matchedUser = candidate;
        break;
      }
    }

    if (matchedUser == null) {
      throw Exception('Kullanıcı adı / Öğrenci No veya şifre hatalı!');
    }

    if (matchedUser.rol == KullaniciRolu.ogretmenAdmin) {
      return AuthResult(kullanici: matchedUser);
    }

    // Öğrenci profilini bul veya oluştur
    Ogrenci? ogrenci;
    if (matchedUser.ogrenciId != null) {
      ogrenci = await fetchOgrenciById(matchedUser.ogrenciId!);
    }
    ogrenci ??= await fetchOgrenciByNo(matchedUser.kullaniciAdi);

    if (ogrenci == null) {
      final inserted = await _db
          .from('ogrenciler')
          .insert({
            'ogrenci_no': matchedUser.kullaniciAdi,
            'ad': matchedUser.ad,
            'soyad': matchedUser.soyad,
            'bolum': matchedUser.bolum.isEmpty
                ? 'Bilgisayar Programcılığı'
                : matchedUser.bolum,
            'sinif': '1. Sınıf',
          })
          .select('*, odev_durumlari(*), etkinlik_katilimlari(*)')
          .single();
      ogrenci = Ogrenci.fromJson(inserted);
      await _db
          .from('kullanicilar')
          .update({'ogrenci_id': ogrenci.id})
          .eq('id', matchedUser.id);
    }

    return AuthResult(kullanici: matchedUser, ogrenci: ogrenci);
  }

  static Future<void> register({
    required String ad,
    required String soyad,
    required String kullaniciAdi,
    required String sifre,
    required bool isOgrenci,
    required String bolum,
    required String sinif,
  }) async {
    final existing = await _db
        .from('kullanicilar')
        .select('id')
        .ilike('kullanici_adi', kullaniciAdi.trim());

    if (existing.isNotEmpty) {
      throw Exception('Bu kullanıcı adı / öğrenci no zaten sistemde kayıtlı!');
    }

    if (isOgrenci) {
      int ogrenciId;
      final existingOgr = await fetchOgrenciByNo(kullaniciAdi.trim());
      if (existingOgr != null) {
        ogrenciId = existingOgr.id;
      } else {
        final insertedOgr = await _db
            .from('ogrenciler')
            .insert({
              'ogrenci_no': kullaniciAdi.trim(),
              'ad': ad.trim(),
              'soyad': soyad.trim(),
              'bolum': bolum,
              'sinif': sinif,
            })
            .select('id')
            .single();
        ogrenciId = (insertedOgr['id'] as num).toInt();
      }

      await _db.from('kullanicilar').insert({
        'kullanici_adi': kullaniciAdi.trim(),
        'sifre': sifre.trim(),
        'rol': 'Ogrenci',
        'ad': ad.trim(),
        'soyad': soyad.trim(),
        'bolum': bolum,
        'ogrenci_id': ogrenciId,
      });
    } else {
      await _db.from('kullanicilar').insert({
        'kullanici_adi': kullaniciAdi.trim(),
        'sifre': sifre.trim(),
        'rol': 'OgretmenAdmin',
        'ad': ad.trim(),
        'soyad': soyad.trim(),
        'bolum': bolum,
      });
    }
  }

  // ================= ÖĞRENCİ CRUD & SORGULAMA =================

  static Future<List<Ogrenci>> fetchAllOgrenciler() async {
    final data = await _db
        .from('ogrenciler')
        .select('*, odev_durumlari(*), etkinlik_katilimlari(*)')
        .order('ogrenci_no', ascending: true);

    return data.map((row) => Ogrenci.fromJson(row)).toList();
  }

  static Future<Ogrenci?> fetchOgrenciById(int id) async {
    final data = await _db
        .from('ogrenciler')
        .select('*, odev_durumlari(*), etkinlik_katilimlari(*)')
        .eq('id', id)
        .maybeSingle();
    return data == null ? null : Ogrenci.fromJson(data);
  }

  static Future<Ogrenci?> fetchOgrenciByNo(String ogrenciNo) async {
    final data = await _db
        .from('ogrenciler')
        .select('*, odev_durumlari(*), etkinlik_katilimlari(*)')
        .ilike('ogrenci_no', ogrenciNo)
        .maybeSingle();
    return data == null ? null : Ogrenci.fromJson(data);
  }

  static Future<void> addOgrenci({
    required String ogrenciNo,
    required String ad,
    required String soyad,
    required String bolum,
    required String sinif,
  }) async {
    final existing = await fetchOgrenciByNo(ogrenciNo.trim());
    if (existing != null) {
      throw Exception('Bu öğrenci numarası zaten mevcut!');
    }
    await _db.from('ogrenciler').insert({
      'ogrenci_no': ogrenciNo.trim(),
      'ad': ad.trim(),
      'soyad': soyad.trim(),
      'bolum': bolum,
      'sinif': sinif,
    });
  }

  static Future<void> updateOgrenci({
    required int id,
    required String ogrenciNo,
    required String ad,
    required String soyad,
    required String bolum,
    required String sinif,
  }) async {
    await _db.from('ogrenciler').update({
      'ogrenci_no': ogrenciNo.trim(),
      'ad': ad.trim(),
      'soyad': soyad.trim(),
      'bolum': bolum,
      'sinif': sinif,
    }).eq('id', id);
  }

  static Future<void> deleteOgrenci(int id) async {
    await _db.from('ogrenciler').delete().eq('id', id);
  }

  // ================= ÖDEV İŞLEMLERİ =================

  static Future<void> addTopluOdev({
    required List<int> ogrenciIds,
    required String dersAdi,
    required String odevBasligi,
    required DateTime sonTeslimTarihi,
    required String durum,
    String ogretmenNotu = 'Atandı',
  }) async {
    final rows = ogrenciIds
        .map((id) => {
              'ogrenci_id': id,
              'ders_adi': dersAdi,
              'odev_basligi': odevBasligi.trim(),
              'son_teslim_tarihi': sonTeslimTarihi.toUtc().toIso8601String(),
              'durum': durum,
              'ogretmen_notu':
                  ogretmenNotu.trim().isEmpty ? 'Atandı' : ogretmenNotu.trim(),
            })
        .toList();
    await _db.from('odev_durumlari').insert(rows);
  }

  static Future<void> updateOdevEvaluation({
    required int id,
    required String durum,
    required String ogretmenNotu,
  }) async {
    await _db.from('odev_durumlari').update({
      'durum': durum,
      'ogretmen_notu': ogretmenNotu,
    }).eq('id', id);
  }

  static Future<void> submitStudentHomework({
    required int odevId,
    required String linkOrFileUrl,
    required String existingTeacherNote,
  }) async {
    final note =
        existingTeacherNote.trim().isEmpty || existingTeacherNote == 'Atandı'
            ? 'Teslim Edildi - Değerlendirme Bekliyor'
            : existingTeacherNote;

    await _db.from('odev_durumlari').update({
      'teslim_dosya_veya_link': linkOrFileUrl.trim(),
      'teslim_tarihi': DateTime.now().toUtc().toIso8601String(),
      'durum': 'İncelemede',
      'ogretmen_notu': note,
    }).eq('id', odevId);
  }

  static Future<void> deleteOdev(int id) async {
    await _db.from('odev_durumlari').delete().eq('id', id);
  }

  static Future<void> deleteOdevToplu(List<int> ids) async {
    await _db.from('odev_durumlari').delete().inFilter('id', ids);
  }

  static Future<String> uploadFileToBucket({
    required String folder,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final safeFolder = folder.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        '$safeFolder/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    await _db.storage.from(SupabaseConfig.storageBucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );

    return _db.storage
        .from(SupabaseConfig.storageBucket)
        .getPublicUrl(storagePath);
  }

  // ================= ETKİNLİK & SEMİNER İŞLEMLERİ =================

  static Future<void> addTopluEtkinlik({
    required List<int> ogrenciIds,
    required String etkinlikAdi,
    required String kategori,
    required DateTime tarih,
    String aciklama = 'Katılım Bekleniyor',
  }) async {
    final rows = ogrenciIds
        .map((id) => {
              'ogrenci_id': id,
              'etkinlik_adi': etkinlikAdi.trim(),
              'kategori': kategori,
              'tarih': tarih.toUtc().toIso8601String(),
              'katildi_mi': false,
              'aciklama':
                  aciklama.trim().isEmpty ? 'Katılım Bekleniyor' : aciklama.trim(),
            })
        .toList();
    await _db.from('etkinlik_katilimlari').insert(rows);
  }

  static Future<void> checkInEvent(int etkinlikId) async {
    final now = DateTime.now();
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await _db.from('etkinlik_katilimlari').update({
      'giris_zamani': now.toUtc().toIso8601String(),
      'katildi_mi': false,
      'aciklama': 'Öğrenci girişi yapıldı ($hhmm)',
    }).eq('id', etkinlikId);
  }

  static Future<void> checkOutEvent(int etkinlikId) async {
    final now = DateTime.now();
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await _db.from('etkinlik_katilimlari').update({
      'cikis_zamani': now.toUtc().toIso8601String(),
      'katildi_mi': true,
      'aciklama': 'Giriş-Çıkış tamamlandı ($hhmm)',
    }).eq('id', etkinlikId);
  }

  static Future<void> deleteEtkinlik(int id) async {
    await _db.from('etkinlik_katilimlari').delete().eq('id', id);
  }

  // ================= CANLI SENKRONİZASYON (REALTIME) =================

  static RealtimeChannel subscribeChanges(void Function() onChanged) {
    final channel =
        _db.channel('ots_realtime_${DateTime.now().millisecondsSinceEpoch}');
    for (final table in ['ogrenciler', 'odev_durumlari', 'etkinlik_katilimlari']) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onChanged(),
      );
    }
    return channel.subscribe();
  }
}
