import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class BalanceSheetTab extends StatelessWidget {
  const BalanceSheetTab({
    super.key,
    required this.report,
    required this.hideBalance,
  });

  final BalanceSheetReport report;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final equityColor =
        report.kekayaanBersih >= 0 ? BonColors.emeraldStart : BonColors.expense;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BonCard(
          color: equityColor.withValues(alpha: 0.09),
          borderColor: equityColor.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Kekayaan Bersih Usaha (Aset - Kewajiban)',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyFormatter.formatRp(
                    report.kekayaanBersih,
                    hide: hideBalance,
                  ),
                  style: BonTheme.moneyStyle(
                    TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: equityColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Aset Usaha',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _BsRow('Kas Tunai', report.kasTunai, hideBalance),
              const Divider(height: 14),
              _BsRow('Saldo Rekening Bank', report.saldoBank, hideBalance),
              const Divider(height: 14),
              _BsRow('QRIS / E-Wallet', report.saldoEwallet, hideBalance),
              const Divider(height: 14),
              _BsRow(
                'Piutang Pelanggan (Kasbon)',
                report.totalPiutang,
                hideBalance,
                color: BonColors.receivable,
              ),
              const Divider(height: 14),
              _BsRow(
                'Nilai Stok Produk (HPP)',
                report.nilaiStokHpp,
                hideBalance,
                color: BonColors.bankQris,
              ),
              const Divider(height: 14),
              _BsRow(
                'Total Aset Usaha',
                report.totalAset,
                hideBalance,
                bold: true,
                color: BonColors.emeraldStart,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Kewajiban Usaha',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _BsRow(
                'Utang Supplier / Pinjaman',
                report.totalUtang,
                hideBalance,
                color: BonColors.payable,
              ),
              const Divider(height: 14),
              _BsRow(
                'Kekayaan Bersih Usaha',
                report.kekayaanBersih,
                hideBalance,
                bold: true,
                color: equityColor,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BsRow extends StatelessWidget {
  const _BsRow(
    this.label,
    this.amount,
    this.hide, {
    this.bold = false,
    this.color,
  });

  final String label;
  final int amount;
  final bool hide;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
        Text(
          CurrencyFormatter.formatRp(amount, hide: hide),
          style: BonTheme.moneyStyle(
            TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
