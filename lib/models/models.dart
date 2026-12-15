enum KullaniciRolu {
  ogretmenAdmin('OgretmenAdmin'),
  ogrenci('Ogrenci');

  final String dbValue;
  const KullaniciRolu(this.dbValue);

  static KullaniciRolu fromDb(String? value) {
    if (value == 'OgretmenAdmin') return KullaniciRolu.ogretmenAdmin;
    return KullaniciRolu.ogrenci;
  }
}

class Kullanici {
  final int id;
  final String kullaniciAdi;
  final String sifre;
  final KullaniciRolu rol;
  final String ad;
  final String soyad;
  final String bolum;
  final int? ogrenciId;

  Kullanici({
    required this.id,
    required this.kullaniciAdi,
    required this.sifre,
    required this.rol,
    required this.ad,
    required this.soyad,
    required this.bolum,
    this.ogrenciId,
  });

  String get fullName => '$ad $soyad'.trim();

  factory Kullanici.fromJson(Map<String, dynamic> json) {
    return Kullanici(
      id: (json['id'] as num?)?.toInt() ?? 0,
      kullaniciAdi: json['kullanici_adi'] as String? ?? '',
      sifre: json['sifre'] as String? ?? '',
      rol: KullaniciRolu.fromDb(json['rol'] as String?),
      ad: json['ad'] as String? ?? '',
      soyad: json['soyad'] as String? ?? '',
      bolum: json['bolum'] as String? ?? '',
      ogrenciId: (json['ogrenci_id'] as num?)?.toInt(),
    );
  }
}

class EtkinlikKatilim {
  final int id;
  final int ogrenciId;
  final String etkinlikAdi;
  final String kategori;
  final DateTime tarih;
  final bool katildiMi;
  final String aciklama;
  final DateTime? girisZamani;
  final DateTime? cikisZamani;

  // Görünüm yardımcı alanları
  final String ogrenciAdi;
  final String ogrenciNo;
  final String bolum;
  final String sinif;

  EtkinlikKatilim({
    required this.id,
    required this.ogrenciId,
    required this.etkinlikAdi,
    required this.kategori,
    required this.tarih,
    required this.katildiMi,
    required this.aciklama,
    this.girisZamani,
    this.cikisZamani,
    this.ogrenciAdi = '',
    this.ogrenciNo = '',
    this.bolum = '',
    this.sinif = '',
  });

  bool get isCompleted => katildiMi || (girisZamani != null && cikisZamani != null);
  bool get isInProgress => !isCompleted && girisZamani != null && cikisZamani == null;

  String get durumSummary {
    if (isCompleted) return 'Katıldı (Tamamlandı)';
    if (isInProgress) return 'Etkinlikte (Giriş Yapıldı)';
    return 'Katılmadı';
  }

  factory EtkinlikKatilim.fromJson(
    Map<String, dynamic> json, {
    Ogrenci? parent,
  }) {
    return EtkinlikKatilim(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ogrenciId: (json['ogrenci_id'] as num?)?.toInt() ?? parent?.id ?? 0,
      etkinlikAdi: json['etkinlik_adi'] as String? ?? '',
      kategori: json['kategori'] as String? ?? '',
      tarih: DateTime.tryParse(json['tarih']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      katildiMi: json['katildi_mi'] as bool? ?? false,
      aciklama: json['aciklama'] as String? ?? '',
      girisZamani: json['giris_zamani'] != null
          ? DateTime.tryParse(json['giris_zamani'].toString())?.toLocal()
          : null,
      cikisZamani: json['cikis_zamani'] != null
          ? DateTime.tryParse(json['cikis_zamani'].toString())?.toLocal()
          : null,
      ogrenciAdi: parent?.fullName ?? '',
      ogrenciNo: parent?.ogrenciNo ?? '',
      bolum: parent?.bolum ?? '',
      sinif: parent?.sinif ?? '',
    );
  }
}

class OdevDurumu {
  final int id;
  final int ogrenciId;
  final String dersAdi;
  final String odevBasligi;
  final DateTime sonTeslimTarihi;
  final String durum;
  final String teslimDosyaVeyaLink;
  final DateTime? teslimTarihi;
  final String ogretmenNotu;

  // Görünüm yardımcı alanları
  final String ogrenciAdi;
  final String ogrenciNo;
  final String bolum;
  final String sinif;

  OdevDurumu({
    required this.id,
    required this.ogrenciId,
    required this.dersAdi,
    required this.odevBasligi,
    required this.sonTeslimTarihi,
    required this.durum,
    required this.teslimDosyaVeyaLink,
    this.teslimTarihi,
    required this.ogretmenNotu,
    this.ogrenciAdi = '',
    this.ogrenciNo = '',
    this.bolum = '',
    this.sinif = '',
  });

  bool get teslimEdildiMi =>
      durum == 'Yapıldı' ||
      durum == 'İncelemede' ||
      teslimDosyaVeyaLink.trim().isNotEmpty;

  factory OdevDurumu.fromJson(
    Map<String, dynamic> json, {
    Ogrenci? parent,
  }) {
    return OdevDurumu(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ogrenciId: (json['ogrenci_id'] as num?)?.toInt() ?? parent?.id ?? 0,
      dersAdi: json['ders_adi'] as String? ?? '',
      odevBasligi: json['odev_basligi'] as String? ?? '',
      sonTeslimTarihi:
          DateTime.tryParse(json['son_teslim_tarihi']?.toString() ?? '')
                  ?.toLocal() ??
              DateTime.now(),
      durum: json['durum'] as String? ?? 'Yapılmadı',
      teslimDosyaVeyaLink: json['teslim_dosya_veya_link'] as String? ?? '',
      teslimTarihi: json['teslim_tarihi'] != null
          ? DateTime.tryParse(json['teslim_tarihi'].toString())?.toLocal()
          : null,
      ogretmenNotu: json['ogretmen_notu'] as String? ?? '',
      ogrenciAdi: parent?.fullName ?? '',
      ogrenciNo: parent?.ogrenciNo ?? '',
      bolum: parent?.bolum ?? '',
      sinif: parent?.sinif ?? '',
    );
  }
}

class Ogrenci {
  final int id;
  final String ogrenciNo;
  final String ad;
  final String soyad;
  final String bolum;
  final String sinif;
  final List<EtkinlikKatilim> etkinlikler;
  final List<OdevDurumu> odevler;

  Ogrenci({
    required this.id,
    required this.ogrenciNo,
    required this.ad,
    required this.soyad,
    required this.bolum,
    required this.sinif,
    this.etkinlikler = const [],
    this.odevler = const [],
  });

  String get fullName => '$ad $soyad'.trim();

  factory Ogrenci.fromJson(Map<String, dynamic> json) {
    final base = Ogrenci(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ogrenciNo: json['ogrenci_no'] as String? ?? '',
      ad: json['ad'] as String? ?? '',
      soyad: json['soyad'] as String? ?? '',
      bolum: json['bolum'] as String? ?? '',
      sinif: json['sinif'] as String? ?? '1. Sınıf',
    );

    final rawEvents = json['etkinlik_katilimlari'] as List<dynamic>? ?? [];
    final rawOdevler = json['odev_durumlari'] as List<dynamic>? ?? [];

    return Ogrenci(
      id: base.id,
      ogrenciNo: base.ogrenciNo,
      ad: base.ad,
      soyad: base.soyad,
      bolum: base.bolum,
      sinif: base.sinif,
      etkinlikler: rawEvents
          .map((e) =>
              EtkinlikKatilim.fromJson(e as Map<String, dynamic>, parent: base))
          .toList(),
      odevler: rawOdevler
          .map((o) =>
              OdevDurumu.fromJson(o as Map<String, dynamic>, parent: base))
          .toList(),
    );
  }
}
