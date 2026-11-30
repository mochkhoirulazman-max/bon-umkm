import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/image_storage_helper.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../data/models/business.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/settings_license_provider.dart';

class BusinessFormSheet extends StatefulWidget {
  const BusinessFormSheet({super.key, this.editBusiness});

  final Business? editBusiness;

  static Future<void> show(BuildContext context, {Business? editBusiness}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BusinessFormSheet(editBusiness: editBusiness),
    );
  }

  @override
  State<BusinessFormSheet> createState() => _BusinessFormSheetState();
}

class _BusinessFormSheetState extends State<BusinessFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addrCtrl;
  late final TextEditingController _waCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _taxCtrl;
  final TextEditingController _saldoCtrl = TextEditingController(text: '0');

  late BusinessType _jenis;
  String? _logoPath;
  bool _saving = false;

  bool get _isEdit => widget.editBusiness != null;

  @override
  void initState() {
    super.initState();
    final b = widget.editBusiness;
    _nameCtrl = TextEditingController(text: b?.nama ?? '');
    _addrCtrl = TextEditingController(text: b?.alamat ?? '');
    _waCtrl = TextEditingController(text: b?.noWa ?? '');
    _targetCtrl = TextEditingController(
      text: b != null && b.targetOmzetBulanan > 0
          ? b.targetOmzetBulanan.toString()
          : '0',
    );
    _taxCtrl = TextEditingController(
      text: (b?.tarifPajakPersen ?? 0.5).toString(),
    );
    _jenis = b?.jenisUsaha ?? BusinessType.warungToko;
    _logoPath = b?.logoPath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addrCtrl.dispose();
    _waCtrl.dispose();
    _targetCtrl.dispose();
    _taxCtrl.dispose();
    _saldoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Logo Usaha Kustom',
      reason: 'Logo toko pada Nota & PDF merupakan fitur BON PRO.',
    )) {
      return;
    }
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 80,
    );
    if (file == null) return;
    final saved = await ImageStorageHelper.saveReceiptPhoto(file.path);
    if (!mounted) return;
    setState(() => _logoPath = saved);
  }

  Future<void> _save() async {
    final nama = _nameCtrl.text.trim();
    if (nama.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama usaha / cabang.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final bizProvider = context.read<BusinessProvider>();
      if (_isEdit) {
        final target = int.tryParse(_targetCtrl.text.trim()) ?? 0;
        final rate =
            double.tryParse(_taxCtrl.text.trim().replaceAll(',', '.')) ?? 0.5;
        final updated = widget.editBusiness!.copyWith(
          nama: nama,
          jenisUsaha: _jenis,
          alamat: _addrCtrl.text.trim(),
          noWa: _waCtrl.text.trim(),
          logoPath: _logoPath,
          targetOmzetBulanan: target,
          tarifPajakPersen: rate,
        );
        await bizProvider.updateActiveBusinessProfile(updated);
      } else {
        final hasPro = context.read<SettingsLicenseProvider>().hasProAccess;
        if (!ProGateHelper.canAddBusiness(
          hasProAccess: hasPro,
          currentCount: bizProvider.businesses.length,
        )) {
          ProGateHelper.requirePro(
            context,
            featureName: 'Multi-Usaha & Cabang',
          );
          return;
        }
        final saldoAwal = int.tryParse(_saldoCtrl.text.trim()) ?? 0;
        await bizProvider.createBranchBusiness(
          nama: nama,
          jenisUsaha: _jenis,
          saldoAwalTunai: saldoAwal,
          alamat: _addrCtrl.text.trim(),
          noWa: _waCtrl.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan usaha: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.55,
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _isEdit ? 'Edit Profil Usaha' : 'Tambah Usaha / Cabang Baru',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (_isEdit) ...<Widget>[
                          InkWell(
                            onTap: _pickLogo,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: BonColors.emeraldStart
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: BonColors.borderOf(context),
                                ),
                              ),
                              child: _logoPath != null && _logoPath!.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(13),
                                      child: Image(
                                        image: ResizeImage(
                                          FileImage(File(_logoPath!)),
                                          width: 180,
                                        ),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.storefront_rounded),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      color: BonColors.emeraldStart,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: TextField(
                            controller: _nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Nama Usaha / Cabang',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<BusinessType>(
                      initialValue: _jenis,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Usaha',
                      ),
                      items: BusinessType.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _jenis = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _addrCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Usaha (Opsional)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _waCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'No. WhatsApp Usaha (Opsional)',
                      ),
                    ),
                    if (!_isEdit) ...<Widget>[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _saldoCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Saldo Awal Laci Tunai',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ] else ...<Widget>[
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _targetCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Target Omzet/Bln',
                                prefixText: 'Rp ',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _taxCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Tarif PPh (%)',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_isEdit ? 'Simpan Profil' : 'Buat Cabang Baru'),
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
