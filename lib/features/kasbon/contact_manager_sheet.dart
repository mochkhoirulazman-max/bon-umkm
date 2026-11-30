import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/contact.dart';
import '../../providers/business_provider.dart';
import '../../providers/debt_provider.dart';
import '../../providers/settings_license_provider.dart';

class ContactManagerSheet extends StatelessWidget {
  const ContactManagerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ContactManagerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contacts = context.watch<DebtProvider>().contacts;
    final textSecondary = BonColors.textSecondaryOf(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: <Widget>[
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Kontak Pelanggan & Supplier',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      final hasPro = context
                          .read<SettingsLicenseProvider>()
                          .hasProAccess;
                      if (!ProGateHelper.canAddContact(
                        hasProAccess: hasPro,
                        currentActiveCount: contacts.length,
                      )) {
                        ProGateHelper.requirePro(
                          context,
                          featureName: 'Kontak Kasbon Tanpa Batas',
                          reason:
                              'Mode Gratis dibatasi maksimal 15 kontak aktif. Upgrade BON PRO untuk kontak tanpa batas.',
                        );
                        return;
                      }
                      _showAddContactDialog(context);
                    },
                    icon: const Icon(Icons.person_add_outlined, size: 17),
                    label: const Text('Tambah'),
                    style: ElevatedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: contacts.isEmpty
                  ? Center(
                      child: Text(
                        'Belum ada kontak tersimpan.',
                        style: TextStyle(color: textSecondary),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      itemCount: contacts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = contacts[index];
                        final hasDebt = item.totalSisaKasbon > 0;
                        return BonCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      item.nama,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '${item.contact.tipe.label}'
                                      '${item.noWa.isNotEmpty ? ' • ${item.noWa}' : ''}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: textSecondary,
                                      ),
                                    ),
                                    if (hasDebt)
                                      Text(
                                        'Sisa kasbon: ${CurrencyFormatter.formatRp(item.totalSisaKasbon)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: BonColors.receivable,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    _confirmRemoveContact(context, item),
                                icon: Icon(
                                  hasDebt
                                      ? Icons.archive_outlined
                                      : Icons.delete_outline_rounded,
                                  color: hasDebt
                                      ? BonColors.receivable
                                      : BonColors.expense,
                                ),
                                tooltip: hasDebt ? 'Arsipkan' : 'Hapus',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddContactDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    var tipe = ContactType.pelanggan;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Kontak'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama Kontak'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: waCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. WhatsApp (Opsional)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ContactType>(
                initialValue: tipe,
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: ContactType.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => tipe = v);
                },
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final nama = nameCtrl.text.trim();
                if (nama.isEmpty) return;
                final bizId =
                    context.read<BusinessProvider>().activeBusiness?.id;
                if (bizId == null) return;
                await context.read<DebtProvider>().createContact(
                  businessId: bizId,
                  nama: nama,
                  noWa: waCtrl.text.trim(),
                  tipe: tipe,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    waCtrl.dispose();
  }

  Future<void> _confirmRemoveContact(
    BuildContext context,
    ContactWithBalance item,
  ) async {
    final hasDebt = item.totalSisaKasbon > 0;
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(hasDebt ? 'Kontak Masih Punya Kasbon' : 'Hapus Kontak?'),
        content: Text(
          hasDebt
              ? '${item.nama} masih memiliki sisa kasbon '
                  '${CurrencyFormatter.formatRp(item.totalSisaKasbon)}. '
                  'Disarankan untuk Diarsipkan agar riwayat tetap aman.'
              : 'Hapus kontak ${item.nama}?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('Batal'),
          ),
          if (hasDebt)
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'archive'),
              child: const Text('Arsipkan (Disarankan)'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'force_prompt'),
            child: const Text(
              'Hapus Permanen',
              style: TextStyle(color: BonColors.expense),
            ),
          ),
        ],
      ),
    );

    if (!context.mounted || action == null || action == 'cancel') return;
    if (action == 'archive') {
      await context.read<DebtProvider>().archiveContact(item.id);
      return;
    }

    if (action == 'force_prompt') {
      if (!hasDebt) {
        await context.read<DebtProvider>().forceDeleteContact(item.id);
        return;
      }
      final confirmForce = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Konfirmasi Hapus Permanen'),
          content: Text(
            'Kasbon terbuka milik ${item.nama} akan di-void dan dicatat di '
            'Audit Log. Lanjutkan?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: BonColors.expense,
              ),
              child: const Text('Ya, Hapus Permanen'),
            ),
          ],
        ),
      );
      if (confirmForce == true && context.mounted) {
        await context.read<DebtProvider>().forceDeleteContact(item.id);
      }
    }
  }
}
