import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/image_storage_helper.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/calculator_numpad.dart';
import '../../data/models/transaction.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/settings_license_provider.dart';
import 'widgets/quick_entry_extras.dart';
import 'widgets/quick_entry_selectors.dart';

class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({
    super.key,
    required this.initialType,
    this.editItem,
  });

  final TransactionType initialType;
  final TransactionWithMeta? editItem;

  static Future<void> show(
    BuildContext context, {
    required TransactionType initialType,
    TransactionWithMeta? editItem,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => QuickEntrySheet(
        initialType: initialType,
        editItem: editItem,
      ),
    );
  }

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet> {
  late TransactionType _type;
  late int _amount;
  late String _selectedWalletId;
  String? _selectedCategoryId;
  late String _tanggalLokal;
  late final TextEditingController _noteController;
  final TextEditingController _mdrController = TextEditingController();
  bool _showMdr = false;
  bool _mdrIsPercent = true;
  String? _photoPath;
  bool _isSaving = false;

  bool get _isEdit => widget.editItem != null;

  @override
  void initState() {
    super.initState();
    final editTx = widget.editItem?.tx;
    _type = editTx?.tipe ?? widget.initialType;
    _amount = editTx?.nominalBruto ?? 0;
    _tanggalLokal =
        editTx?.tanggalLokal ?? DateHelper.toLocalDateKey(DateTime.now());
    _noteController = TextEditingController(text: editTx?.catatan ?? '');
    _photoPath = editTx?.fotoNotaPath;

    final wallets = context.read<CashbookProvider>().wallets;
    _selectedWalletId =
        editTx?.walletId ?? (wallets.isNotEmpty ? wallets.first.id : '');

    final cats = context.read<BusinessProvider>().categoriesForType(_type.code);
    _selectedCategoryId =
        editTx?.categoryId ?? (cats.isNotEmpty ? cats.first.id : null);

    if (editTx != null && editTx.biayaAdminMdr > 0) {
      _showMdr = true;
      _mdrIsPercent = false;
      _mdrController.text = editTx.biayaAdminMdr.toString();
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    _mdrController.dispose();
    super.dispose();
  }

  Color get _accent {
    switch (_type) {
      case TransactionType.masuk:
        return BonColors.income;
      case TransactionType.keluar:
        return BonColors.expense;
      case TransactionType.prive:
        return BonColors.prive;
      case TransactionType.modal:
        return BonColors.modal;
      case TransactionType.transfer:
        return BonColors.bankQris;
    }
  }

  int get _computedMdr {
    if (!_showMdr) return 0;
    final raw = _mdrController.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return 0;
    if (_mdrIsPercent) {
      final pct = double.tryParse(raw) ?? 0;
      if (pct <= 0) return 0;
      return (_amount * (pct / 100)).round();
    }
    return int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  int get _computedNet {
    final mdr = _computedMdr;
    if (_type == TransactionType.masuk) return _amount - mdr;
    if (_type == TransactionType.keluar) return _amount + mdr;
    return _amount;
  }

  void _changeType(TransactionType next) {
    if (_isEdit || _type == next) return;
    final cats = context.read<BusinessProvider>().categoriesForType(next.code);
    setState(() {
      _type = next;
      _selectedCategoryId = cats.isNotEmpty ? cats.first.id : null;
    });
  }

  Future<void> _pickDate() async {
    final current = DateHelper.parseLocalDate(_tanggalLokal);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _tanggalLokal = DateHelper.toLocalDateKey(picked));
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 78,
    );
    if (file == null) return;
    final savedPath = await ImageStorageHelper.saveReceiptPhoto(file.path);
    if (!mounted) return;
    setState(() => _photoPath = savedPath);
  }

  Future<void> _save() async {
    if (_amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal lebih dari Rp 0.')),
      );
      return;
    }
    if (_selectedWalletId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih dompet terlebih dahulu.')),
      );
      return;
    }
    final mdr = _computedMdr;
    if (_type == TransactionType.masuk && mdr >= _amount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Biaya MDR harus lebih kecil dari nominal.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final bizId = context.read<BusinessProvider>().activeBusiness?.id;
      if (bizId == null) return;
      final cashProvider = context.read<CashbookProvider>();

      if (_isEdit) {
        await cashProvider.editTransaction(
          transactionId: widget.editItem!.tx.id,
          newWalletId: _selectedWalletId,
          newCategoryId: _selectedCategoryId,
          newNominalBruto: _amount,
          newBiayaAdminMdr: mdr,
          newTanggalLokal: _tanggalLokal,
          newCatatan: _noteController.text,
          newFotoNotaPath: _photoPath,
        );
      } else {
        await cashProvider.recordTransaction(
          businessId: bizId,
          walletId: _selectedWalletId,
          categoryId: _selectedCategoryId,
          tipe: _type,
          nominalBruto: _amount,
          biayaAdminMdr: mdr,
          tanggalLokal: _tanggalLokal,
          catatan: _noteController.text,
          fotoNotaPath: _photoPath,
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan transaksi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<CashbookProvider>().wallets;
    final cats = context.watch<BusinessProvider>().categoriesForType(_type.code);
    final textSecondary = BonColors.textSecondaryOf(context);
    final mdr = _computedMdr;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.65,
        maxChildSize: 0.96,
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
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: <Widget>[
                    Text(
                      _isEdit ? 'Edit Transaksi' : 'Catat Cepat',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(DateHelper.formatShortDate(_tanggalLokal)),
                    ),
                  ],
                ),
              ),
              if (!_isEdit)
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: <TransactionType>[
                      TransactionType.masuk,
                      TransactionType.keluar,
                      TransactionType.prive,
                      TransactionType.modal,
                    ].map((t) {
                      final selected = t == _type;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(t.label),
                          selected: selected,
                          selectedColor: _accent.withValues(alpha: 0.18),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? _accent : textSecondary,
                          ),
                          onSelected: (_) => _changeType(t),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  children: <Widget>[
                    CalculatorNumpad(
                      initialAmount: _amount,
                      accentColor: _accent,
                      onAmountChanged: (val) => setState(() => _amount = val),
                    ),
                    const SizedBox(height: 12),
                    QuickEntryChipSelectors(
                      wallets: wallets,
                      selectedWalletId: _selectedWalletId,
                      onSelectWallet: (id) {
                        setState(() => _selectedWalletId = id);
                      },
                      categories: cats,
                      selectedCategoryId: _selectedCategoryId,
                      onSelectCategory: (id) {
                        setState(() => _selectedCategoryId = id);
                      },
                    ),
                    if (_type == TransactionType.masuk ||
                        _type == TransactionType.keluar) ...<Widget>[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            if (!_showMdr &&
                                !ProGateHelper.requirePro(
                                  context,
                                  featureName: 'Potongan Biaya MDR QRIS/Admin',
                                )) {
                              return;
                            }
                            setState(() => _showMdr = !_showMdr);
                          },
                          icon: Icon(
                            _showMdr
                                ? Icons.expand_less_rounded
                                : Icons.percent_rounded,
                            size: 18,
                          ),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                _showMdr
                                    ? 'Tutup Potongan MDR / Admin'
                                    : 'Tambah Biaya MDR / Admin',
                              ),
                              if (!context
                                  .watch<SettingsLicenseProvider>()
                                  .hasProAccess) ...<Widget>[
                                const SizedBox(width: 6),
                                const ProCrownMiniBadge(compact: true),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (_showMdr)
                        QuickEntryMdrBox(
                          controller: _mdrController,
                          isPercent: _mdrIsPercent,
                          grossAmount: _amount,
                          mdrAmount: mdr,
                          netAmount: _computedNet,
                          onTogglePercent: (val) {
                            setState(() {
                              _mdrIsPercent = val;
                              _mdrController.clear();
                            });
                          },
                          onChanged: () => setState(() {}),
                        ),
                    ],
                    const SizedBox(height: 8),
                    TextField(
                      controller: _noteController,
                      decoration: const InputDecoration(
                        hintText: 'Catatan (misal: Beras 5kg / Pembeli QRIS)',
                        prefixIcon: Icon(Icons.edit_note_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    QuickEntryPhotoRow(
                      photoPath: _photoPath,
                      onPickCamera: () => _pickPhoto(ImageSource.camera),
                      onPickGallery: () => _pickPhoto(ImageSource.gallery),
                      onRemove: () => setState(() => _photoPath = null),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(backgroundColor: _accent),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEdit
                                ? 'Simpan Perubahan'
                                : 'Simpan ${CurrencyFormatter.formatRp(_computedNet)}',
                            style: BonTheme.moneyStyle(
                              const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
