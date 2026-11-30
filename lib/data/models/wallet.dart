enum WalletType {
  tunai('TUNAI', 'Tunai / Laci'),
  bank('BANK', 'Rekening Bank'),
  ewallet('EWALLET', 'QRIS / E-Wallet');

  const WalletType(this.code, this.label);

  final String code;
  final String label;

  static WalletType fromCode(String code) {
    return WalletType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => WalletType.tunai,
    );
  }
}

class Wallet {
  const Wallet({
    required this.id,
    required this.businessId,
    required this.nama,
    required this.tipe,
    this.saldoAwal = 0,
    this.isDefault = false,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String nama;
  final WalletType tipe;
  final int saldoAwal;
  final bool isDefault;
  final bool isActive;
  final String createdAt;

  factory Wallet.fromMap(Map<String, Object?> map) {
    return Wallet(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      nama: map['nama'] as String,
      tipe: WalletType.fromCode(map['tipe'] as String),
      saldoAwal: (map['saldo_awal'] as int?) ?? 0,
      isDefault: ((map['is_default'] as int?) ?? 0) == 1,
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'nama': nama,
      'tipe': tipe.code,
      'saldo_awal': saldoAwal,
      'is_default': isDefault ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }
}

class WalletWithBalance {
  const WalletWithBalance({
    required this.wallet,
    required this.saldoAkhir,
    required this.totalMutasiMasuk,
    required this.totalMutasiKeluar,
  });

  final Wallet wallet;
  final int saldoAkhir;
  final int totalMutasiMasuk;
  final int totalMutasiKeluar;

  String get id => wallet.id;
  String get nama => wallet.nama;
  WalletType get tipe => wallet.tipe;
}
