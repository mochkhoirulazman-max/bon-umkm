import '../database/app_database.dart';
import '../models/receipt.dart';

class ReceiptQueries {
  const ReceiptQueries(this._appDb);

  final AppDatabase _appDb;

  Future<ReceiptWithItems?> getReceiptWithItems(String receiptId) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        r.*,
        c.nama AS contact_name,
        c.no_wa AS contact_wa,
        w.nama AS wallet_name
      FROM receipts r
      LEFT JOIN contacts c ON c.id = r.contact_id
      LEFT JOIN wallets w ON w.id = r.wallet_id
      WHERE r.id = ?
      LIMIT 1
      ''',
      <Object>[receiptId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final itemRows = await db.query(
      'receipt_items',
      where: 'receipt_id = ?',
      whereArgs: <Object>[receiptId],
    );
    return ReceiptWithItems(
      receipt: Receipt.fromMap(row),
      items: itemRows.map(ReceiptItem.fromMap).toList(),
      contactName: row['contact_name'] as String?,
      contactWa: row['contact_wa'] as String?,
      walletName: row['wallet_name'] as String?,
    );
  }

  Future<List<ReceiptWithItems>> getReceipts(
    String businessId, {
    String? searchQuery,
    int limit = 80,
  }) async {
    final db = await _appDb.database;
    final where = <String>['r.business_id = ?'];
    final args = <Object>[businessId];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final like = '%${searchQuery.trim().toLowerCase()}%';
      where.add(
        "(LOWER(r.nomor_bon) LIKE ? OR LOWER(COALESCE(c.nama, '')) LIKE ? "
        'OR LOWER(r.catatan) LIKE ?)',
      );
      args.add(like);
      args.add(like);
      args.add(like);
    }
    args.add(limit);

    final rows = await db.rawQuery(
      '''
      SELECT
        r.*,
        c.nama AS contact_name,
        c.no_wa AS contact_wa,
        w.nama AS wallet_name
      FROM receipts r
      LEFT JOIN contacts c ON c.id = r.contact_id
      LEFT JOIN wallets w ON w.id = r.wallet_id
      WHERE ${where.join(' AND ')}
      ORDER BY r.created_at DESC
      LIMIT ?
      ''',
      args,
    );
    if (rows.isEmpty) return <ReceiptWithItems>[];

    final ids = rows.map((r) => r['id'] as String).toList();
    final placeholders = List<String>.filled(ids.length, '?').join(',');
    final allItemRows = await db.rawQuery(
      'SELECT * FROM receipt_items WHERE receipt_id IN ($placeholders)',
      ids,
    );
    final itemsByReceipt = <String, List<ReceiptItem>>{};
    for (final ir in allItemRows) {
      final item = ReceiptItem.fromMap(ir);
      itemsByReceipt
          .putIfAbsent(item.receiptId, () => <ReceiptItem>[])
          .add(item);
    }

    return rows.map((row) {
      final receipt = Receipt.fromMap(row);
      return ReceiptWithItems(
        receipt: receipt,
        items: itemsByReceipt[receipt.id] ?? const <ReceiptItem>[],
        contactName: row['contact_name'] as String?,
        contactWa: row['contact_wa'] as String?,
        walletName: row['wallet_name'] as String?,
      );
    }).toList();
  }
}
