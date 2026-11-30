import 'package:flutter/material.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';

class LaporanPlaceholderScreen extends StatefulWidget {
  const LaporanPlaceholderScreen({super.key});

  @override
  State<LaporanPlaceholderScreen> createState() =>
      _LaporanPlaceholderScreenState();
}

class _LaporanPlaceholderScreenState extends State<LaporanPlaceholderScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final textSecondary = BonColors.textSecondaryOf(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: <Widget>[
        BonCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: <Widget>[
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: BonColors.bankQris.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.analytics_rounded,
                  size: 30,
                  color: BonColors.bankQris,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pusat Laporan & Analitik EMKM',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Grafik tren Laba Rugi, Arus Kas, Neraca, Kalkulator Pajak '
                'UMKM, Paket PDF Siap KUR, dan Ekspor Excel (.xlsx) '
                'multi-sheet akan hadir penuh di Fase 3.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: textSecondary),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: const <Widget>[
                  Chip(label: Text('Laba Rugi')),
                  Chip(label: Text('Arus Kas')),
                  Chip(label: Text('Neraca')),
                  Chip(label: Text('PDF KUR')),
                  Chip(label: Text('Excel .xlsx')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
