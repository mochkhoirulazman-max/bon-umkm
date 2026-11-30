import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class CashflowTab extends StatelessWidget {
  const CashflowTab({
    super.key,
    required this.report,
    required this.hideBalance,
  });

  final CashflowReport report;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BonCard(
          color: BonColors.bankQris.withValues(alpha: 0.08),
          borderColor: BonColors.bankQris.withValues(alpha: 0.28),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Saldo Awal Periode',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.formatRp(
                          report.saldoAwalPeriode,
                          hide: hideBalance,
                        ),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      'Saldo Akhir Seluruh Dompet',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.formatRp(
                          report.saldoAkhirPeriode,
                          hide: hideBalance,
                        ),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: BonColors.emeraldStart,
                          ),
                        ),
                      ),
                    ),
                  ],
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
                '1. Arus Kas Operasional',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _CfRow(
                label: 'Kas Masuk (Penjualan / Pelunasan)',
                amount: report.operasionalMasuk,
                hide: hideBalance,
                color: BonColors.income,
              ),
              const Divider(height: 14),
              _CfRow(
                label: 'Kas Keluar (Kulakan & Beban)',
                amount: -report.operasionalKeluar,
                hide: hideBalance,
                color: BonColors.expense,
              ),
              const Divider(height: 14),
              _CfRow(
                label: 'Arus Kas Bersih Operasional',
                amount: report.arusKasOperasional,
                hide: hideBalance,
                bold: true,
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
                '2. Arus Kas Modal & Pribadi (Non-Laba)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _CfRow(
                label: 'Suntik Modal Pemilik',
                amount: report.suntikModal,
                hide: hideBalance,
                color: BonColors.modal,
              ),
              const Divider(height: 14),
              _CfRow(
                label: 'Ambil Uang Pribadi (Prive)',
                amount: -report.privePemilik,
                hide: hideBalance,
                color: BonColors.prive,
              ),
              if (report.biayaAdminTransfer > 0) ...<Widget>[
                const Divider(height: 14),
                _CfRow(
                  label: 'Biaya Admin Pindah Dompet',
                  amount: -report.biayaAdminTransfer,
                  hide: hideBalance,
                  color: BonColors.expense,
                ),
              ],
              const Divider(height: 14),
              _CfRow(
                label: 'Perubahan Kas Bersih Periode',
                amount: report.perubahanKasBersih,
                hide: hideBalance,
                bold: true,
                color: report.perubahanKasBersih >= 0
                    ? BonColors.income
                    : BonColors.expense,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CfRow extends StatelessWidget {
  const _CfRow({
    required this.label,
    required this.amount,
    required this.hide,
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
