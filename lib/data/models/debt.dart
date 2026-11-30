enum DebtType {
  piutang('PIUTANG', 'Piutang Pelanggan'),
  utang('UTANG', 'Utang Supplier');

  const DebtType(this.code, this.label);

  final String code;
  final String label;

  static DebtType fromCode(String code) {
    return DebtType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => DebtType.piutang,
    );
  }
}

enum DebtStatus {
  belumLunas('BELUM_LUNAS', 'Belum Lunas'),
  cicil('CICIL', 'Cicil'),
  lunas('LUNAS', 'Lunas');

  const DebtStatus(this.code, this.label);

  final String code;
  final String label;

  static DebtStatus fromCode(String code) {
    return DebtStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => DebtStatus.belumLunas,
    );
  }
}

enum DueUrgency {
  aman('Aman'),
  hariIni('Jatuh Tempo Hari Ini'),
  lewatTempo('Lewat Tempo'),
  tanpaTempo('Tanpa Jatuh Tempo'),
  lunas('Lunas');

  const DueUrgency(this.label);

  final String label;
}

class Debt {
  const Debt({
    required this.id,
    required this.businessId,
    required this.contactId,
    required this.jenis,
    required this.nominalPokok,
    this.nominalTerbayar = 0,
    required this.tanggalMulai,
    this.tanggalJatuhTempo,
    required this.status,
    this.receiptId,
    this.catatan = '',
    this.isVoid = false,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String contactId;
  final DebtType jenis;
  final int nominalPokok;
  final int nominalTerbayar;
  final String tanggalMulai;
  final String? tanggalJatuhTempo;
  final DebtStatus status;
  final String? receiptId;
  final String catatan;
  final bool isVoid;
  final String createdAt;

  int get sisaKasbon => (nominalPokok - nominalTerbayar).clamp(0, nominalPokok);

  DueUrgency urgencyForDate(String todayYmd) {
    if (status == DebtStatus.lunas || sisaKasbon == 0) {
      return DueUrgency.lunas;
    }
    final due = tanggalJatuhTempo;
    if (due == null || due.isEmpty) {
      return DueUrgency.tanpaTempo;
    }
    final cmp = due.compareTo(todayYmd);
    if (cmp < 0) return DueUrgency.lewatTempo;
    if (cmp == 0) return DueUrgency.hariIni;
    return DueUrgency.aman;
  }

  factory Debt.fromMap(Map<String, Object?> map) {
    return Debt(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      contactId: map['contact_id'] as String,
      jenis: DebtType.fromCode(map['jenis'] as String),
      nominalPokok: (map['nominal_pokok'] as int?) ?? 0,
      nominalTerbayar: (map['nominal_terbayar'] as int?) ?? 0,
      tanggalMulai: map['tanggal_mulai'] as String,
      tanggalJatuhTempo: map['tanggal_jatuh_tempo'] as String?,
      status: DebtStatus.fromCode(map['status'] as String),
      receiptId: map['receipt_id'] as String?,
      catatan: (map['catatan'] as String?) ?? '',
      isVoid: ((map['is_void'] as int?) ?? 0) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'contact_id': contactId,
      'jenis': jenis.code,
      'nominal_pokok': nominalPokok,
      'nominal_terbayar': nominalTerbayar,
      'tanggal_mulai': tanggalMulai,
      'tanggal_jatuh_tempo': tanggalJatuhTempo,
      'status': status.code,
      'receipt_id': receiptId,
      'catatan': catatan,
      'is_void': isVoid ? 1 : 0,
      'created_at': createdAt,
    };
  }
}

class DebtWithContact {
  const DebtWithContact({
    required this.debt,
    required this.contactName,
    this.contactWa = '',
    this.contactIsActive = true,
  });

  final Debt debt;
  final String contactName;
  final String contactWa;
  final bool contactIsActive;
}

class DebtPayment {
  const DebtPayment({
    required this.id,
    required this.debtId,
    required this.transactionId,
    required this.walletId,
    required this.walletName,
    required this.nominal,
    required this.tanggalLokal,
    this.catatan = '',
    required this.createdAt,
  });

  final String id;
  final String debtId;
  final String transactionId;
  final String walletId;
  final String walletName;
  final int nominal;
  final String tanggalLokal;
  final String catatan;
  final String createdAt;

  factory DebtPayment.fromMap(Map<String, Object?> map) {
    return DebtPayment(
      id: map['id'] as String,
      debtId: map['debt_id'] as String,
      transactionId: map['transaction_id'] as String,
      walletId: map['wallet_id'] as String,
      walletName: (map['wallet_name'] as String?) ?? 'Dompet',
      nominal: (map['nominal'] as int?) ?? 0,
      tanggalLokal: map['tanggal_lokal'] as String,
      catatan: (map['catatan'] as String?) ?? '',
      createdAt: map['created_at'] as String,
    );
  }
}

class DebtSummary {
  const DebtSummary({
    this.totalPiutangAktif = 0,
    this.totalUtangAktif = 0,
    this.countPiutangAktif = 0,
    this.countUtangAktif = 0,
    this.countJatuhTempo = 0,
  });

  final int totalPiutangAktif;
  final int totalUtangAktif;
  final int countPiutangAktif;
  final int countUtangAktif;
  final int countJatuhTempo;
}
