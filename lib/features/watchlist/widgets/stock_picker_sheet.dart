import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/constants/stocks_catalog.dart';
import '../../../core/models/stock_tick.dart';
import '../../../core/utils/formatters.dart';

class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({
    super.key,
    required this.watchlistId,
    this.scrollController,
  });

  final String watchlistId;
  final ScrollController? scrollController;

  static Future<void> show(
    BuildContext context, {
    required String watchlistId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        builder: (context, scrollController) => StockPickerSheet(
          watchlistId: watchlistId,
          scrollController: scrollController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final watchlistController = scope.watchlistController;
    final marketFeed = scope.marketFeed;

    return ListenableBuilder(
      listenable: watchlistController,
      builder: (context, _) {
        final watchlist = watchlistController.watchlists
            .where((w) => w.id == watchlistId)
            .firstOrNull;
        if (watchlist == null) return const SizedBox.shrink();

        final existing = watchlist.symbols.toSet();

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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add to ${watchlist.name}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${existing.length} of ${StocksCatalog.all.length} stocks added',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: StocksCatalog.all.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final stock = StocksCatalog.all[index];
                  final isAdded = existing.contains(stock.symbol);
                  return ListTile(
                    title: Text(
                      stock.symbol,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${stock.name} • ${stock.sector}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ValueListenableBuilder<StockTick>(
                          valueListenable: marketFeed.notifierFor(stock.symbol),
                          builder: (context, tick, _) {
                            return Text(
                              Formatters.formatInr(tick.ltp),
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          isAdded
                              ? Icons.check_circle_rounded
                              : Icons.add_circle_outline_rounded,
                          color: isAdded ? AppColors.gain : AppColors.accent,
                        ),
                      ],
                    ),
                    onTap: () {
                      if (isAdded) {
                        watchlistController.removeStock(
                          watchlistId,
                          stock.symbol,
                        );
                      } else {
                        watchlistController.addStock(
                          watchlistId,
                          stock.symbol,
                        );
                      }
                    },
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
