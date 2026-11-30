class CategorySeed {
  const CategorySeed({
    required this.nama,
    required this.tipe,
    required this.kelompokAkuntansi,
    required this.iconCode,
    required this.colorHex,
  });

  final String nama;
  final String tipe;
  final String kelompokAkuntansi;
  final int iconCode;
  final String colorHex;
}

class AppConstants {
  AppConstants._();

  static const String appName = 'BON';
  static const String appVersion = '1.0.0';
  static const String developerFooter =
      'Pengembang: Moch Khoirul Azman • BON v1.0 • '
      'Dibuat untuk memudahkan pembukuan & kemajuan UMKM Indonesia';

  static const List<int> opnameDenominations = <int>[
    100000,
    50000,
    20000,
    10000,
    5000,
    2000,
    1000,
    500,
  ];

  static const List<int> quickChipAmounts = <int>[
    5000,
    10000,
    20000,
    50000,
    100000,
  ];

  static const String defaultOperatorName = 'Pemilik';

  static const List<CategorySeed> commonNonOperatingCategories = <CategorySeed>[
    CategorySeed(
      nama: 'Ambil Pribadi (Prive)',
      tipe: 'PRIVE',
      kelompokAkuntansi: 'PRIVE',
      iconCode: 0xe491,
      colorHex: '#8B5CF6',
    ),
    CategorySeed(
      nama: 'Suntik Modal Pemilik',
      tipe: 'MODAL',
      kelompokAkuntansi: 'MODAL',
      iconCode: 0xe047,
      colorHex: '#0D9488',
    ),
    CategorySeed(
      nama: 'Penyesuaian Opname (+)',
      tipe: 'MASUK',
      kelompokAkuntansi: 'LAINNYA',
      iconCode: 0xe0c8,
      colorHex: '#10B981',
    ),
    CategorySeed(
      nama: 'Penyesuaian Opname (-)',
      tipe: 'KELUAR',
      kelompokAkuntansi: 'OPERASIONAL',
      iconCode: 0xe0c8,
      colorHex: '#F43F5E',
    ),
  ];

  static List<CategorySeed> categoriesForBusinessType(String jenisUsaha) {
    final List<CategorySeed> specific;
    switch (jenisUsaha) {
      case 'KULINER_PKL':
        specific = const <CategorySeed>[
          CategorySeed(
            nama: 'Penjualan Makanan/Minuman',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe532,
            colorHex: '#10B981',
          ),
          CategorySeed(
            nama: 'Order Aplikasi (GoFood/Grab)',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe1d7,
            colorHex: '#0EA5E9',
          ),
          CategorySeed(
            nama: 'Belanja Bahan Baku Pasar',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'HPP',
            iconCode: 0xe59c,
            colorHex: '#F43F5E',
          ),
          CategorySeed(
            nama: 'Kemasan & Gas LPG',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'HPP',
            iconCode: 0xe381,
            colorHex: '#FB7185',
          ),
          CategorySeed(
            nama: 'Sewa Lapak & Listrik',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe318,
            colorHex: '#F59E0B',
          ),
          CategorySeed(
            nama: 'Upah Karyawan',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe491,
            colorHex: '#6366F1',
          ),
        ];
      case 'RUMAHAN_ONLINE':
        specific = const <CategorySeed>[
          CategorySeed(
            nama: 'Penjualan Online / WA',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe59c,
            colorHex: '#10B981',
          ),
          CategorySeed(
            nama: 'Pencairan Marketplace',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe5f8,
            colorHex: '#0EA5E9',
          ),
          CategorySeed(
            nama: 'Kulakan / Bahan Produksi',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'HPP',
            iconCode: 0xe326,
            colorHex: '#F43F5E',
          ),
          CategorySeed(
            nama: 'Packing & Ongkir',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe3a6,
            colorHex: '#F59E0B',
          ),
          CategorySeed(
            nama: 'Iklan & Kuota Internet',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe6e7,
            colorHex: '#6366F1',
          ),
        ];
      case 'JASA':
        specific = const <CategorySeed>[
          CategorySeed(
            nama: 'Pendapatan Jasa',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe2db,
            colorHex: '#10B981',
          ),
          CategorySeed(
            nama: 'Biaya Panggilan / Tambahan',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe040,
            colorHex: '#0EA5E9',
          ),
          CategorySeed(
            nama: 'Sparepart / Bahan Pakai',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'HPP',
            iconCode: 0xe11a,
            colorHex: '#F43F5E',
          ),
          CategorySeed(
            nama: 'Transport & Bensin',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe1d7,
            colorHex: '#F59E0B',
          ),
          CategorySeed(
            nama: 'Listrik, Sewa & Alat',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe0e3,
            colorHex: '#6366F1',
          ),
        ];
      case 'WARUNG_TOKO':
      default:
        specific = const <CategorySeed>[
          CategorySeed(
            nama: 'Penjualan Harian',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe59c,
            colorHex: '#10B981',
          ),
          CategorySeed(
            nama: 'Penjualan QRIS / Transfer',
            tipe: 'MASUK',
            kelompokAkuntansi: 'OMZET',
            iconCode: 0xe4f7,
            colorHex: '#0EA5E9',
          ),
          CategorySeed(
            nama: 'Kulakan / Belanja Stok',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'HPP',
            iconCode: 0xe326,
            colorHex: '#F43F5E',
          ),
          CategorySeed(
            nama: 'Listrik, Air & Kebersihan',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe0e3,
            colorHex: '#F59E0B',
          ),
          CategorySeed(
            nama: 'Plastik, Sewa & Lainnya',
            tipe: 'KELUAR',
            kelompokAkuntansi: 'OPERASIONAL',
            iconCode: 0xe532,
            colorHex: '#6366F1',
          ),
        ];
    }
    return <CategorySeed>[
      ...specific,
      ...commonNonOperatingCategories,
    ];
  }
}
