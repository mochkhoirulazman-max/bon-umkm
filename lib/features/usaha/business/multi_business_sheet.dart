import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/settings_license_provider.dart';
import 'business_form_sheet.dart';
import 'consolidated_summary_screen.dart';

class MultiBusinessSheet extends StatelessWidget {
  const MultiBusinessSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const MultiBusinessSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bizProvider = context.watch<BusinessProvider>();
    final hasPro = context.watch<SettingsLicenseProvider>().hasProAccess;
    final businesses = bizProvider.businesses;
    final activeId = bizProvider.activeBusiness?.id;
    final textSecondary = BonColors.textSecondaryOf(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Kelola Multi-Usaha / Cabang',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    if (!ProGateHelper.canAddBusiness(
                      hasProAccess: hasPro,
                      currentCount: businesses.length,
                    )) {
                      ProGateHelper.requirePro(
                        context,
                        featureName: 'Multi-Usaha & Cabang',
                        reason:
                            'Paket Gratis mencakup 1 profil usaha. Upgrade BON PRO untuk kelola banyak cabang.',
                      );
                      return;
                    }
                    Navigator.pop(context);
                    BusinessFormSheet.show(context);
                  },
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Tambah'),
                      if (!hasPro && businesses.isNotEmpty) ...<Widget>[
                        const SizedBox(width: 4),
                        const ProCrownMiniBadge(compact: true),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: businesses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final b = businesses[index];
                  final isSelected = b.id == activeId;
                  return BonCard(
                    padding: EdgeInsets.zero,
                    borderColor: isSelected ? BonColors.emeraldStart : null,
                    color: isSelected
                        ? BonColors.emeraldStart.withValues(alpha: 0.08)
                        : null,
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        leading: Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.storefront_outlined,
                          color: isSelected
                              ? BonColors.emeraldStart
                              : textSecondary,
                        ),
                        title: Text(
                          b.nama,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          b.jenisUsaha.label,
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () {
                            Navigator.pop(context);
                            BusinessFormSheet.show(context, editBusiness: b);
                          },
                          tooltip: 'Edit Profil',
                        ),
                        onTap: () async {
                          await bizProvider.switchBusiness(b.id);
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                if (!ProGateHelper.requirePro(
                  context,
                  featureName: 'Ringkasan Gabungan Multi-Usaha',
                )) {
                  return;
                }
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ConsolidatedSummaryScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.analytics_outlined, size: 18),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Flexible(
                    child: Text('Lihat Ringkasan Gabungan Semua Usaha'),
                  ),
                  if (!hasPro) ...<Widget>[
                    const SizedBox(width: 6),
                    const ProCrownMiniBadge(compact: true),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
