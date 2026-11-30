import 'package:flutter/material.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';

class KasbonPlaceholderScreen extends StatefulWidget {
  const KasbonPlaceholderScreen({super.key});

  @override
  State<KasbonPlaceholderScreen> createState() =>
      _KasbonPlaceholderScreenState();
}

class _KasbonPlaceholderScreenState extends State<KasbonPlaceholderScreen>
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
        Row(
          children: <Widget>[
            Expanded(
              child: BonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Piutang Pelanggan',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Rp 0',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BonColors.receivable,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Utang Supplier',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Rp 0',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BonColors.payable,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        BonCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: <Widget>[
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: BonColors.receivable.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 30,
                  color: BonColors.receivable,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Buku Kasbon & Tagih WA 1-Klik',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Modul Buku Kasbon (Piutang pelanggan, Utang supplier, '
                'cicilan bertahap, radar jatuh tempo & kirim tagihan WA) '
                'siap diaktifkan pada Fase 2.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
