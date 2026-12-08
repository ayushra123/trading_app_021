import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/models/order.dart';
import '../../../core/utils/formatters.dart';

class OrderHistorySheet extends StatelessWidget {
  const OrderHistorySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.75,
        child: OrderHistorySheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioController;

    return ListenableBuilder(
      listenable: portfolio,
      builder: (context, _) {
        final orders = portfolio.orders;
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order History (${orders.length})',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: orders.isEmpty
                  ? const Center(
                      child: Text(
                        'No orders placed yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        final isBuy = order.side == OrderSide.buy;
                        final sideColor =
                            isBuy ? AppColors.gain : AppColors.loss;
                        return ListTile(
                          title: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: sideColor.withAlpha(32),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isBuy ? 'BUY' : 'SELL',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: sideColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                order.symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${order.quantity} @ ${Formatters.formatInr(order.executedPrice)}',
                                style: AppTheme.tabularNumber.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            '${order.id} • ${Formatters.formatTimestamp(order.timestamp)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: Text(
                            Formatters.formatInr(order.totalValue),
                            style: AppTheme.tabularNumber.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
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
