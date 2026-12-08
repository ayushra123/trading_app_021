import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../../core/models/money.dart';
import '../../../core/utils/formatters.dart';
import '../../../services/market_feed_service.dart';
import '../../../state/portfolio_controller.dart';

/// Live aggregate portfolio summary card.
///
/// Always computes totals as the exact integer-paise sum of individual holdings
/// using the same [MarketFeedService.latestTick] values shown in each row.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({
    super.key,
    required this.portfolioController,
    required this.marketFeed,
  });

  final PortfolioController portfolioController;
  final MarketFeedService marketFeed;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          portfolioController,
          marketFeed.batchRevision,
        ]),
        builder: (context, _) {
          final holdings = portfolioController.holdings;
          var totalInvested = Money.zero;
          var currentValue = Money.zero;

          for (final h in holdings) {
            final ltp = marketFeed.latestTick(h.symbol).ltp;
            totalInvested = totalInvested + h.totalInvested;
            currentValue = currentValue + h.currentValue(ltp);
          }

          final totalPnl = currentValue - totalInvested;
          final totalPnlPct = totalInvested.paise == 0
              ? 0.0
              : (totalPnl.paise / totalInvested.paise) * 100.0;
          final pnlColor = totalPnl.paise == 0
              ? AppColors.textPrimary
              : (totalPnl.paise > 0 ? AppColors.gain : AppColors.loss);

          return Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TOTAL P&L',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.7,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Margin: ${Formatters.formatInr(portfolioController.walletBalance)}',
                      style: AppTheme.tabularNumber.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      Formatters.formatInr(totalPnl, showSign: true),
                      style: AppTheme.tabularNumber.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: pnlColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: pnlColor.withAlpha(30),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        Formatters.formatPercent(totalPnlPct),
                        style: AppTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pnlColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricColumn(
                        label: 'Invested',
                        value: Formatters.formatInr(totalInvested),
                      ),
                    ),
                    Expanded(
                      child: _MetricColumn(
                        label: 'Current Value',
                        value: Formatters.formatInr(currentValue),
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTheme.tabularNumber.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
