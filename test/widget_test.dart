import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app/app.dart';
import 'package:trading_app_021/services/market_feed_service.dart';
import 'package:trading_app_021/services/storage_service.dart';
import 'package:trading_app_021/state/portfolio_controller.dart';
import 'package:trading_app_021/state/watchlist_controller.dart';

void main() {
  Widget buildTestApp() {
    final store = InMemoryKeyValueStore();
    final storage = StorageService(store);
    final marketFeed = MarketFeedService(autoStart: false, randomSeed: 7);
    final watchlistController = WatchlistController(storage);
    final portfolioController = PortfolioController(
      storage: storage,
      marketFeed: marketFeed,
    );

    return TradingApp(
      marketFeed: marketFeed,
      watchlistController: watchlistController,
      portfolioController: portfolioController,
    );
  }

  testWidgets('renders Live Market, Watchlist, and Holdings tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    // Market tab
    expect(find.text('Live Market'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);

    // Switch to Watchlist tab
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(find.text('Watchlists'), findsOneWidget);
    expect(find.text('Nifty Core (5)'), findsOneWidget);

    // Switch to Holdings tab
    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.text('No Holdings Yet'), findsOneWidget);
  });

  testWidgets('Buy/Sell sheet opens, validates, and places a BUY order',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Place BUY Order'), findsOneWidget);
    await tester.tap(find.text('Place BUY Order'));
    await tester.pumpAndSettle();

    expect(find.text('Order Executed'), findsOneWidget);
    expect(find.text('BUY Order Completed'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('1 qty'), findsOneWidget);
  });

  testWidgets('creating a watchlist via dialog disposes controller cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Tech Giants');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Tech Giants (0)'), findsOneWidget);
    expect(find.text('Tech Giants is empty'), findsOneWidget);
  });
}
