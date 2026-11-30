import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/bon_colors.dart';
import '../../services/app_lock_service.dart';

enum AppLockMode { unlock, setup, verifyBeforeDisable }

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({
    super.key,
    required this.mode,
    required this.appLockService,
    this.enableBiometricButton = false,
    this.autoTriggerBiometric = false,
    this.onUnlocked,
    this.onPinConfigured,
  });

  final AppLockMode mode;
  final AppLockService appLockService;
  final bool enableBiometricButton;
  final bool autoTriggerBiometric;
  final VoidCallback? onUnlocked;
  final ValueChanged<String>? onPinConfigured;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _pin = '';
  String? _firstSetupPin;
  String? _errorText;
  bool _busy = false;
  bool _biometricAttempted = false;

  @override
  void initState() {
    super.initState();
    if (widget.mode == AppLockMode.unlock &&
        widget.enableBiometricButton &&
        widget.autoTriggerBiometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerBiometric();
      });
    }
  }

  Future<void> _triggerBiometric() async {
    if (_busy || _biometricAttempted) return;
    _biometricAttempted = true;
    setState(() => _busy = true);
    final ok = await widget.appLockService.authenticateBiometric();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onUnlocked?.call();
    }
  }

  Future<void> _retryBiometric() async {
    _biometricAttempted = false;
    await _triggerBiometric();
  }

  void _onDigitTap(String digit) {
    if (_busy || _pin.length >= 6) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += digit;
      _errorText = null;
    });
  }

  void _onBackspace() {
    if (_busy || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  Future<void> _submitPin() async {
    if (_pin.length < 4 || _busy) {
      setState(() => _errorText = 'Masukkan minimal 4 digit PIN.');
      return;
    }

    if (widget.mode == AppLockMode.setup) {
      if (_firstSetupPin == null) {
        setState(() {
          _firstSetupPin = _pin;
          _pin = '';
          _errorText = null;
        });
        return;
      }
      if (_pin != _firstSetupPin) {
        setState(() {
          _firstSetupPin = null;
          _pin = '';
          _errorText = 'Konfirmasi PIN tidak cocok. Silakan ulangi.';
        });
        return;
      }
      setState(() => _busy = true);
      await widget.appLockService.setPin(_pin);
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onPinConfigured?.call(_pin);
      Navigator.of(context).pop(true);
      return;
    }

    setState(() => _busy = true);
    final valid = await widget.appLockService.verifyPin(_pin);
    if (!mounted) return;
    setState(() => _busy = false);

    if (!valid) {
      HapticFeedback.heavyImpact();
      setState(() {
        _pin = '';
        _errorText = 'PIN salah. Coba lagi.';
      });
      return;
    }

    if (widget.mode == AppLockMode.verifyBeforeDisable) {
      Navigator.of(context).pop(true);
    } else {
      widget.onUnlocked?.call();
    }
  }

  String get _title {
    switch (widget.mode) {
      case AppLockMode.setup:
        return _firstSetupPin == null
            ? 'Buat PIN Keamanan (4–6 Digit)'
            : 'Konfirmasi PIN Baru';
      case AppLockMode.verifyBeforeDisable:
        return 'Masukkan PIN Saat Ini';
      case AppLockMode.unlock:
        return 'Buka Kunci BON';
    }
  }

  String get _subtitle {
    switch (widget.mode) {
      case AppLockMode.setup:
        return _firstSetupPin == null
            ? 'Pilih 4 sampai 6 angka yang mudah diingat.'
            : 'Masukkan ulang PIN yang sama untuk memastikan.';
      case AppLockMode.verifyBeforeDisable:
        return 'Verifikasi diperlukan untuk menonaktifkan PIN.';
      case AppLockMode.unlock:
        return 'Masukkan PIN 4–6 digit atau gunakan biometrik.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final canClose = widget.mode != AppLockMode.unlock;
    final textSecondary = BonColors.textSecondaryOf(context);
    final canSubmit = _pin.length >= 4 && !_busy;

    return PopScope(
      canPop: canClose,
      child: Scaffold(
        appBar: canClose ? AppBar(title: const Text('Keamanan PIN')) : null,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
            child: Column(
              children: <Widget>[
                const Spacer(),
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: BonColors.primaryGradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  _subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: textSecondary),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(6, (idx) {
                    final filled = idx < _pin.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: filled ? 15 : 13,
                      height: filled ? 15 : 13,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? BonColors.emeraldStart
                            : BonColors.borderOf(context),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 22,
                  child: _errorText != null
                      ? Text(
                          _errorText!,
                          style: const TextStyle(
                            color: BonColors.expense,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                const Spacer(),
                _buildKeypad(canSubmit),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: canSubmit ? _submitPin : null,
                    child: Text(
                      widget.mode == AppLockMode.setup && _firstSetupPin == null
                          ? 'Lanjut'
                          : 'Konfirmasi PIN (${_pin.length} digit)',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(bool canSubmit) {
    final rows = <List<String>>[
      const <String>['1', '2', '3'],
      const <String>['4', '5', '6'],
      const <String>['7', '8', '9'],
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        children: <Widget>[
          ...rows.map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: row
                    .map((d) => _PinKey(label: d, onTap: () => _onDigitTap(d)))
                    .toList(),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              if (widget.mode == AppLockMode.unlock &&
                  widget.enableBiometricButton)
                _PinIconKey(
                  icon: Icons.fingerprint_rounded,
                  tooltip: 'Gunakan Biometrik',
                  onTap: _retryBiometric,
                )
              else
                const SizedBox(width: 72, height: 56),
              _PinKey(label: '0', onTap: () => _onDigitTap('0')),
              _PinIconKey(
                icon: Icons.backspace_outlined,
                tooltip: 'Hapus',
                onTap: _onBackspace,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 56,
      child: Material(
        color: BonColors.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinIconKey extends StatelessWidget {
  const _PinIconKey({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 56,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(icon, size: 26),
      ),
    );
  }
}
