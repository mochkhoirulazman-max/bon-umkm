import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/bon_colors.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../providers/settings_license_provider.dart';

class OperatorProfileSheet extends StatefulWidget {
  const OperatorProfileSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const OperatorProfileSheet(),
    );
  }

  @override
  State<OperatorProfileSheet> createState() => _OperatorProfileSheetState();
}

class _OperatorProfileSheetState extends State<OperatorProfileSheet> {
  final TextEditingController _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _addOperator() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    await context.read<SettingsLicenseProvider>().addOperator(name);
    _nameCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();
    final operators = settings.operators;
    final active = settings.activeOperator;
    final textSecondary = BonColors.textSecondaryOf(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Profil Operator / Kasir Lokal',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Nama petugas aktif otomatis dicatat pada transaksi, nota & opname.',
              style: TextStyle(fontSize: 12, color: textSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Misal: Kasir Shift Pagi / Mbak Sari',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addOperator,
                  child: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...operators.map((op) {
              final selected = op == active;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BonCard(
                  padding: EdgeInsets.zero,
                  borderColor: selected ? BonColors.emeraldStart : null,
                  color: selected
                      ? BonColors.emeraldStart.withValues(alpha: 0.08)
                      : null,
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      leading: Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected
                            ? BonColors.emeraldStart
                            : textSecondary,
                      ),
                      title: Text(
                        op,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: op == AppConstants.defaultOperatorName
                          ? const Text(
                              'Utama',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: BonColors.emeraldStart,
                              ),
                            )
                          : IconButton(
                              onPressed: () {
                                settings.removeOperator(op);
                              },
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: BonColors.expense,
                                size: 20,
                              ),
                            ),
                      onTap: () async {
                        await settings.setActiveOperator(op);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
