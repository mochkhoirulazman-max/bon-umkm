import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/paywall/paywall_screen.dart';
import '../../providers/settings_license_provider.dart';
import '../theme/bon_colors.dart';

class ProGateHelper {
  ProGateHelper._();

  static const int freeMaxBusinesses = 1;
  static const int freeMaxWallets = 1;
  static const int freeMaxActiveContacts = 15;
  static const int freeMaxActiveProducts = 20;

  static bool canAddBusiness({
    required bool hasProAccess,
    required int currentCount,
  }) {
    return hasProAccess || currentCount < freeMaxBusinesses;
  }

  static bool canAddWallet({
    required bool hasProAccess,
    required int currentCount,
  }) {
    return hasProAccess || currentCount < freeMaxWallets;
  }

  static bool canAddContact({
    required bool hasProAccess,
    required int currentActiveCount,
  }) {
    return hasProAccess || currentActiveCount < freeMaxActiveContacts;
  }

  static bool canAddProduct({
    required bool hasProAccess,
    required int currentActiveCount,
  }) {
    return hasProAccess || currentActiveCount < freeMaxActiveProducts;
  }

  static bool requirePro(
    BuildContext context, {
    required String featureName,
    String? reason,
  }) {
    final settings = context.read<SettingsLicenseProvider>();
    if (settings.hasProAccess) return true;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaywallScreen(
          highlightFeature: featureName,
          reason: reason,
        ),
      ),
    );
    return false;
  }
}

class ProCrownMiniBadge extends StatelessWidget {
  const ProCrownMiniBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 7,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        gradient: BonColors.crownGradient,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.workspace_premium_rounded,
            size: compact ? 10 : 12,
            color: Colors.white,
          ),
          const SizedBox(width: 2),
          Text(
            'PRO',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 8.5 : 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
