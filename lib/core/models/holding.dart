import 'package:flutter/foundation.dart';
import 'money.dart';

/// Represents a currently held stock position.
///
/// Stores exact [totalInvested] in integer paise alongside [quantity] so that
/// aggregate invested capital and aggregate P&L always equal the exact sum of
/// individual holding rows without rounding drift.
@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalInvested,
  });

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: json['symbol'] as String,
      quantity: json['quantity'] as int,
      totalInvested: Money.fromPaise(json['totalInvestedPaise'] as int),
    );
  }

  final String symbol;
  final int quantity;
  final Money totalInvested;

  /// Rounded average cost per share in paise.
  Money get avgCost {
    if (quantity <= 0) return Money.zero;
    return Money.fromPaise((totalInvested.paise + (quantity ~/ 2)) ~/ quantity);
  }

  Money currentValue(Money ltp) => ltp * quantity;

  Money pnl(Money ltp) => currentValue(ltp) - totalInvested;

  double pnlPercent(Money ltp) {
    if (totalInvested.paise == 0) return 0.0;
    return (pnl(ltp).paise / totalInvested.paise) * 100.0;
  }

  /// Returns an updated holding after buying [buyQty] shares at [buyPrice].
  Holding afterBuy(int buyQty, Money buyPrice) {
    return Holding(
      symbol: symbol,
      quantity: quantity + buyQty,
      totalInvested: totalInvested + (buyPrice * buyQty),
    );
  }

  /// Returns an updated holding after selling [sellQty] shares, or null if
  /// the entire position is closed.
  Holding? afterSell(int sellQty) {
    final remainingQty = quantity - sellQty;
    if (remainingQty <= 0) return null;
    final costReducedPaise = (totalInvested.paise * sellQty) ~/ quantity;
    return Holding(
      symbol: symbol,
      quantity: remainingQty,
      totalInvested: Money.fromPaise(totalInvested.paise - costReducedPaise),
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'totalInvestedPaise': totalInvested.paise,
      };
}
