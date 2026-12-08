import 'package:flutter/widgets.dart';
import '../services/market_feed_service.dart';
import '../state/portfolio_controller.dart';
import '../state/watchlist_controller.dart';

/// Lightweight dependency injection scope exposing the single-source-of-truth
/// [MarketFeedService] and state controllers down the widget tree.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.marketFeed,
    required this.watchlistController,
    required this.portfolioController,
    required super.child,
  });

  final MarketFeedService marketFeed;
  final WatchlistController watchlistController;
  final PortfolioController portfolioController;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in context.');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return marketFeed != oldWidget.marketFeed ||
        watchlistController != oldWidget.watchlistController ||
        portfolioController != oldWidget.portfolioController;
  }
}
