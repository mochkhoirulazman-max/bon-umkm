import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/bon_colors.dart';
import '../../../../core/theme/bon_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_helper.dart';
import '../../../../core/widgets/bon_card.dart';
import '../../../../data/models/receipt.dart';
import '../../../../data/models/wallet.dart';

class ReceiptDraftItemsList extends StatelessWidget {
  const ReceiptDraftItemsList({
    super.key,
    required this.items,
    required this.onDecrement,
    required this.onIncrement,
  });

  final List<ReceiptItemDraft> items;
  final ValueChanged<int> onDecrement;
  final ValueChanged<int> onIncrement;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    if (items.isEmpty) {
      return BonCard(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            'Belum ada item. Pilih dari Katalog atau ketik Item Manual.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
        ),
      );
    }

    return Column(
      children: List<Widget>.generate(items.length, (index) {
        final it = items[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BonCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        it.namaItem,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${it.qty} x ${CurrencyFormatter.formatRp(it.hargaSatuan)}',
                        style: BonTheme.moneyStyle(
                          TextStyle(fontSize: 11, color: textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => onDecrement(index),
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: () => onIncrement(index),
                  icon: const Icon(
                    Icons.add_circle_outline,
                    size: 20,
                    color: BonColors.emeraldStart,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  CurrencyFormatter.formatRp(it.lineTotal),
                  style: BonTheme.moneyStyle(
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class ReceiptAdjustmentsRow extends StatelessWidget {
  const ReceiptAdjustmentsRow({
    super.key,
    required this.diskonCtrl,
    required this.ongkirCtrl,
    required this.pajakCtrl,
    required this.onChanged,
  });

  final TextEditingController diskonCtrl;
  final TextEditingController ongkirCtrl;
  final TextEditingController pajakCtrl;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: diskonCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: 'Diskon',
              prefixText: 'Rp ',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: ongkirCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: 'Ongkir',
              prefixText: 'Rp ',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: pajakCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: 'Pajak',
              prefixText: 'Rp ',
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}

class ReceiptPaymentSection extends StatelessWidget {
  const ReceiptPaymentSection({
    super.key,
    required this.status,
    required this.onStatusChanged,
    required this.customerName,
    required this.onPickContact,
    required this.dpCtrl,
    required this.wallets,
    required this.selectedWalletId,
    required this.onWalletChanged,
    required this.dueDate,
    required this.onPickDueDate,
    required this.footerCtrl,
  });

  final ReceiptPaymentStatus status;
  final ValueChanged<ReceiptPaymentStatus> onStatusChanged;
  final String? customerName;
  final VoidCallback onPickContact;
  final TextEditingController dpCtrl;
  final List<WalletWithBalance> wallets;
  final String selectedWalletId;
  final ValueChanged<String> onWalletChanged;
  final String? dueDate;
  final VoidCallback onPickDueDate;
  final TextEditingController footerCtrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedButton<ReceiptPaymentStatus>(
          segments: const <ButtonSegment<ReceiptPaymentStatus>>[
            ButtonSegment(value: ReceiptPaymentStatus.lunas, label: Text('LUNAS')),
            ButtonSegment(value: ReceiptPaymentStatus.dp, label: Text('DP')),
            ButtonSegment(
              value: ReceiptPaymentStatus.kasbon,
              label: Text('KASBON'),
            ),
          ],
          selected: <ReceiptPaymentStatus>{status},
          onSelectionChanged: (v) => onStatusChanged(v.first),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: onPickContact,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: status == ReceiptPaymentStatus.lunas
                  ? 'Pelanggan (Opsional)'
                  : 'Pelanggan (Wajib untuk DP / Kasbon)',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
            child: Text(
              customerName ?? 'Pelanggan Umum',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (status == ReceiptPaymentStatus.dp) ...<Widget>[
          const SizedBox(height: 10),
          TextField(
            controller: dpCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: const InputDecoration(
              labelText: 'Nominal DP Dibayar',
              prefixText: 'Rp ',
            ),
          ),
        ],
        if (status != ReceiptPaymentStatus.kasbon &&
            wallets.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: selectedWalletId,
            decoration: const InputDecoration(labelText: 'Masuk Dompet'),
            items: wallets
                .map((w) => DropdownMenuItem(value: w.id, child: Text(w.nama)))
                .toList(),
            onChanged: (v) {
              if (v != null) onWalletChanged(v);
            },
          ),
        ],
        if (status != ReceiptPaymentStatus.lunas) ...<Widget>[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onPickDueDate,
            icon: const Icon(Icons.event_outlined, size: 17),
            label: Text(
              dueDate == null
                  ? 'Set Jatuh Tempo Kasbon (Opsional)'
                  : 'Tempo: ${DateHelper.formatShortDate(dueDate!)}',
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: footerCtrl,
          decoration: const InputDecoration(labelText: 'Pesan Kaki Nota'),
        ),
      ],
    );
  }
}
