import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/models/debt.dart';

class KasbonShareCard extends StatelessWidget {
  const KasbonShareCard({
    super.key,
    required this.boundaryKey,
    required this.businessName,
    required this.item,
    required this.payments,
  });

  final GlobalKey boundaryKey;
  final String businessName;
  final DebtWithContact item;
  final List<DebtPayment> payments;

  @override
  Widget build(BuildContext context) {
    final debt = item.debt;
    final isPiutang = debt.jenis == DebtType.piutang;

    return RepaintBoundary(
      key: boundaryKey,
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BonColors.borderLight, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: BonColors.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        businessName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BonColors.textPrimaryLight,
                        ),
                      ),
                      Text(
                        isPiutang ? 'Kartu Rincian Kasbon' : 'Kartu Rincian Utang',
                        style: const TextStyle(
                          fontSize: 11,
                          color: BonColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (debt.status == DebtStatus.lunas
                            ? BonColors.income
                            : BonColors.receivable)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    debt.status.label.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: debt.status == DebtStatus.lunas
                          ? BonColors.income
                          : BonColors.receivable,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22, color: BonColors.borderLight),
            _line('Nama', item.contactName),
            _line('Tanggal Mulai', DateHelper.formatShortDate(debt.tanggalMulai)),
            if (debt.tanggalJatuhTempo != null &&
                debt.tanggalJatuhTempo!.isNotEmpty)
              _line(
                'Jatuh Tempo',
                DateHelper.formatShortDate(debt.tanggalJatuhTempo!),
              ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BonColors.canvasLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: <Widget>[
                  _moneyLine('Nominal Pokok', debt.nominalPokok),
                  _moneyLine('Sudah Dibayar', debt.nominalTerbayar),
                  const Divider(height: 14, color: BonColors.borderLight),
                  _moneyLine(
                    'Sisa Tagihan',
                    debt.sisaKasbon,
                    bold: true,
                    color: BonColors.emeraldStart,
                  ),
                ],
              ),
            ),
            if (payments.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              const Text(
                'Riwayat Cicilan:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: BonColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 4),
              ...payments.take(4).map((p) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        DateHelper.formatShortDate(p.tanggalLokal),
                        style: const TextStyle(
                          fontSize: 11,
                          color: BonColors.textSecondaryLight,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatRp(p.nominal),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: BonColors.textPrimaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Dicatat rapi dengan Aplikasi BON',
                style: TextStyle(
                  fontSize: 10,
                  color: BonColors.textSecondaryLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: BonColors.textSecondaryLight,
            ),
          ),
          Text(
            val,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: BonColors.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyLine(
    String label,
    int amount, {
    bool bold = false,
    Color color = BonColors.textPrimaryLight,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13 : 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: BonColors.textPrimaryLight,
            ),
          ),
          Text(
            CurrencyFormatter.formatRp(amount),
            style: BonTheme.moneyStyle(
              TextStyle(
                fontSize: bold ? 14 : 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
