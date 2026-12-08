import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../core/constants/stocks_catalog.dart';
import '../core/models/money.dart';
import '../core/models/stock_tick.dart';

/// Single source of truth for live market prices across the entire app.
///
/// Each of the 10 stocks has its own [ValueNotifier<StockTick>] so widgets
/// subscribe surgically to individual symbols and avoid unnecessary list-wide
/// rebuilds even under stress loads (50–100+ ticks/sec).
class MarketFeedService {
  MarketFeedService({
    int initialTicksPerSecondPerStock = 2,
    int? randomSeed,
    bool autoStart = true,
  })  : _ticksPerSecondPerStock = initialTicksPerSecondPerStock,
        _random = Random(randomSeed) {
    for (final stock in StocksCatalog.all) {
      _notifiers[stock.symbol] = ValueNotifier<StockTick>(
        StockTick(
          symbol: stock.symbol,
          ltp: stock.initialPrice,
          openPrice: stock.initialPrice,
          previousPrice: stock.initialPrice,
          direction: PriceDirection.unchanged,
          sequence: 0,
        ),
      );
    }
    if (autoStart) {
      start();
    }
  }

  final Random _random;
  final Map<String, ValueNotifier<StockTick>> _notifiers = {};

  /// Coalesced revision notifier for aggregate listeners (e.g. Holdings total
  /// P&L summary and dynamic P&L sort check). Fires once per timer batch.
  final ValueNotifier<int> batchRevision = ValueNotifier<int>(0);

  /// Observable feed configuration for debug/stress-test controls.
  final ValueNotifier<int> tickRateNotifier = ValueNotifier<int>(2);
  final ValueNotifier<bool> isRunningNotifier = ValueNotifier<bool>(false);

  Timer? _timer;
  int _ticksPerSecondPerStock;
  int _nextSymbolIndex = 0;
  int _totalTicksEmitted = 0;
  bool _disposed = false;

  int get ticksPerSecondPerStock => _ticksPerSecondPerStock;
  int get totalTicksPerSecond => _ticksPerSecondPerStock * StocksCatalog.all.length;
  int get totalTicksEmitted => _totalTicksEmitted;
  bool get isRunning => _timer != null;

  ValueListenable<StockTick> notifierFor(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier;
  }

  StockTick latestTick(String symbol) => notifierFor(symbol).value;

  void start() {
    if (_disposed) return;
    _timer?.cancel();
    tickRateNotifier.value = _ticksPerSecondPerStock;

    final totalPerSec = totalTicksPerSecond;
    // Cap timer frequency at 50 Hz (20 ms) and batch multiple ticks per frame
    // when stress testing at >50 ticks/sec so the UI thread stays responsive.
    const maxTimerHz = 50;
    final ticksPerBatch = (totalPerSec / maxTimerHz).ceil().clamp(1, 10);
    final timerHz = (totalPerSec / ticksPerBatch).round().clamp(1, maxTimerHz);
    final intervalMs = (1000 / timerHz).round().clamp(16, 1000);

    _timer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => _emitBatch(ticksPerBatch),
    );
    isRunningNotifier.value = true;
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    if (!_disposed) {
      isRunningNotifier.value = false;
    }
  }

  void toggleRunning() {
    if (isRunning) {
      pause();
    } else {
      start();
    }
  }

  void setTicksPerSecondPerStock(int ticksPerSec) {
    final clamped = ticksPerSec.clamp(1, 20);
    if (clamped == _ticksPerSecondPerStock && isRunning) return;
    _ticksPerSecondPerStock = clamped;
    tickRateNotifier.value = clamped;
    if (isRunning) {
      start();
    }
  }

  void _emitBatch(int count) {
    if (_disposed) return;
    final symbols = StocksCatalog.symbols;
    for (var i = 0; i < count; i++) {
      // Mix round-robin with slight jitter so every stock updates reliably
      // at the target average rate without starving any symbol.
      final symbol = symbols[_nextSymbolIndex % symbols.length];
      _nextSymbolIndex++;
      _emitTickFor(symbol);
    }
    batchRevision.value = batchRevision.value + 1;
  }

  void _emitTickFor(String symbol) {
    final notifier = _notifiers[symbol]!;
    final current = notifier.value;

    // Realistic NSE tick movement in 5-paise increments (~±0.05% to ±0.45%).
    final maxDeltaBps = 45; // 0.45%
    final deltaBps = _random.nextInt(maxDeltaBps * 2 + 1) - maxDeltaBps;
    var rawDeltaPaise = (current.ltp.paise * deltaBps) ~/ 10000;
    // Snap to 5-paise tick size; ensure non-zero move most of the time.
    rawDeltaPaise = (rawDeltaPaise ~/ 5) * 5;
    if (rawDeltaPaise == 0) {
      rawDeltaPaise = _random.nextBool() ? 5 : -5;
    }

    // Keep price within realistic intraday circuit band (±18% of open).
    final minPaise = (current.openPrice.paise * 82) ~/ 100;
    final maxPaise = (current.openPrice.paise * 118) ~/ 100;
    final nextPaise = (current.ltp.paise + rawDeltaPaise).clamp(minPaise, maxPaise);

    final direction = nextPaise > current.ltp.paise
        ? PriceDirection.up
        : (nextPaise < current.ltp.paise
            ? PriceDirection.down
            : PriceDirection.unchanged);

    _totalTicksEmitted++;
    notifier.value = StockTick(
      symbol: symbol,
      ltp: Money.fromPaise(nextPaise),
      openPrice: current.openPrice,
      previousPrice: current.ltp,
      direction: direction,
      sequence: current.sequence + 1,
    );
  }

  /// Deterministically sets a stock's LTP (used in unit/widget tests).
  @visibleForTesting
  void debugInjectTick(String symbol, Money newLtp) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    final current = notifier.value;
    final direction = newLtp > current.ltp
        ? PriceDirection.up
        : (newLtp < current.ltp ? PriceDirection.down : PriceDirection.unchanged);

    _totalTicksEmitted++;
    notifier.value = StockTick(
      symbol: symbol,
      ltp: newLtp,
      openPrice: current.openPrice,
      previousPrice: current.ltp,
      direction: direction,
      sequence: current.sequence + 1,
    );
    batchRevision.value = batchRevision.value + 1;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
    batchRevision.dispose();
    tickRateNotifier.dispose();
    isRunningNotifier.dispose();
  }
}
