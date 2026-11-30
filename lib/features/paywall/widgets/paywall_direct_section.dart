import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/widgets/bon_card.dart';

class PaywallDirectSection extends StatelessWidget {
  const PaywallDirectSection({
    super.key,
    required this.deviceId,
    required this.selectedPlanLabel,
    required this.selectedPriceLabel,
    required this.codeController,
    required this.busy,
    required this.onRequestWaCode,
    required this.onActivateCode,
    required this.onTransferDevice,
    required this.onRestoreFromCloud,
  });

  static const String danaNumber = '082130678956';

  final String deviceId;
  final String selectedPlanLabel;
  final String selectedPriceLabel;
  final TextEditingController codeController;
  final bool busy;
  final VoidCallback onRequestWaCode;
  final VoidCallback onActivateCode;
  final VoidCallback onTransferDevice;
  final VoidCallback onRestoreFromCloud;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(Icons.qr_code_2_rounded, color: BonColors.emeraldStart),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Aktivasi Langsung DIGITAL APPS (DANA / QRIS)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Paket pilihan: $selectedPlanLabel ($selectedPriceLabel)',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: BonColors.bankQris.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: BonColors.bankQris.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Tujuan Transfer DANA / QRIS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'DANA: $danaNumber',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: BonColors.bankQris,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: danaNumber));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nomor DANA $danaNumber disalin.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Salin'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ID Perangkat Anda: $deviceId',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: busy ? null : onRequestWaCode,
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('Kirim Bukti & Minta Kode via WhatsApp'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Masukkan Kode Lisensi (BONPRO-...)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'BONPRO-XXXXX-XXXXX',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: busy ? null : onActivateCode,
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('Aktifkan Kode Lisensi'),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : onRestoreFromCloud,
                      child: const Text(
                        'Pulihkan Lisensi Perangkat',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : onTransferDevice,
                      child: const Text(
                        '📱 Ganti HP? Pindah Lisensi',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
