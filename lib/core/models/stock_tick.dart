import 'package:flutter/foundation.dart';
import 'money.dart';

enum PriceDirection { up, down, unchanged }

@immutable
class StockTick {
  const StockTick({
    required this.symbol,
    required this.ltp,
    required this.openPrice,
    required this.previousPrice,
    required this.direction,
    required this.sequence,
  });

  final String symbol;
  final Money ltp;
  final Money openPrice;
  final Money previousPrice;
  final PriceDirection direction;
  final int sequence;

  Money get change => ltp - openPrice;

  double get changePercent {
    if (openPrice.paise == 0) return 0.0;
    return (change.paise / openPrice.paise) * 100.0;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockTick &&
          other.symbol == symbol &&
          other.ltp == ltp &&
          other.openPrice == openPrice &&
          other.previousPrice == previousPrice &&
          other.direction == direction &&
          other.sequence == sequence);

  @override
  int get hashCode =>
      Object.hash(symbol, ltp, openPrice, previousPrice, direction, sequence);
}
