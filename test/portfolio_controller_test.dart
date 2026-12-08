import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/models/money.dart';
import 'package:trading_app_021/core/models/order.dart';
import 'package:trading_app_021/services/market_feed_service.dart';
import 'package:trading_app_021/services/storage_service.dart';
import 'package:trading_app_021/state/portfolio_controller.dart';

void main() {
  late InMemoryKeyValueStore store;
  late StorageService storage;
  late MarketFeedService feed;
  late PortfolioController controller;

  setUp(() {
    store = InMemoryKeyValueStore();
    storage = StorageService(store);
    feed = MarketFeedService(autoStart: false, randomSeed: 42);
    controller = PortfolioController(storage: storage, marketFeed: feed);
  });

  tearDown(() {
    controller.dispose();
    feed.dispose();
  });

  group('PortfolioController validation and execution', () {
    test('rejects fractional, zero, negative, and empty quantities', () {
      final ltp = feed.latestTick('RELIANCE').ltp;
      for (final bad in ['', '0', '-5', '1.5', 'abc']) {
        final result = controller.validateOrder(
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          rawQuantity: bad,
          currentLtp: ltp,
        );
        expect(result.isValid, isFalse, reason: 'Expected "$bad" to be invalid');
      }
    });

    test('blocks buy when order value exceeds available margin', () {
      feed.debugInjectTick('TCS', const Money.fromPaise(400000)); // ₹4,000.00
      final res = controller.placeOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        rawQuantity: '300', // ₹12,00,000 > ₹10,00,000
      );
      expect(res.isSuccess, isFalse);
      expect(res.errorMessage, contains('Insufficient balance'));
      expect(controller.holdings, isEmpty);
    });

    test('executes buy, updates weighted average cost, and persists across restart', () {
      feed.debugInjectTick('INFY', const Money.fromPaise(100000)); // ₹1,000.00
      final first = controller.placeOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        rawQuantity: '10',
      );
      expect(first.isSuccess, isTrue);
      expect(
        controller.walletBalance,
        const Money.fromPaise(100000000 - 1000000),
      );

      feed.debugInjectTick('INFY', const Money.fromPaise(120000)); // ₹1,200.00
      final second = controller.placeOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        rawQuantity: '10',
      );
      expect(second.isSuccess, isTrue);

      final holding = controller.holdingFor('INFY')!;
      expect(holding.quantity, 20);
      expect(holding.avgCost, const Money.fromPaise(110000)); // ₹1,100.00
      expect(holding.totalInvested, const Money.fromPaise(2200000));
      expect(controller.orders.length, 2);

      // Simulate app restart using the same backing store
      final restored = PortfolioController(storage: storage, marketFeed: feed);
      expect(restored.walletBalance, controller.walletBalance);
      expect(restored.holdingFor('INFY')?.quantity, 20);
      expect(restored.holdingFor('INFY')?.avgCost, const Money.fromPaise(110000));
      expect(restored.orders.length, 2);
      restored.dispose();
    });

    test('blocks overselling and removes holding when sold to zero', () {
      feed.debugInjectTick('ITC', const Money.fromPaise(50000)); // ₹500.00
      controller.placeOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '5',
      );

      final oversell = controller.placeOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '6',
      );
      expect(oversell.isSuccess, isFalse);

      feed.debugInjectTick('ITC', const Money.fromPaise(55000)); // ₹550.00
      final fullSell = controller.placeOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '5',
      );
      expect(fullSell.isSuccess, isTrue);
      expect(controller.holdingFor('ITC'), isNull);
      expect(controller.holdings, isEmpty);
      // Realized ₹250.00 profit
      expect(
        controller.walletBalance,
        const Money.fromPaise(100000000 + 25000),
      );
    });
  });
}
