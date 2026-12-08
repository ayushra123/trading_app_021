import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/app.dart';
import 'services/market_feed_service.dart';
import 'services/storage_service.dart';
import 'state/portfolio_controller.dart';
import 'state/watchlist_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(SharedPrefsKeyValueStore(prefs));
  final marketFeed = MarketFeedService(initialTicksPerSecondPerStock: 2);
  final watchlistController = WatchlistController(storage);
  final portfolioController = PortfolioController(
    storage: storage,
    marketFeed: marketFeed,
  );

  runApp(
    TradingApp(
      marketFeed: marketFeed,
      watchlistController: watchlistController,
      portfolioController: portfolioController,
    ),
  );
}
