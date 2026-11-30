import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class TaxKurTab extends StatelessWidget {
  const TaxKurTab({
    super.key,
    required this.report,
    required this.hideBalance,
    required this.isExporting,
    required this.onEditTaxRate,
    required this.onExportKurPdf,
  });

  final UmkmTaxReport report;
  final bool hideBalance;
  final bool isExporting;
  final ValueChanged<double> onEditTaxRate;
  final ValueChanged<int> onExportKurPdf;

  Future<void> _showRateDialog(BuildContext context) async {
    final ctrl = TextEditingController(
      text: report.tarifPajakPersen.toString(),
    );
    final nextRate = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tarif PPh Final UMKM (%)'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: const InputDecoration(
            labelText: 'Tarif Pajak (%)',
            hintText: '0.5',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final raw = ctrl.text.trim().replaceAll(',', '.');
              final val = double.tryParse(raw);
              if (val != null && val >= 0 && val <= 50) {
                Navigator.pop<double>(ctx, val);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (nextRate != null) {
      onEditTaxRate(nextRate);
    }
  }

  Future<void> _pickKurMonths(BuildContext context) async {
    final months = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pilih Periode Berkas KUR'),
        content: const Text(
          'Paket PDF Siap Ajukan KUR berisi kop usaha, tabel stabilitas '
          'omzet bulanan, Laba Rugi, Arus Kas, Neraca, dan tanda tangan pemilik.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop<int>(ctx, 6),
            child: const Text('6 Bulan Terakhir'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop<int>(ctx, 12),
            child: const Text('12 Bulan Terakhir'),
          ),
        ],
      ),
    );
    if (months != null) {
      onExportKurPdf(months);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final isFree = report.omzetKenaPajak == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Pelacak Omzet Bebas Pajak UMKM',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showRateDialog(context),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text('Tarif ${report.tarifPajakPersen}%'),
                  ),
                ],
              ),
              Text(
                'Tahun Buku ${report.tahunBuku} • Batas WP OP Rp 500.000.000/thn',
                style: TextStyle(fontSize: 11, color: textSecondary),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: report.progressRatio,
                  minHeight: 10,
                  backgroundColor: textSecondary.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isFree ? BonColors.income : BonColors.receivable,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Akumulasi Bruto: '
                    '${CurrencyFormatter.formatRp(report.omzetBrutoTahunan, hide: hideBalance)}',
                    style: BonTheme.moneyStyle(
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${(report.progressRatio * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isFree ? BonColors.income : BonColors.receivable,
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              _TaxRow(
                label: 'Omzet Kena Pajak (> Rp 500 jt)',
                value: CurrencyFormatter.formatRp(
                  report.omzetKenaPajak,
                  hide: hideBalance,
                ),
              ),
              const SizedBox(height: 6),
              _TaxRow(
                label: 'Estimasi PPh Final (${report.tarifPajakPersen}%)',
                value: CurrencyFormatter.formatRp(
                  report.estimasiPajak,
                  hide: hideBalance,
                ),
                bold: true,
                color: isFree ? BonColors.income : BonColors.receivable,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        BonCard(
          color: BonColors.emeraldStart.withValues(alpha: 0.08),
          borderColor: BonColors.emeraldStart.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(
                    Icons.account_balance_rounded,
                    color: BonColors.emeraldStart,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Berkas Keuangan Siap Ajukan KUR',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Buat paket PDF resmi berisi rekap stabilitas omzet 6–12 bulan, '
                'Laba Rugi, Arus Kas, Neraca, serta kolom tanda tangan pemilik.',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed:
                      isExporting ? null : () => _pickKurMonths(context),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: Text(
                    isExporting
                        ? 'Menyusun Paket PDF...'
                        : 'Buat Paket PDF Siap Ajukan KUR',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaxRow extends StatelessWidget {
  const _TaxRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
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
