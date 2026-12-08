import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/stocks_catalog.dart';
import 'package:trading_app_021/core/models/money.dart';
import 'package:trading_app_021/core/models/stock_tick.dart';
import 'package:trading_app_021/services/market_feed_service.dart';

void main() {
  group('MarketFeedService', () {
    test('exposes all 10 stocks as single source of truth', () {
      final feed = MarketFeedService(autoStart: false, randomSeed: 7);
      addTearDown(feed.dispose);

      expect(StocksCatalog.all.length, 10);
      for (final symbol in StocksCatalog.symbols) {
        expect(
          identical(feed.notifierFor(symbol), feed.notifierFor(symbol)),
          isTrue,
        );
      }
    });

    test('notifies ONLY the affected symbol on tick update', () {
      final feed = MarketFeedService(autoStart: false, randomSeed: 7);
      addTearDown(feed.dispose);

      var relianceNotifications = 0;
      var tcsNotifications = 0;

      feed.notifierFor('RELIANCE').addListener(() => relianceNotifications++);
      feed.notifierFor('TCS').addListener(() => tcsNotifications++);

      final initial = feed.latestTick('RELIANCE').ltp;
      feed.debugInjectTick(
        'RELIANCE',
        Money.fromPaise(initial.paise + 500),
      );

      expect(relianceNotifications, 1);
      expect(tcsNotifications, 0);
      expect(feed.latestTick('RELIANCE').direction, PriceDirection.up);

      feed.debugInjectTick(
        'RELIANCE',
        Money.fromPaise(initial.paise - 200),
      );
      expect(relianceNotifications, 2);
      expect(tcsNotifications, 0);
      expect(feed.latestTick('RELIANCE').direction, PriceDirection.down);
    });
  });
}
