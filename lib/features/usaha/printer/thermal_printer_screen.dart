import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/settings_license_provider.dart';
import '../../../services/thermal_printer_service.dart';

class ThermalPrinterScreen extends StatefulWidget {
  const ThermalPrinterScreen({super.key});

  @override
  State<ThermalPrinterScreen> createState() => _ThermalPrinterScreenState();
}

class _ThermalPrinterScreenState extends State<ThermalPrinterScreen> {
  final ThermalPrinterService _printerService = ThermalPrinterService();

  bool _loading = true;
  bool _printing = false;
  BluetoothPrinterStatus _status = const BluetoothPrinterStatus(
    supported: true,
    permissionGranted: false,
    bluetoothEnabled: false,
  );
  List<BluetoothPrinterDevice> _devices = const <BluetoothPrinterDevice>[];
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _refreshDevices();
  }

  Future<void> _refreshDevices() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    final status = await _printerService.checkPermissionAndBluetooth();
    List<BluetoothPrinterDevice> devices = const <BluetoothPrinterDevice>[];
    String? errorMsg;

    if (!status.supported) {
      errorMsg = 'Perangkat ini tidak mendukung Bluetooth klasik (SPP).';
    } else if (!status.permissionGranted) {
      errorMsg = 'Izin Bluetooth belum diberikan. Ketuk Muat Ulang untuk izin.';
    } else if (!status.bluetoothEnabled) {
      errorMsg = 'Bluetooth sedang mati. Nyalakan Bluetooth di Pengaturan HP.';
    } else {
      try {
        devices = await _printerService.getBondedDevices();
      } catch (e) {
        errorMsg = e.toString().replaceFirst('Bad state: ', '');
      }
    }

    if (!mounted) return;
    setState(() {
      _status = status;
      _devices = devices;
      _errorMsg = errorMsg;
      _loading = false;
    });
  }

  Future<void> _testPrint(String macAddress) async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Cetak Printer Thermal Bluetooth',
    )) {
      return;
    }
    final bizName =
        context.read<BusinessProvider>().activeBusiness?.nama ?? 'Usaha Saya';
    final widthMm = context.read<SettingsLicenseProvider>().printerPaperWidthMm;
    setState(() => _printing = true);
    try {
      await _printerService.testPrint(
        macAddress: macAddress,
        businessName: bizName,
        paperWidthMm: widthMm,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tes cetak berhasil dikirim ke printer!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();
    final textSecondary = BonColors.textSecondaryOf(context);
    final savedAddr = settings.printerAddress;
    final savedName = settings.printerName;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Thermal Bluetooth'),
        actions: <Widget>[
          IconButton(
            onPressed: _loading ? null : _refreshDevices,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang Perangkat',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: <Widget>[
          BonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Ukuran Kertas Thermal',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('58mm (32 kar)'),
                        selected: settings.printerPaperWidthMm == 58,
                        onSelected: (_) => settings.setPrinterPaperWidthMm(58),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('80mm (48 kar)'),
                        selected: settings.printerPaperWidthMm == 80,
                        onSelected: (_) => settings.setPrinterPaperWidthMm(80),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (savedAddr != null && savedAddr.isNotEmpty) ...<Widget>[
            BonCard(
              borderColor: BonColors.emeraldStart,
              color: BonColors.emeraldStart.withValues(alpha: 0.08),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.print_rounded,
                        color: BonColors.emeraldStart,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              savedName ?? 'Printer Favorit',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              savedAddr,
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: settings.clearFavoritePrinter,
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _printing ? null : () => _testPrint(savedAddr),
                      icon: const Icon(Icons.bolt_rounded, size: 18),
                      label: Text(_printing ? 'Mencetak...' : 'Test Print Struk'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (!_status.isReady && _errorMsg != null) ...<Widget>[
            BonCard(
              borderColor: BonColors.receivable.withValues(alpha: 0.5),
              color: BonColors.receivable.withValues(alpha: 0.08),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.bluetooth_disabled_rounded,
                    color: BonColors.receivable,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMsg!,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Printer Bluetooth Terpasang (Paired)',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(color: BonColors.emeraldStart),
              ),
            )
          else if (_devices.isEmpty)
            BonCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Belum ada printer yang terhubung',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '1. Nyalakan printer thermal Bluetooth Anda.\n'
                    '2. Buka Pengaturan Bluetooth Android lalu Pair/Pasangkan printer (PIN umumnya 0000 atau 1234).\n'
                    '3. Kembali ke sini lalu ketuk tombol Muat Ulang di kanan atas.',
                    style: TextStyle(
                      fontSize: 12,
                      color: textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._devices.map((d) {
              final isSelected = d.address == savedAddr;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BonCard(
                  padding: EdgeInsets.zero,
                  borderColor: isSelected ? BonColors.emeraldStart : null,
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      leading: Icon(
                        Icons.print_outlined,
                        color: isSelected
                            ? BonColors.emeraldStart
                            : textSecondary,
                      ),
                      title: Text(
                        d.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(d.address),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: BonColors.emeraldStart,
                            )
                          : const Text(
                              'Pilih',
                              style: TextStyle(
                                color: BonColors.emeraldStart,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                      onTap: () async {
                        await settings.setFavoritePrinter(d.name, d.address);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${d.name} dipilih sebagai favorit.'),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
