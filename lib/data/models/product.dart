class Product {
  const Product({
    required this.id,
    required this.businessId,
    required this.nama,
    this.skuBarcode,
    this.kategoriProduk = 'Umum',
    this.satuan = 'pcs',
    this.hargaBeliHpp = 0,
    this.hargaJual = 0,
    this.stokSaatIni = 0,
    this.stokMinimum = 5,
    this.fotoPath,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String nama;
  final String? skuBarcode;
  final String kategoriProduk;
  final String satuan;
  final int hargaBeliHpp;
  final int hargaJual;
  final int stokSaatIni;
  final int stokMinimum;
  final String? fotoPath;
  final bool isActive;
  final String createdAt;

  int get marginRp => hargaJual - hargaBeliHpp;

  double get marginPercent {
    if (hargaJual <= 0) return 0;
    return ((hargaJual - hargaBeliHpp) / hargaJual) * 100;
  }

  bool get isOutOfStock => stokSaatIni <= 0;
  bool get isLowStock => stokSaatIni <= stokMinimum;

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      nama: map['nama'] as String,
      skuBarcode: map['sku_barcode'] as String?,
      kategoriProduk: (map['kategori_produk'] as String?) ?? 'Umum',
      satuan: (map['satuan'] as String?) ?? 'pcs',
      hargaBeliHpp: (map['harga_beli_hpp'] as int?) ?? 0,
      hargaJual: (map['harga_jual'] as int?) ?? 0,
      stokSaatIni: (map['stok_saat_ini'] as int?) ?? 0,
      stokMinimum: (map['stok_minimum'] as int?) ?? 5,
      fotoPath: map['foto_path'] as String?,
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'nama': nama,
      'sku_barcode': skuBarcode,
      'kategori_produk': kategoriProduk,
      'satuan': satuan,
      'harga_beli_hpp': hargaBeliHpp,
      'harga_jual': hargaJual,
      'stok_saat_ini': stokSaatIni,
      'stok_minimum': stokMinimum,
      'foto_path': fotoPath,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }
}
