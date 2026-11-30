import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/searchable_picker.dart';
import '../../data/models/contact.dart';
import '../../data/models/debt.dart';
import '../../providers/business_provider.dart';
import '../../providers/debt_provider.dart';
import '../../providers/settings_license_provider.dart';

class DebtFormSheet extends StatefulWidget {
  const DebtFormSheet({super.key, this.initialType = DebtType.piutang});

  final DebtType initialType;

  static Future<void> show(
    BuildContext context, {
    DebtType initialType = DebtType.piutang,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DebtFormSheet(initialType: initialType),
    );
  }

  @override
  State<DebtFormSheet> createState() => _DebtFormSheetState();
}

class _DebtFormSheetState extends State<DebtFormSheet> {
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  late DebtType _jenis;
  ContactWithBalance? _selectedContact;
  late String _tanggalMulai;
  String? _tanggalJatuhTempo;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _jenis = widget.initialType;
    _tanggalMulai = DateHelper.toLocalDateKey(DateTime.now());
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickContact() async {
    final contacts = context.read<DebtProvider>().contacts;
    final picked = await SearchablePicker.show<ContactWithBalance>(
      context,
      title: _jenis == DebtType.piutang
          ? 'Pilih Pelanggan'
          : 'Pilih Supplier / Pemberi Pinjaman',
      items: contacts,
      itemTitle: (c) => c.nama,
      itemSubtitle: (c) => c.noWa.isNotEmpty
          ? '${c.contact.tipe.label} • ${c.noWa}'
          : c.contact.tipe.label,
      searchTextOf: (c) => '${c.nama} ${c.noWa}',
      itemTrailing: (c) => c.totalSisaKasbon > 0
          ? Text(
              CurrencyFormatter.formatCompact(c.totalSisaKasbon),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: BonColors.receivable,
              ),
            )
          : null,
      addButtonLabel: 'Kontak Baru',
      onAddNew: (sheetCtx) => _showQuickCreateContact(sheetCtx),
    );
    if (picked != null && mounted) {
      setState(() => _selectedContact = picked);
    }
  }

  Future<ContactWithBalance?> _showQuickCreateContact(
    BuildContext sheetCtx,
  ) async {
    final hasPro = context.read<SettingsLicenseProvider>().hasProAccess;
    final contactCount = context.read<DebtProvider>().contacts.length;
    if (!ProGateHelper.canAddContact(
      hasProAccess: hasPro,
      currentActiveCount: contactCount,
    )) {
      ProGateHelper.requirePro(
        sheetCtx,
        featureName: 'Kontak Kasbon Tanpa Batas',
        reason:
            'Mode Gratis dibatasi maksimal 15 kontak aktif. Upgrade BON PRO untuk menambah kontak baru.',
      );
      return null;
    }
    final nameCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    var tipe = _jenis == DebtType.piutang
        ? ContactType.pelanggan
        : ContactType.supplier;

    final created = await showDialog<ContactWithBalance>(
      context: sheetCtx,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Kontak Baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Pelanggan / Supplier',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: waCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. WhatsApp (Opsional)',
                  hintText: '0812xxxxxxxx',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ContactType>(
                initialValue: tipe,
                decoration: const InputDecoration(labelText: 'Jenis Kontak'),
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
                final c = await context.read<DebtProvider>().createContact(
                  businessId: bizId,
                  nama: nama,
                  noWa: waCtrl.text.trim(),
                  tipe: tipe,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx, ContactWithBalance(contact: c));
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    waCtrl.dispose();
    return created;
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _tanggalJatuhTempo != null
        ? DateHelper.parseLocalDate(_tanggalJatuhTempo!)
        : now.add(const Duration(days: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _tanggalJatuhTempo = DateHelper.toLocalDateKey(picked));
    }
  }

  Future<void> _submit() async {
    if (_selectedContact == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kontak terlebih dahulu.')),
      );
      return;
    }
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal lebih dari Rp 0.')),
      );
      return;
    }
    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;

    setState(() => _isSaving = true);
    try {
      await context.read<DebtProvider>().createDebt(
        businessId: bizId,
        contactId: _selectedContact!.id,
        jenis: _jenis,
        nominalPokok: amount,
        tanggalMulai: _tanggalMulai,
        tanggalJatuhTempo: _tanggalJatuhTempo,
        catatan: _noteCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat kasbon: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Catat Kasbon Baru',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SegmentedButton<DebtType>(
                segments: const <ButtonSegment<DebtType>>[
                  ButtonSegment<DebtType>(
                    value: DebtType.piutang,
                    label: Text('Pelanggan Ngutang'),
                  ),
                  ButtonSegment<DebtType>(
                    value: DebtType.utang,
                    label: Text('Utang Supplier'),
                  ),
                ],
                selected: <DebtType>{_jenis},
                onSelectionChanged: (val) {
                  setState(() => _jenis = val.first);
                },
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickContact,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Kontak',
                    prefixIcon: Icon(Icons.person_search_outlined),
                    suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  child: Text(
                    _selectedContact?.nama ?? 'Ketuk untuk pilih / tambah kontak',
                    style: TextStyle(
                      color: _selectedContact == null ? textSecondary : null,
                      fontWeight: _selectedContact == null
                          ? FontWeight.normal
                          : FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Nominal Pokok',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDueDate,
                      icon: const Icon(Icons.event_outlined, size: 18),
                      label: Text(
                        _tanggalJatuhTempo == null
                            ? 'Set Jatuh Tempo (Opsional)'
                            : 'Tempo: ${DateHelper.formatShortDate(_tanggalJatuhTempo!)}',
                      ),
                    ),
                  ),
                  if (_tanggalJatuhTempo != null)
                    IconButton(
                      onPressed: () =>
                          setState(() => _tanggalJatuhTempo = null),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan Barang / Keterangan',
                  hintText: 'Misal: Beras 10kg + minyak goreng',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan Catatan Kasbon'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
