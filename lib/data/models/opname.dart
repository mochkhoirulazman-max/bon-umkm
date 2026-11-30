import 'dart:convert';

class CashOpname {
  const CashOpname({
    required this.id,
    required this.businessId,
    required this.walletId,
    required this.tanggalLokal,
    required this.saldoSistem,
    required this.saldoFisik,
    required this.selisih,
    required this.rincianPecahan,
    this.adjustmentTxId,
    this.catatan = '',
    this.operatorNama = 'Pemilik',
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String walletId;
  final String tanggalLokal;
  final int saldoSistem;
  final int saldoFisik;
  final int selisih;
  final Map<int, int> rincianPecahan;
  final String? adjustmentTxId;
  final String catatan;
  final String operatorNama;
  final String createdAt;

  factory CashOpname.fromMap(Map<String, Object?> map) {
    final rawJson = (map['rincian_pecahan_json'] as String?) ?? '{}';
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final counts = <int, int>{};
    for (final entry in decoded.entries) {
      final denom = int.tryParse(entry.key);
      final count = (entry.value as num?)?.toInt();
      if (denom != null && count != null) {
        counts[denom] = count;
      }
    }
    return CashOpname(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      walletId: map['wallet_id'] as String,
      tanggalLokal: map['tanggal_lokal'] as String,
      saldoSistem: (map['saldo_sistem'] as int?) ?? 0,
      saldoFisik: (map['saldo_fisik'] as int?) ?? 0,
      selisih: (map['selisih'] as int?) ?? 0,
      rincianPecahan: counts,
      adjustmentTxId: map['adjustment_tx_id'] as String?,
      catatan: (map['catatan'] as String?) ?? '',
      operatorNama: (map['operator_nama'] as String?) ?? 'Pemilik',
      createdAt: map['created_at'] as String,
    );
  }
}

enum RecurringFrequency {
  harian('HARIAN', 'Harian'),
  mingguan('MINGGUAN', 'Mingguan'),
  bulanan('BULANAN', 'Bulanan'),
  tahunan('TAHUNAN', 'Tahunan');

  const RecurringFrequency(this.code, this.label);

  final String code;
  final String label;

  static RecurringFrequency fromCode(String code) {
    return RecurringFrequency.values.firstWhere(
      (e) => e.code == code,
      orElse: () => RecurringFrequency.bulanan,
    );
  }
}

class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.businessId,
    required this.walletId,
    this.categoryId,
    required this.judul,
    required this.tipe,
    required this.nominal,
    required this.frekuensi,
    required this.tanggalBerikutnya,
    this.catatan = '',
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String walletId;
  final String? categoryId;
  final String judul;
  final String tipe;
  final int nominal;
  final RecurringFrequency frekuensi;
  final String tanggalBerikutnya;
  final String catatan;
  final bool isActive;
  final String createdAt;

  factory RecurringRule.fromMap(Map<String, Object?> map) {
    return RecurringRule(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      walletId: map['wallet_id'] as String,
      categoryId: map['category_id'] as String?,
      judul: map['judul'] as String,
      tipe: map['tipe'] as String,
      nominal: (map['nominal'] as int?) ?? 0,
      frekuensi: RecurringFrequency.fromCode(map['frekuensi'] as String),
      tanggalBerikutnya: map['tanggal_berikutnya'] as String,
      catatan: (map['catatan'] as String?) ?? '',
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'wallet_id': walletId,
      'category_id': categoryId,
      'judul': judul,
      'tipe': tipe,
      'nominal': nominal,
      'frekuensi': frekuensi.code,
      'tanggal_berikutnya': tanggalBerikutnya,
      'catatan': catatan,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }
}
