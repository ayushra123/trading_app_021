import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/models/watchlist.dart';
import '../market/widgets/live_price_tile.dart';
import '../order_ticket/buy_sell_sheet.dart';
import 'widgets/stock_picker_sheet.dart';

/// Feature 1: Watchlist.
///
/// Supports multiple persistent watchlists (create, rename, delete), adding
/// stocks from the 10-stock catalog, drag-to-reorder with strict symbol key
/// binding (no stale ticks on wrong rows), removal, empty states, and tapping
/// any row to open the pre-filled Buy/Sell ticket.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  Future<void> _showWatchlistNameDialog(
    BuildContext context, {
    Watchlist? editing,
  }) async {
    final controller = AppScope.of(context).watchlistController;
    final textController = TextEditingController(text: editing?.name ?? '');
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: Text(
                editing == null ? 'New Watchlist' : 'Rename Watchlist',
              ),
              content: TextField(
                controller: textController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Watchlist Name',
                  hintText: 'e.g. Tech Leaders',
                  errorText: errorText,
                ),
                onSubmitted: (_) {
                  final err = editing == null
                      ? controller.createWatchlist(textController.text)
                      : controller.renameWatchlist(
                          editing.id,
                          textController.text,
                        );
                  if (err != null) {
                    setState(() => errorText = err);
                  } else {
                    Navigator.of(dialogContext).pop();
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final err = editing == null
                        ? controller.createWatchlist(textController.text)
                        : controller.renameWatchlist(
                            editing.id,
                            textController.text,
                          );
                    if (err != null) {
                      setState(() => errorText = err);
                    } else {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: Text(editing == null ? 'Create' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
    textController.dispose();
  }

  Future<void> _confirmDeleteWatchlist(
    BuildContext context,
    Watchlist watchlist,
  ) async {
    final controller = AppScope.of(context).watchlistController;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Watchlist'),
        content: Text(
          'Delete "${watchlist.name}"? Your holdings and orders are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.loss),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      controller.deleteWatchlist(watchlist.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final watchlistController = scope.watchlistController;
    final marketFeed = scope.marketFeed;

    return ListenableBuilder(
      listenable: watchlistController,
      builder: (context, _) {
        final watchlists = watchlistController.watchlists;
        final active = watchlistController.activeWatchlist;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              if (active != null) ...[
                IconButton(
                  tooltip: 'Add stocks',
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => StockPickerSheet.show(
                    context,
                    watchlistId: active.id,
                  ),
                ),
                PopupMenuButton<String>(
                  color: AppColors.surfaceElevated,
                  onSelected: (value) {
                    if (value == 'rename') {
                      _showWatchlistNameDialog(context, editing: active);
                    } else if (value == 'delete') {
                      _confirmDeleteWatchlist(context, active);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Text('Rename Watchlist'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.loss,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Delete Watchlist',
                            style: TextStyle(color: AppColors.loss),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final wl in watchlists)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${wl.name} (${wl.symbols.length})'),
                            selected: active?.id == wl.id,
                            onSelected: (_) =>
                                watchlistController.selectWatchlist(wl.id),
                            selectedColor: AppColors.accent,
                            backgroundColor: AppColors.surfaceElevated,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: active?.id == wl.id
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                            side: BorderSide(
                              color: active?.id == wl.id
                                  ? AppColors.accent
                                  : AppColors.border,
                            ),
                          ),
                        ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        label: const Text(
                          'New',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                        backgroundColor: AppColors.surfaceElevated,
                        side: const BorderSide(color: AppColors.border),
                        onPressed: () => _showWatchlistNameDialog(context),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: active == null
                    ? _EmptyWatchlistState(
                        title: 'No Watchlists Yet',
                        subtitle:
                            'Create a watchlist to organize and track live stock prices.',
                        buttonLabel: 'Create Watchlist',
                        onPressed: () => _showWatchlistNameDialog(context),
                      )
                    : active.symbols.isEmpty
                        ? _EmptyWatchlistState(
                            title: '${active.name} is empty',
                            subtitle:
                                'Add stocks from the 10 NSE symbols to watch live prices and place quick orders.',
                            buttonLabel: 'Add Stocks',
                            onPressed: () => StockPickerSheet.show(
                              context,
                              watchlistId: active.id,
                            ),
                          )
                        : ReorderableListView.builder(
                            buildDefaultDragHandles: false,
                            itemCount: active.symbols.length,
                            onReorder: (oldIndex, newIndex) {
                              watchlistController.reorderStocks(
                                active.id,
                                oldIndex,
                                newIndex,
                              );
                            },
                            itemBuilder: (context, index) {
                              final symbol = active.symbols[index];
                              return Column(
                                key: ValueKey('${active.id}_$symbol'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  LivePriceTile(
                                    key: ValueKey('wl_tile_${active.id}_$symbol'),
                                    symbol: symbol,
                                    tickListenable:
                                        marketFeed.notifierFor(symbol),
                                    onTap: () => BuySellSheet.show(
                                      context,
                                      symbol: symbol,
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Remove $symbol',
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: AppColors.textSecondary,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () =>
                                              watchlistController.removeStock(
                                            active.id,
                                            symbol,
                                          ),
                                        ),
                                        ReorderableDragStartListener(
                                          index: index,
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 8,
                                            ),
                                            child: Icon(
                                              Icons.drag_handle_rounded,
                                              size: 20,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(),
                                ],
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyWatchlistState extends StatelessWidget {
  const _EmptyWatchlistState({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmark_border_rounded,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
