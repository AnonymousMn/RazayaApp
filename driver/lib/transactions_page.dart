import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

const transactionCurrencies = {
  'ZAR': 'South African rand',
  'USD': 'US dollar',
  'EUR': 'Euro',
};

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({
    super.key,
    required this.currency,
    required this.onCurrencyChanged,
  });

  final String currency;
  final ValueChanged<String> onCurrencyChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Transact',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      const Text(
        'Transaction and withdrawal history',
        style: TextStyle(color: muted),
      ),
      const SizedBox(height: 18),
      DropdownButtonFormField<String>(
        initialValue: currency,
        decoration: const InputDecoration(labelText: 'Display currency'),
        items: [
          for (final entry in transactionCurrencies.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text('${entry.key} · ${entry.value}'),
            ),
        ],
        onChanged: (value) {
          if (value != null) onCurrencyChanged(value);
        },
      ),
      const Padding(
        padding: EdgeInsets.only(top: 8, bottom: 16),
        child: Text(
          'Currency is a display preference for future transactions. '
          'Amounts are not converted.',
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ),
      _HistoryCard(
        icon: Icons.receipt_long_outlined,
        title: 'Transactions',
        emptyMessage: 'No transactions yet.',
      ),
      const SizedBox(height: 12),
      _HistoryCard(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Withdrawals',
        emptyMessage: 'No withdrawal history yet.',
      ),
      const SizedBox(height: 12),
      const Text(
        'Financial records are not connected to a payment service.',
        style: TextStyle(color: muted, fontSize: 12),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.icon,
    required this.title,
    required this.emptyMessage,
  });

  final IconData icon;
  final String title;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: green),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 14),
        Text(emptyMessage, style: const TextStyle(color: muted)),
      ],
    ),
  );
}
