enum ReceiptPaymentStatus {
  lunas('LUNAS', 'LUNAS'),
  dp('DP', 'DP'),
  kasbon('KASBON', 'KASBON');

  const ReceiptPaymentStatus(this.code, this.label);

  final String code;
  final String label;

  static ReceiptPaymentStatus fromCode(String code) {
    return ReceiptPaymentStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => ReceiptPaymentStatus.lunas,
    );
  }
}

class Receipt {
  const Receipt({
    required this.id,
    required this.nomorBon,
    required this.businessId,
    this.contactId,
    this.walletId,
    required this.subtotal,
    this.diskon = 0,
    this.ongkir = 0,
    this.pajak = 0,
    required this.totalAkhir,
    this.dibayar = 0,
    required this.statusBayar,
    this.catatan = '',
    this.footerNote = '',
    this.stockDeducted = true,
    this.isVoid = false,
    required this.createdAt,
  });

  final String id;
  final String nomorBon;
  final String businessId;
  final String? contactId;
  final String? walletId;
  final int subtotal;
  final int diskon;
  final int ongkir;
  final int pajak;
  final int totalAkhir;
  final int dibayar;
  final ReceiptPaymentStatus statusBayar;
  final String catatan;
  final String footerNote;
  final bool stockDeducted;
  final bool isVoid;
  final String createdAt;

  int get sisaTagihan => (totalAkhir - dibayar).clamp(0, totalAkhir);

  factory Receipt.fromMap(Map<String, Object?> map) {
    return Receipt(
      id: map['id'] as String,
      nomorBon: map['nomor_bon'] as String,
      businessId: map['business_id'] as String,
      contactId: map['contact_id'] as String?,
      walletId: map['wallet_id'] as String?,
      subtotal: (map['subtotal'] as int?) ?? 0,
      diskon: (map['diskon'] as int?) ?? 0,
      ongkir: (map['ongkir'] as int?) ?? 0,
      pajak: (map['pajak'] as int?) ?? 0,
      totalAkhir: (map['total_akhir'] as int?) ?? 0,
      dibayar: (map['dibayar'] as int?) ?? 0,
      statusBayar: ReceiptPaymentStatus.fromCode(
        (map['status_bayar'] as String?) ?? 'LUNAS',
      ),
      catatan: (map['catatan'] as String?) ?? '',
      footerNote: (map['footer_note'] as String?) ?? '',
      stockDeducted: ((map['stock_deducted'] as int?) ?? 1) == 1,
      isVoid: ((map['is_void'] as int?) ?? 0) == 1,
      createdAt: map['created_at'] as String,
    );
  }
}

class ReceiptItem {
  const ReceiptItem({
    required this.id,
    required this.receiptId,
    this.productId,
    required this.namaItem,
    required this.qty,
    required this.hargaSatuan,
    this.diskonItem = 0,
    this.hppSatuan = 0,
  });

  final String id;
  final String receiptId;
  final String? productId;
  final String namaItem;
  final int qty;
  final int hargaSatuan;
  final int diskonItem;
  final int hppSatuan;

  int get lineTotal => ((qty * hargaSatuan) - diskonItem).clamp(0, 1 << 60);

  factory ReceiptItem.fromMap(Map<String, Object?> map) {
    return ReceiptItem(
      id: map['id'] as String,
      receiptId: map['receipt_id'] as String,
      productId: map['product_id'] as String?,
      namaItem: map['nama_item'] as String,
      qty: (map['qty'] as int?) ?? 1,
      hargaSatuan: (map['harga_satuan'] as int?) ?? 0,
      diskonItem: (map['diskon_item'] as int?) ?? 0,
      hppSatuan: (map['hpp_satuan'] as int?) ?? 0,
    );
  }
}

class ReceiptItemDraft {
  const ReceiptItemDraft({
    this.productId,
    required this.namaItem,
    required this.qty,
    required this.hargaSatuan,
    this.diskonItem = 0,
    this.hppSatuan = 0,
    this.satuan = 'pcs',
  });

  final String? productId;
  final String namaItem;
  final int qty;
  final int hargaSatuan;
  final int diskonItem;
  final int hppSatuan;
  final String satuan;

  int get lineTotal => ((qty * hargaSatuan) - diskonItem).clamp(0, 1 << 60);
}

class ReceiptWithItems {
  const ReceiptWithItems({
    required this.receipt,
    required this.items,
    this.contactName,
    this.contactWa,
    this.walletName,
  });

  final Receipt receipt;
  final List<ReceiptItem> items;
  final String? contactName;
  final String? contactWa;
  final String? walletName;
}
