import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/constants/stocks_catalog.dart';
import '../../../core/utils/formatters.dart';
import '../order_ticket/buy_sell_sheet.dart';
import 'widgets/live_price_tile.dart';
import 'widgets/tick_rate_bar.dart';

/// Feature 2: Live Prices Mimic.
///
/// Displays continuously updating live prices for all 10 NSE stocks powered by
/// the single-source-of-truth [MarketFeedService], with configurable tick rate
/// (including 50+ ticks/sec stress mode) and cell-level rebuild isolation.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final marketFeed = scope.marketFeed;
    final portfolio = scope.portfolioController;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Market'),
        actions: [
          ListenableBuilder(
            listenable: portfolio,
            builder: (context, _) {
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'AVAILABLE MARGIN',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      Formatters.formatInr(portfolio.walletBalance),
                      style: AppTheme.tabularNumber.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          TickRateBar(marketFeed: marketFeed),
          Expanded(
            child: ListView.separated(
              itemCount: StocksCatalog.symbols.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final symbol = StocksCatalog.symbols[index];
                return LivePriceTile(
                  key: ValueKey('market_$symbol'),
                  symbol: symbol,
                  tickListenable: marketFeed.notifierFor(symbol),
                  showSector: true,
                  onTap: () => BuySellSheet.show(context, symbol: symbol),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
