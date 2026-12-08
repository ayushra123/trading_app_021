import 'package:flutter/foundation.dart';
import 'money.dart';

enum OrderSide { buy, sell }

@immutable
class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executedPrice,
    required this.totalValue,
    required this.timestamp,
  });

  factory TradeOrder.fromJson(Map<String, dynamic> json) {
    return TradeOrder(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: json['side'] == 'sell' ? OrderSide.sell : OrderSide.buy,
      quantity: json['quantity'] as int,
      executedPrice: Money.fromPaise(json['executedPricePaise'] as int),
      totalValue: Money.fromPaise(json['totalValuePaise'] as int),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final Money executedPrice;
  final Money totalValue;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'executedPricePaise': executedPrice.paise,
        'totalValuePaise': totalValue.paise,
        'timestamp': timestamp.toIso8601String(),
      };
}
