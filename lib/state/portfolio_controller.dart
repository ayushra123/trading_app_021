import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/models/holding.dart';
import '../core/models/money.dart';
import '../core/models/order.dart';
import '../core/utils/formatters.dart';
import '../services/market_feed_service.dart';
import '../services/storage_service.dart';

@immutable
class OrderValidationResult {
  const OrderValidationResult.valid({
    required this.quantity,
    required this.orderValue,
  }) : errorMessage = null;

  const OrderValidationResult.invalid(this.errorMessage)
      : quantity = null,
        orderValue = null;

  final int? quantity;
  final Money? orderValue;
  final String? errorMessage;

  bool get isValid => errorMessage == null && quantity != null && orderValue != null;
}

@immutable
class OrderExecutionResult {
  const OrderExecutionResult.success(this.order) : errorMessage = null;
  const OrderExecutionResult.failure(this.errorMessage) : order = null;

  final TradeOrder? order;
  final String? errorMessage;

  bool get isSuccess => order != null;
}

class PortfolioController extends ChangeNotifier {
  PortfolioController({
    required StorageService storage,
    required MarketFeedService marketFeed,
  })  : _storage = storage,
        _marketFeed = marketFeed {
    _load();
  }

  /// Default starting virtual margin: ₹10,00,000.00.
  static const Money defaultStartingBalance = Money.fromPaise(100000000);

  final StorageService _storage;
  final MarketFeedService _marketFeed;

  Money _walletBalance = defaultStartingBalance;
  final Map<String, Holding> _holdings = {};
  List<TradeOrder> _orders = [];

  Money get walletBalance => _walletBalance;
  List<Holding> get holdings => List<Holding>.unmodifiable(_holdings.values);
  List<TradeOrder> get orders => List<TradeOrder>.unmodifiable(_orders);

  Holding? holdingFor(String symbol) => _holdings[symbol];
  int heldQuantity(String symbol) => _holdings[symbol]?.quantity ?? 0;

  void _load() {
    _walletBalance = _storage.loadWalletBalance() ?? defaultStartingBalance;
    _holdings.clear();
    for (final h in _storage.loadHoldings()) {
      if (h.quantity > 0) {
        _holdings[h.symbol] = h;
      }
    }
    _orders = _storage.loadOrders();
  }

  /// Validates an order against current balance (Buy) or held shares (Sell).
  OrderValidationResult validateOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
    required Money currentLtp,
  }) {
    final trimmed = rawQuantity.trim();
    if (trimmed.isEmpty) {
      return const OrderValidationResult.invalid('Enter a quantity.');
    }
    if (trimmed.contains('.') || trimmed.contains(',')) {
      return const OrderValidationResult.invalid(
        'Quantity must be a whole number (no fractions).',
      );
    }
    final qty = int.tryParse(trimmed);
    if (qty == null) {
      return const OrderValidationResult.invalid('Enter a valid whole number.');
    }
    if (qty <= 0) {
      return const OrderValidationResult.invalid(
        'Quantity must be greater than zero.',
      );
    }

    final orderValue = currentLtp * qty;

    if (side == OrderSide.buy) {
      if (orderValue > _walletBalance) {
        final shortfall = orderValue - _walletBalance;
        return OrderValidationResult.invalid(
          'Insufficient balance. Short by ${Formatters.formatInr(shortfall)}.',
        );
      }
    } else {
      final held = heldQuantity(symbol);
      if (held == 0) {
        return OrderValidationResult.invalid(
          'You do not hold any shares of $symbol to sell.',
        );
      }
      if (qty > held) {
        return OrderValidationResult.invalid(
          'Cannot sell $qty shares. You hold $held.',
        );
      }
    }

    return OrderValidationResult.valid(quantity: qty, orderValue: orderValue);
  }

  /// Executes a simulated market order at the exact live LTP at submission time.
  OrderExecutionResult placeOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
  }) {
    final liveLtp = _marketFeed.latestTick(symbol).ltp;
    final validation = validateOrder(
      symbol: symbol,
      side: side,
      rawQuantity: rawQuantity,
      currentLtp: liveLtp,
    );

    if (!validation.isValid) {
      return OrderExecutionResult.failure(
        validation.errorMessage ?? 'Invalid order.',
      );
    }

    final qty = validation.quantity!;
    final orderValue = validation.orderValue!;

    if (side == OrderSide.buy) {
      _walletBalance = _walletBalance - orderValue;
      final existing = _holdings[symbol];
      _holdings[symbol] = existing == null
          ? Holding(
              symbol: symbol,
              quantity: qty,
              totalInvested: orderValue,
            )
          : existing.afterBuy(qty, liveLtp);
    } else {
      _walletBalance = _walletBalance + orderValue;
      final existing = _holdings[symbol]!;
      final updated = existing.afterSell(qty);
      if (updated == null) {
        _holdings.remove(symbol);
      } else {
        _holdings[symbol] = updated;
      }
    }

    final order = TradeOrder(
      id: 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      symbol: symbol,
      side: side,
      quantity: qty,
      executedPrice: liveLtp,
      totalValue: orderValue,
      timestamp: DateTime.now(),
    );

    _orders = [order, ..._orders];
    _persist();
    notifyListeners();
    return OrderExecutionResult.success(order);
  }

  /// Resets wallet balance to ₹10,00,000.00 and clears holdings & order history.
  void resetPortfolio() {
    _walletBalance = defaultStartingBalance;
    _holdings.clear();
    _orders = [];
    _persist();
    notifyListeners();
  }

  void _persist() {
    unawaited(_storage.saveWalletBalance(_walletBalance));
    unawaited(_storage.saveHoldings(_holdings.values.toList()));
    unawaited(_storage.saveOrders(_orders));
  }
}
