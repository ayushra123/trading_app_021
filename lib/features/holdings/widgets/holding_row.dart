import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../../core/models/holding.dart';
import '../../../core/models/stock_tick.dart';
import '../../../core/utils/formatters.dart';

/// A single holding row that listens ONLY to its own symbol's
/// [ValueListenable<StockTick>] so live P&L updates never rebuild sibling rows.
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.holding,
    required this.tickListenable,
    required this.onTap,
  });

  final Holding holding;
  final ValueListenable<StockTick> tickListenable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<StockTick>(
        valueListenable: tickListenable,
        builder: (context, tick, _) {
          final currentVal = holding.currentValue(tick.ltp);
          final pnl = holding.pnl(tick.ltp);
          final pnlPct = holding.pnlPercent(tick.ltp);
          final pnlColor = pnl.paise == 0
              ? AppColors.textSecondary
              : (pnl.paise > 0 ? AppColors.gain : AppColors.loss);

          return InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            holding.symbol,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${holding.quantity} qty',
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        Formatters.formatInr(pnl, showSign: true),
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: pnlColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Avg ${Formatters.formatInr(holding.avgCost)}  •  LTP ${Formatters.formatInr(tick.ltp)}',
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        Formatters.formatPercent(pnlPct),
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pnlColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Invested ${Formatters.formatInr(holding.totalInvested)}',
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Val ${Formatters.formatInr(currentVal)}',
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
