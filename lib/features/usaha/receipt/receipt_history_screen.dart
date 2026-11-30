import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/receipt.dart';
import '../../../providers/product_receipt_provider.dart';
import 'receipt_builder_screen.dart';
import 'receipt_preview_screen.dart';

class ReceiptHistoryScreen extends StatefulWidget {
  const ReceiptHistoryScreen({super.key});

  @override
  State<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends State<ReceiptHistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final receipts =
        context.select<ProductReceiptProvider, List<ReceiptWithItems>>(
      (p) => p.receipts,
    );
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Nota Digital (BON)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ReceiptBuilderScreen(),
            ),
          );
        },
        backgroundColor: BonColors.emeraldStart,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Buat Nota'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                context.read<ProductReceiptProvider>().setReceiptSearch(v);
              },
              decoration: const InputDecoration(
                hintText: 'Cari nomor BON atau nama pelanggan...',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: receipts.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada nota digital yang dibuat.',
                      style: TextStyle(color: textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: receipts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = receipts[index];
                      final r = item.receipt;
                      final badgeColor = r.isVoid
                          ? BonColors.expense
                          : (r.statusBayar == ReceiptPaymentStatus.lunas
                              ? BonColors.income
                              : BonColors.receivable);
                      final dateStr = r.createdAt.length >= 10
                          ? DateHelper.formatShortDate(
                              r.createdAt.substring(0, 10),
                            )
                          : r.createdAt;
                      return BonCard(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReceiptPreviewScreen(data: item),
                            ),
                          );
                        },
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    r.nomorBon,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${item.contactName ?? 'Pelanggan Umum'} • $dateStr • '
                                    '${item.items.length} item',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Text(
                                  CurrencyFormatter.formatRp(r.totalAkhir),
                                  style: BonTheme.moneyStyle(
                                    const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    r.isVoid ? 'VOID' : r.statusBayar.label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
