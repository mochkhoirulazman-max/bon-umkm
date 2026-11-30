import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._internal([this._overrideDb]);

  static final AppDatabase instance = AppDatabase._internal();

  factory AppDatabase.forTest(Database db) => AppDatabase._internal(db);

  static const String dbName = 'bon_umkm.db';
  static const int dbVersion = 2;

  final Database? _overrideDb;
  Database? _db;

  Future<Database> get database async {
    if (_overrideDb != null) return _overrideDb;
    if (_db != null && _db!.isOpen) return _db!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, dbName);
    _db = await openDatabase(
      path,
      version: dbVersion,
      onConfigure: onConfigure,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
    return _db!;
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE receipts ADD COLUMN wallet_id TEXT');
      await db.execute(
        'ALTER TABLE receipts ADD COLUMN is_void INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE receipts ADD COLUMN stock_deducted INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        "ALTER TABLE receipts ADD COLUMN footer_note TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE businesses (
        id TEXT PRIMARY KEY,
        nama TEXT NOT NULL,
        jenis_usaha TEXT NOT NULL,
        alamat TEXT NOT NULL DEFAULT '',
        no_wa TEXT NOT NULL DEFAULT '',
        logo_path TEXT,
        target_omzet_bulanan INTEGER NOT NULL DEFAULT 0,
        tarif_pajak_persen REAL NOT NULL DEFAULT 0.5,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        nama TEXT NOT NULL,
        tipe TEXT NOT NULL,
        saldo_awal INTEGER NOT NULL DEFAULT 0,
        is_default INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_wallets_biz ON wallets(business_id)',
    );

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        nama TEXT NOT NULL,
        tipe TEXT NOT NULL,
        kelompok_akuntansi TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        color_hex TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_cat_biz_tipe ON categories(business_id, tipe)',
    );

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        wallet_id TEXT NOT NULL,
        target_wallet_id TEXT,
        category_id TEXT,
        tipe TEXT NOT NULL,
        nominal_bruto INTEGER NOT NULL,
        biaya_admin_mdr INTEGER NOT NULL DEFAULT 0,
        nominal_bersih INTEGER NOT NULL,
        total_hpp INTEGER NOT NULL DEFAULT 0,
        tanggal_lokal TEXT NOT NULL,
        waktu_transaksi TEXT NOT NULL,
        catatan TEXT NOT NULL DEFAULT '',
        foto_nota_path TEXT,
        operator_nama TEXT NOT NULL DEFAULT 'Pemilik',
        receipt_id TEXT,
        is_void INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id),
        FOREIGN KEY (target_wallet_id) REFERENCES wallets(id),
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_tx_biz_tgl '
      'ON transactions(business_id, tanggal_lokal, is_void)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_wallet ON transactions(wallet_id, is_void)',
    );

    await db.execute('''
      CREATE TABLE wallet_mutations (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        wallet_id TEXT NOT NULL,
        transaction_id TEXT,
        arah TEXT NOT NULL,
        nominal INTEGER NOT NULL,
        tanggal_lokal TEXT NOT NULL,
        keterangan TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id),
        FOREIGN KEY (transaction_id) REFERENCES transactions(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_wm_wallet_arah ON wallet_mutations(wallet_id, arah)',
    );

    await db.execute('''
      CREATE TABLE contacts (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        nama TEXT NOT NULL,
        no_wa TEXT NOT NULL DEFAULT '',
        tipe TEXT NOT NULL,
        catatan TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_contacts_biz ON contacts(business_id, tipe)',
    );

    await db.execute('''
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        contact_id TEXT NOT NULL,
        jenis TEXT NOT NULL,
        nominal_pokok INTEGER NOT NULL,
        nominal_terbayar INTEGER NOT NULL DEFAULT 0,
        tanggal_mulai TEXT NOT NULL,
        tanggal_jatuh_tempo TEXT,
        status TEXT NOT NULL,
        receipt_id TEXT,
        catatan TEXT NOT NULL DEFAULT '',
        is_void INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE,
        FOREIGN KEY (contact_id) REFERENCES contacts(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_debts_biz_status ON debts(business_id, jenis, status)',
    );

    await db.execute('''
      CREATE TABLE debt_payments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        transaction_id TEXT NOT NULL,
        wallet_id TEXT NOT NULL,
        nominal INTEGER NOT NULL,
        tanggal_lokal TEXT NOT NULL,
        catatan TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE,
        FOREIGN KEY (transaction_id) REFERENCES transactions(id),
        FOREIGN KEY (wallet_id) REFERENCES wallets(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_dp_debt ON debt_payments(debt_id)',
    );

    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        nama TEXT NOT NULL,
        sku_barcode TEXT,
        kategori_produk TEXT NOT NULL DEFAULT 'Umum',
        satuan TEXT NOT NULL DEFAULT 'pcs',
        harga_beli_hpp INTEGER NOT NULL DEFAULT 0,
        harga_jual INTEGER NOT NULL DEFAULT 0,
        stok_saat_ini INTEGER NOT NULL DEFAULT 0,
        stok_minimum INTEGER NOT NULL DEFAULT 5,
        foto_path TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_prod_biz_sku ON products(business_id, sku_barcode)',
    );

    await db.execute('''
      CREATE TABLE receipts (
        id TEXT PRIMARY KEY,
        nomor_bon TEXT NOT NULL,
        business_id TEXT NOT NULL,
        contact_id TEXT,
        wallet_id TEXT,
        subtotal INTEGER NOT NULL,
        diskon INTEGER NOT NULL DEFAULT 0,
        ongkir INTEGER NOT NULL DEFAULT 0,
        pajak INTEGER NOT NULL DEFAULT 0,
        total_akhir INTEGER NOT NULL,
        dibayar INTEGER NOT NULL DEFAULT 0,
        status_bayar TEXT NOT NULL,
        catatan TEXT NOT NULL DEFAULT '',
        footer_note TEXT NOT NULL DEFAULT '',
        stock_deducted INTEGER NOT NULL DEFAULT 1,
        is_void INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE,
        FOREIGN KEY (contact_id) REFERENCES contacts(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_receipt_biz_tgl ON receipts(business_id, created_at)',
    );

    await db.execute('''
      CREATE TABLE receipt_items (
        id TEXT PRIMARY KEY,
        receipt_id TEXT NOT NULL,
        product_id TEXT,
        nama_item TEXT NOT NULL,
        qty INTEGER NOT NULL,
        harga_satuan INTEGER NOT NULL,
        diskon_item INTEGER NOT NULL DEFAULT 0,
        hpp_satuan INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (receipt_id) REFERENCES receipts(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE cash_opnames (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        wallet_id TEXT NOT NULL,
        tanggal_lokal TEXT NOT NULL,
        saldo_sistem INTEGER NOT NULL,
        saldo_fisik INTEGER NOT NULL,
        selisih INTEGER NOT NULL,
        rincian_pecahan_json TEXT NOT NULL,
        adjustment_tx_id TEXT,
        catatan TEXT NOT NULL DEFAULT '',
        operator_nama TEXT NOT NULL DEFAULT 'Pemilik',
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_opname_biz ON cash_opnames(business_id, tanggal_lokal)',
    );

    await db.execute('''
      CREATE TABLE recurring_rules (
        id TEXT PRIMARY KEY,
        business_id TEXT NOT NULL,
        wallet_id TEXT NOT NULL,
        category_id TEXT,
        judul TEXT NOT NULL,
        tipe TEXT NOT NULL,
        nominal INTEGER NOT NULL,
        frekuensi TEXT NOT NULL,
        tanggal_berikutnya TEXT NOT NULL,
        catatan TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (business_id) REFERENCES businesses(id) ON DELETE CASCADE,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id),
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE audit_log (
        id TEXT PRIMARY KEY,
        business_id TEXT,
        prev_hash TEXT NOT NULL,
        entry_hash TEXT NOT NULL,
        action TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        operator_nama TEXT NOT NULL DEFAULT 'Pemilik',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_audit_time ON audit_log(created_at)',
    );
  }

  Future<void> close() async {
    final target = _overrideDb ?? _db;
    if (target != null && target.isOpen) {
      await target.close();
    }
    _db = null;
  }
}
