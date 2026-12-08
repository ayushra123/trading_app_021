import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/constants/stocks_catalog.dart';
import '../../core/models/order.dart';
import '../../core/utils/formatters.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.order,
  });

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioController;
    final info = StocksCatalog.infoFor(order.symbol);
    final isBuy = order.side == OrderSide.buy;
    final accent = isBuy ? AppColors.gain : AppColors.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Executed'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: accent.withAlpha(32),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: accent,
                    size: 38,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${isBuy ? 'BUY' : 'SELL'} Order Completed',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${order.symbol} • ${info.name}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _DetailRow(label: 'Order ID', value: order.id),
                    const Divider(height: 22),
                    _DetailRow(
                      label: 'Side',
                      value: isBuy ? 'BUY (Market)' : 'SELL (Market)',
                      valueColor: accent,
                    ),
                    const Divider(height: 22),
                    _DetailRow(
                      label: 'Quantity',
                      value: '${order.quantity} shares',
                    ),
                    const Divider(height: 22),
                    _DetailRow(
                      label: 'Executed LTP',
                      value: Formatters.formatInr(order.executedPrice),
                    ),
                    const Divider(height: 22),
                    _DetailRow(
                      label: 'Total Order Value',
                      value: Formatters.formatInr(order.totalValue),
                      isBold: true,
                    ),
                    const Divider(height: 22),
                    _DetailRow(
                      label: 'Executed At',
                      value: Formatters.formatTimestamp(order.timestamp),
                    ),
                    const Divider(height: 22),
                    _DetailRow(
                      label: 'Remaining Margin',
                      value: Formatters.formatInr(portfolio.walletBalance),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: AppTheme.tabularNumber.copyWith(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
