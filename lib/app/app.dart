import 'package:flutter/material.dart';
import '../services/market_feed_service.dart';
import '../state/portfolio_controller.dart';
import '../state/watchlist_controller.dart';
import 'app_scope.dart';
import 'app_shell.dart';
import 'theme.dart';

class TradingApp extends StatefulWidget {
  const TradingApp({
    super.key,
    required this.marketFeed,
    required this.watchlistController,
    required this.portfolioController,
  });

  final MarketFeedService marketFeed;
  final WatchlistController watchlistController;
  final PortfolioController portfolioController;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  @override
  void dispose() {
    widget.marketFeed.dispose();
    widget.watchlistController.dispose();
    widget.portfolioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      marketFeed: widget.marketFeed,
      watchlistController: widget.watchlistController,
      portfolioController: widget.portfolioController,
      child: MaterialApp(
        title: '021 Trading App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const AppShell(),
      ),
    );
  }
}
