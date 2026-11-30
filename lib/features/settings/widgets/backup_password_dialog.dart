import 'package:flutter/material.dart';

class BackupPasswordDialog {
  BackupPasswordDialog._();

  static Future<String?> promptCreatePassword(BuildContext context) async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Kata Sandi Enkripsi (.bonbak)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Data Anda akan dikunci dengan AES-256-GCM. Ingat kata sandi ini karena tidak dapat dipulihkan jika lupa.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Kata Sandi (min. 4 karakter)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Ulangi Kata Sandi',
                ),
              ),
              if (errorMsg != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    errorMsg!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final p1 = passCtrl.text;
                final p2 = confirmCtrl.text;
                if (p1.length < 4) {
                  setState(() => errorMsg = 'Minimal 4 karakter.');
                  return;
                }
                if (p1 != p2) {
                  setState(() => errorMsg = 'Konfirmasi kata sandi tidak cocok.');
                  return;
                }
                Navigator.pop(ctx, p1);
              },
              child: const Text('Enkripsi & Lanjut'),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
    confirmCtrl.dispose();
    return result;
  }

  static Future<String?> promptUnlockPassword(
    BuildContext context, {
    required String sourceLabel,
  }) async {
    final passCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Masukkan Kata Sandi Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Memulihkan dari: $sourceLabel\n\nPERHATIAN: Data pembukuan saat ini akan diganti dengan isi backup (status lisensi perangkat tetap aman).',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata Sandi .bonbak'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final p = passCtrl.text;
              if (p.isEmpty) return;
              Navigator.pop(ctx, p);
            },
            child: const Text('Pulihkan Data'),
          ),
        ],
      ),
    );
    passCtrl.dispose();
    return result;
  }
}
