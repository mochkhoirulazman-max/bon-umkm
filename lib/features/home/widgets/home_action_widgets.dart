import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/opname.dart';

class BigCashButton extends StatelessWidget {
  const BigCashButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DueRecurringBanner extends StatelessWidget {
  const DueRecurringBanner({
    super.key,
    required this.rule,
    required this.dueCount,
    required this.onExecute,
    required this.onViewAll,
  });

  final RecurringRule rule;
  final int dueCount;
  final VoidCallback onExecute;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return BonCard(
      color: BonColors.receivable.withValues(alpha: 0.10),
      borderColor: BonColors.receivable.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.notifications_active_outlined,
            color: BonColors.receivable,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: onViewAll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Tagihan Rutin ($dueCount jatuh tempo)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: BonColors.receivable,
                    ),
                  ),
                  Text(
                    '${rule.judul} • ${CurrencyFormatter.formatRp(rule.nominal)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onExecute,
            style: ElevatedButton.styleFrom(
              backgroundColor: BonColors.receivable,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
            ),
            child: const Text('Catat'),
          ),
        ],
      ),
    );
  }
}
