import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class PeriodSelectorBar extends StatelessWidget {
  const PeriodSelectorBar({
    super.key,
    required this.mode,
    required this.periodLabel,
    required this.onSelectMode,
    required this.onShift,
    required this.onPickDateOrRange,
  });

  final ReportPeriodMode mode;
  final String periodLabel;
  final ValueChanged<ReportPeriodMode> onSelectMode;
  final ValueChanged<int> onShift;
  final VoidCallback onPickDateOrRange;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final canShift = mode != ReportPeriodMode.semuaWaktu &&
        mode != ReportPeriodMode.kustom;

    return Column(
      children: <Widget>[
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: ReportPeriodMode.values.map((m) {
              final selected = m == mode;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(m.label),
                  selected: selected,
                  visualDensity: VisualDensity.compact,
                  selectedColor: BonColors.emeraldStart.withValues(alpha: 0.16),
                  labelStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? BonColors.emeraldStart : textSecondary,
                  ),
                  onSelected: (_) {
                    if (m == ReportPeriodMode.kustom) {
                      onPickDateOrRange();
                    } else {
                      onSelectMode(m);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        BonCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          borderRadius: 14,
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: canShift ? () => onShift(-1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: InkWell(
                  onTap: (mode == ReportPeriodMode.harian ||
                          mode == ReportPeriodMode.kustom)
                      ? onPickDateOrRange
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            periodLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (mode == ReportPeriodMode.harian ||
                            mode == ReportPeriodMode.kustom) ...<Widget>[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: BonColors.emeraldStart,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: canShift ? () => onShift(1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
