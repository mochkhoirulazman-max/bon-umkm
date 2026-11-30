enum TransactionType {
  masuk('MASUK', 'Uang Masuk'),
  keluar('KELUAR', 'Uang Keluar'),
  transfer('TRANSFER', 'Pindah Dompet'),
  prive('PRIVE', 'Ambil Pribadi'),
  modal('MODAL', 'Suntik Modal');

  const TransactionType(this.code, this.label);

  final String code;
  final String label;

  static TransactionType fromCode(String code) {
    return TransactionType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => TransactionType.masuk,
    );
  }
}

enum PeriodFilter {
  hariIni('Hari Ini'),
  mingguIni('Minggu'),
  bulanIni('Bulan'),
  tahunIni('Tahun'),
  semua('Semua');

  const PeriodFilter(this.label);

  final String label;
}

class BonTransaction {
  const BonTransaction({
    required this.id,
    required this.businessId,
    required this.walletId,
    this.targetWalletId,
    this.categoryId,
    required this.tipe,
    required this.nominalBruto,
    this.biayaAdminMdr = 0,
    required this.nominalBersih,
    this.totalHpp = 0,
    required this.tanggalLokal,
    required this.waktuTransaksi,
    this.catatan = '',
    this.fotoNotaPath,
    this.operatorNama = 'Pemilik',
    this.receiptId,
    this.isVoid = false,
  });

  final String id;
  final String businessId;
  final String walletId;
  final String? targetWalletId;
  final String? categoryId;
  final TransactionType tipe;
  final int nominalBruto;
  final int biayaAdminMdr;
  final int nominalBersih;
  final int totalHpp;
  final String tanggalLokal;
  final String waktuTransaksi;
  final String catatan;
  final String? fotoNotaPath;
  final String operatorNama;
  final String? receiptId;
  final bool isVoid;

  factory BonTransaction.fromMap(Map<String, Object?> map) {
    return BonTransaction(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      walletId: map['wallet_id'] as String,
      targetWalletId: map['target_wallet_id'] as String?,
      categoryId: map['category_id'] as String?,
      tipe: TransactionType.fromCode(map['tipe'] as String),
      nominalBruto: (map['nominal_bruto'] as int?) ?? 0,
      biayaAdminMdr: (map['biaya_admin_mdr'] as int?) ?? 0,
      nominalBersih: (map['nominal_bersih'] as int?) ?? 0,
      totalHpp: (map['total_hpp'] as int?) ?? 0,
      tanggalLokal: map['tanggal_lokal'] as String,
      waktuTransaksi: map['waktu_transaksi'] as String,
      catatan: (map['catatan'] as String?) ?? '',
      fotoNotaPath: map['foto_nota_path'] as String?,
      operatorNama: (map['operator_nama'] as String?) ?? 'Pemilik',
      receiptId: map['receipt_id'] as String?,
      isVoid: ((map['is_void'] as int?) ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'wallet_id': walletId,
      'target_wallet_id': targetWalletId,
      'category_id': categoryId,
      'tipe': tipe.code,
      'nominal_bruto': nominalBruto,
      'biaya_admin_mdr': biayaAdminMdr,
      'nominal_bersih': nominalBersih,
      'total_hpp': totalHpp,
      'tanggal_lokal': tanggalLokal,
      'waktu_transaksi': waktuTransaksi,
      'catatan': catatan,
      'foto_nota_path': fotoNotaPath,
      'operator_nama': operatorNama,
      'receipt_id': receiptId,
      'is_void': isVoid ? 1 : 0,
    };
  }
}

class TransactionWithMeta {
  const TransactionWithMeta({
    required this.tx,
    required this.walletName,
    this.targetWalletName,
    this.categoryName,
    this.categoryColorHex,
    this.categoryGroup,
  });

  final BonTransaction tx;
  final String walletName;
  final String? targetWalletName;
  final String? categoryName;
  final String? categoryColorHex;
  final String? categoryGroup;
}

class PeriodSummary {
  const PeriodSummary({
    this.omzetBruto = 0,
    this.totalMdr = 0,
    this.totalHpp = 0,
    this.bebanOperasional = 0,
    this.totalPrive = 0,
    this.totalModal = 0,
    this.jumlahTransaksi = 0,
  });

  final int omzetBruto;
  final int totalMdr;
  final int totalHpp;
  final int bebanOperasional;
  final int totalPrive;
  final int totalModal;
  final int jumlahTransaksi;

  int get omzetBersih => omzetBruto - totalMdr;
  int get totalMasuk => omzetBersih;
  int get totalKeluar => totalHpp + bebanOperasional;
  int get labaKotor => omzetBersih - totalHpp;
  int get labaBersih => omzetBersih - totalHpp - bebanOperasional;
}
