import 'package:flutter/material.dart';

import '../../core/constants/build_flags.dart';
import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';

class LegalSection {
  const LegalSection({required this.title, required this.body});

  final String title;
  final String body;
}

class LegalDocumentSheet extends StatelessWidget {
  const LegalDocumentSheet({
    super.key,
    required this.title,
    required this.sections,
  });

  final String title;
  final List<LegalSection> sections;

  static Future<void> showPrivacy(BuildContext context) {
    return _show(
      context,
      title: 'Kebijakan Privasi BON',
      sections: buildPrivacySections(isPlayStoreBuild: kIsPlayStoreBuild),
    );
  }

  static Future<void> showTerms(BuildContext context) {
    return _show(
      context,
      title: 'Syarat & Ketentuan BON',
      sections: buildTermsSections(isPlayStoreBuild: kIsPlayStoreBuild),
    );
  }

  static Future<void> _show(
    BuildContext context, {
    required String title,
    required List<LegalSection> sections,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LegalDocumentSheet(title: title, sections: sections),
    );
  }

  static List<LegalSection> buildPrivacySections({
    required bool isPlayStoreBuild,
  }) {
    return <LegalSection>[
      const LegalSection(
        title: '1. Penyimpanan Data Pembukuan 100% Lokal',
        body:
            'Seluruh catatan kas, dompet, nota belanja, kasbon, katalog produk, dan laporan keuangan Anda disimpan langsung di basis data SQLite terisolasi di perangkat Anda sendiri. Pengembang tidak menjual maupun menyadap data pembukuan usaha Anda.',
      ),
      const LegalSection(
        title: '2. Cadangan Cloud Google Drive Opsional',
        body:
            'Jika Anda memilih fitur Backup Google Drive, file cadangan terenkripsi AES-256-GCM (.bonbak) diunggah hanya ke ruang pribadi aplikasi (drive.appdata) pada akun Google Drive milik Anda sendiri.',
      ),
      const LegalSection(
        title: '3. Izin Kamera & Bluetooth',
        body:
            'Izin kamera hanya digunakan saat Anda memfoto kuitansi belanja atau memindai barcode produk. Izin Bluetooth hanya dipakai untuk menghubungkan printer thermal 58mm/80mm.',
      ),
      LegalSection(
        title: '4. Telemetri Lisensi Minimal',
        body: isPlayStoreBuild
            ? 'Aplikasi hanya memproses status langganan atau pembelian melalui layanan resmi Google Play serta identifier perangkat non-pribadi (ID perangkat acak/DRM) untuk menjaga masa uji coba dan lisensi tanpa mengirimkan nama pemilik maupun nomor telepon Anda.'
            : 'Untuk keperluan verifikasi lisensi perangkat dan pemulihan saat ganti HP, aplikasi dapat menyinkronkan ID perangkat, nama usaha, serta status paket secara terenkripsi.',
      ),
    ];
  }

  static List<LegalSection> buildTermsSections({
    required bool isPlayStoreBuild,
  }) {
    return <LegalSection>[
      const LegalSection(
        title: '1. Penggunaan Aplikasi BON UMKM',
        body:
            'BON disediakan sebagai alat bantu pencatatan kas, kasbon, nota digital, stok, dan laporan keuangan UMKM. Pengguna bertanggung jawab penuh atas keakuratan nominal dan pajak yang dilaporkan kepada otoritas terkait.',
      ),
      LegalSection(
        title: '2. Paket Gratis & BON PRO',
        body: isPlayStoreBuild
            ? 'Fitur inti pencatatan harian tersedia gratis selamanya. Fitur lanjutan BON PRO (termasuk Uji Coba Gratis 14 Hari) tersedia melalui langganan atau pembelian sekali bayar resmi di Google Play Store dan dapat dipulihkan melalui tombol Pulihkan Pembelian pada akun Google yang sama.'
            : 'Fitur inti pencatatan harian tersedia gratis selamanya. Paket BON PRO (Bulanan, Tahunan, atau Sekali Bayar) pada distribusi Direct APK DIGITAL APPS diaktifkan memakai kode lisensi kriptografi Ed25519 melalui transfer DANA/QRIS resmi pengembang dan terikat pada satu ID perangkat aktif.',
      ),
      if (!isPlayStoreBuild)
        const LegalSection(
          title: '3. Pemindahan Lisensi Ganti Perangkat',
          body:
              'Pengguna Direct APK yang mengganti HP berhak mengajukan pemindahan lisensi ke perangkat baru dengan menghubungi admin resmi DIGITAL APPS dan menyertakan ID Perangkat baru.',
        ),
      LegalSection(
        title: isPlayStoreBuild
            ? '3. Tanggung Jawab Cadangan Data'
            : '4. Tanggung Jawab Cadangan Data',
        body:
            'Karena BON bekerja secara offline-first, pengguna dianjurkan membuat cadangan berkala (.bonbak atau Google Drive) serta mengingat kata sandi enkripsi cadangan.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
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
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: sections.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final sec = sections[index];
                  return BonCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          sec.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          sec.body,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: textSecondary,
                            height: 1.45,
                          ),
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
}
