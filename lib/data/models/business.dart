enum BusinessType {
  warungToko('WARUNG_TOKO', 'Warung / Toko', 'Sembako, kelontong & retail'),
  kulinerPkl('KULINER_PKL', 'Kuliner / PKL', 'Makanan, minuman & gerobak'),
  rumahanOnline('RUMAHAN_ONLINE', 'Rumahan / Online', 'Pre-order, reseller & olshop'),
  jasa('JASA', 'Usaha Jasa', 'Servis, laundry, pangkas & bengkel');

  const BusinessType(this.code, this.label, this.subtitle);

  final String code;
  final String label;
  final String subtitle;

  static BusinessType fromCode(String code) {
    return BusinessType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => BusinessType.warungToko,
    );
  }
}

enum AccountingGroup {
  omzet('OMZET'),
  hpp('HPP'),
  operasional('OPERASIONAL'),
  prive('PRIVE'),
  modal('MODAL'),
  lainnya('LAINNYA');

  const AccountingGroup(this.code);

  final String code;

  static AccountingGroup fromCode(String code) {
    return AccountingGroup.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AccountingGroup.lainnya,
    );
  }
}

class Business {
  const Business({
    required this.id,
    required this.nama,
    required this.jenisUsaha,
    this.alamat = '',
    this.noWa = '',
    this.logoPath,
    this.targetOmzetBulanan = 0,
    this.tarifPajakPersen = 0.5,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String nama;
  final BusinessType jenisUsaha;
  final String alamat;
  final String noWa;
  final String? logoPath;
  final int targetOmzetBulanan;
  final double tarifPajakPersen;
  final bool isActive;
  final String createdAt;

  factory Business.fromMap(Map<String, Object?> map) {
    return Business(
      id: map['id'] as String,
      nama: map['nama'] as String,
      jenisUsaha: BusinessType.fromCode(map['jenis_usaha'] as String),
      alamat: (map['alamat'] as String?) ?? '',
      noWa: (map['no_wa'] as String?) ?? '',
      logoPath: map['logo_path'] as String?,
      targetOmzetBulanan: (map['target_omzet_bulanan'] as int?) ?? 0,
      tarifPajakPersen:
          ((map['tarif_pajak_persen'] as num?) ?? 0.5).toDouble(),
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'nama': nama,
      'jenis_usaha': jenisUsaha.code,
      'alamat': alamat,
      'no_wa': noWa,
      'logo_path': logoPath,
      'target_omzet_bulanan': targetOmzetBulanan,
      'tarif_pajak_persen': tarifPajakPersen,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  Business copyWith({
    String? nama,
    BusinessType? jenisUsaha,
    String? alamat,
    String? noWa,
    String? logoPath,
    int? targetOmzetBulanan,
    double? tarifPajakPersen,
    bool? isActive,
  }) {
    return Business(
      id: id,
      nama: nama ?? this.nama,
      jenisUsaha: jenisUsaha ?? this.jenisUsaha,
      alamat: alamat ?? this.alamat,
      noWa: noWa ?? this.noWa,
      logoPath: logoPath ?? this.logoPath,
      targetOmzetBulanan: targetOmzetBulanan ?? this.targetOmzetBulanan,
      tarifPajakPersen: tarifPajakPersen ?? this.tarifPajakPersen,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.businessId,
    required this.nama,
    required this.tipe,
    required this.kelompokAkuntansi,
    required this.iconCode,
    required this.colorHex,
  });

  final String id;
  final String businessId;
  final String tipe;
  final String nama;
  final AccountingGroup kelompokAkuntansi;
  final int iconCode;
  final String colorHex;

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      nama: map['nama'] as String,
      tipe: map['tipe'] as String,
      kelompokAkuntansi: AccountingGroup.fromCode(
        (map['kelompok_akuntansi'] as String?) ?? 'LAINNYA',
      ),
      iconCode: (map['icon_code'] as int?) ?? 0xe59c,
      colorHex: (map['color_hex'] as String?) ?? '#10B981',
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'nama': nama,
      'tipe': tipe,
      'kelompok_akuntansi': kelompokAkuntansi.code,
      'icon_code': iconCode,
      'color_hex': colorHex,
    };
  }
}
