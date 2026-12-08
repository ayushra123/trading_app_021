import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/models/holding.dart';
import '../../services/market_feed_service.dart';
import '../../state/portfolio_controller.dart';
import '../order_ticket/buy_sell_sheet.dart';
import 'widgets/holding_row.dart';
import 'widgets/order_history_sheet.dart';
import 'widgets/portfolio_summary_card.dart';

enum HoldingsSortBy { pnl, symbol, currentValue }

/// Feature 4: Holdings.
///
/// Displays live portfolio positions with aggregate P&L summary at the top.
/// Individual rows update in place via per-symbol [ValueListenableBuilder]s.
/// When sorted by P&L or Current Value, the list ONLY rebuilds if the sorted
/// symbol order actually changes on a tick.
class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({
    super.key,
    this.onExploreMarket,
  });

  final VoidCallback? onExploreMarket;

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingsSortBy _sortBy = HoldingsSortBy.pnl;
  bool _ascending = false; // Default: P&L descending

  PortfolioController? _portfolio;
  MarketFeedService? _marketFeed;
  List<String> _orderedSymbols = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    if (_portfolio != scope.portfolioController ||
        _marketFeed != scope.marketFeed) {
      _detachListeners();
      _portfolio = scope.portfolioController;
      _marketFeed = scope.marketFeed;
      _orderedSymbols = _computeSortedSymbols();
      _portfolio!.addListener(_onPortfolioChanged);
      _marketFeed!.batchRevision.addListener(_onMarketBatchTick);
    }
  }

  void _detachListeners() {
    _portfolio?.removeListener(_onPortfolioChanged);
    _marketFeed?.batchRevision.removeListener(_onMarketBatchTick);
  }

  void _onPortfolioChanged() {
    if (!mounted) return;
    setState(() {
      _orderedSymbols = _computeSortedSymbols();
    });
  }

  void _onMarketBatchTick() {
    if (!mounted || _sortBy == HoldingsSortBy.symbol) return;
    final nextOrder = _computeSortedSymbols();
    if (!listEquals(nextOrder, _orderedSymbols)) {
      setState(() {
        _orderedSymbols = nextOrder;
      });
    }
  }

  List<String> _computeSortedSymbols() {
    final portfolio = _portfolio;
    final marketFeed = _marketFeed;
    if (portfolio == null || marketFeed == null) return const [];

    final holdings = List<Holding>.of(portfolio.holdings);
    holdings.sort((a, b) {
      int cmp;
      switch (_sortBy) {
        case HoldingsSortBy.pnl:
          final pnlA = a.pnl(marketFeed.latestTick(a.symbol).ltp).paise;
          final pnlB = b.pnl(marketFeed.latestTick(b.symbol).ltp).paise;
          cmp = pnlA.compareTo(pnlB);
          break;
        case HoldingsSortBy.currentValue:
          final valA = a.currentValue(marketFeed.latestTick(a.symbol).ltp).paise;
          final valB = b.currentValue(marketFeed.latestTick(b.symbol).ltp).paise;
          cmp = valA.compareTo(valB);
          break;
        case HoldingsSortBy.symbol:
          cmp = a.symbol.compareTo(b.symbol);
          break;
      }
      if (cmp == 0) {
        cmp = a.symbol.compareTo(b.symbol);
      }
      return _ascending ? cmp : -cmp;
    });
    return holdings.map((h) => h.symbol).toList(growable: false);
  }

  void _selectSort(HoldingsSortBy sortBy) {
    setState(() {
      if (_sortBy == sortBy) {
        _ascending = !_ascending;
      } else {
        _sortBy = sortBy;
        _ascending = sortBy == HoldingsSortBy.symbol;
      }
      _orderedSymbols = _computeSortedSymbols();
    });
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset Portfolio'),
        content: const Text(
          'Reset wallet balance to ₹10,00,000.00 and clear all holdings and order history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.loss),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _portfolio?.resetPortfolio();
    }
  }

  @override
  void dispose() {
    _detachListeners();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = _portfolio!;
    final marketFeed = _marketFeed!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          IconButton(
            tooltip: 'Order History',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => OrderHistorySheet.show(context),
          ),
          PopupMenuButton<String>(
            color: AppColors.surfaceElevated,
            onSelected: (value) {
              if (value == 'reset') {
                _confirmReset(context);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'reset',
                child: Text('Reset Demo Portfolio'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          PortfolioSummaryCard(
            portfolioController: portfolio,
            marketFeed: marketFeed,
          ),
          if (_orderedSymbols.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Row(
                children: [
                  const Text(
                    'Sort:',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SortChip(
                    label: 'P&L',
                    active: _sortBy == HoldingsSortBy.pnl,
                    ascending: _ascending,
                    onTap: () => _selectSort(HoldingsSortBy.pnl),
                  ),
                  const SizedBox(width: 6),
                  _SortChip(
                    label: 'Symbol',
                    active: _sortBy == HoldingsSortBy.symbol,
                    ascending: _ascending,
                    onTap: () => _selectSort(HoldingsSortBy.symbol),
                  ),
                  const SizedBox(width: 6),
                  _SortChip(
                    label: 'Value',
                    active: _sortBy == HoldingsSortBy.currentValue,
                    ascending: _ascending,
                    onTap: () => _selectSort(HoldingsSortBy.currentValue),
                  ),
                ],
              ),
            ),
          const Divider(),
          Expanded(
            child: _orderedSymbols.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.pie_chart_outline_rounded,
                            size: 48,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No Holdings Yet',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Place a simulated Buy order from Market or Watchlist to start tracking live P&L.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (widget.onExploreMarket != null) ...[
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: widget.onExploreMarket,
                              child: const Text('Explore Live Market'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _orderedSymbols.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final symbol = _orderedSymbols[index];
                      final holding = portfolio.holdingFor(symbol);
                      if (holding == null) return const SizedBox.shrink();
                      return HoldingRow(
                        key: ValueKey('holding_$symbol'),
                        holding: holding,
                        tickListenable: marketFeed.notifierFor(symbol),
                        onTap: () => BuySellSheet.show(
                          context,
                          symbol: symbol,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.active,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.accent.withAlpha(36) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.accent : AppColors.textSecondary,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 2),
              Icon(
                ascending
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 13,
                color: AppColors.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
