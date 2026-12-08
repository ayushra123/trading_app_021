import 'package:flutter/foundation.dart';
import '../models/money.dart';

@immutable
class StockInfo {
  const StockInfo({
    required this.symbol,
    required this.name,
    required this.sector,
    required this.initialPrice,
  });

  final String symbol;
  final String name;
  final String sector;
  final Money initialPrice;
}

class StocksCatalog {
  StocksCatalog._();

  static const List<StockInfo> all = [
    StockInfo(
      symbol: 'RELIANCE',
      name: 'Reliance Industries Ltd',
      sector: 'Energy & Telecom',
      initialPrice: Money.fromPaise(294550), // ₹2,945.50
    ),
    StockInfo(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      sector: 'IT Services',
      initialPrice: Money.fromPaise(412875), // ₹4,128.75
    ),
    StockInfo(
      symbol: 'INFY',
      name: 'Infosys Ltd',
      sector: 'IT Services',
      initialPrice: Money.fromPaise(186420), // ₹1,864.20
    ),
    StockInfo(
      symbol: 'HDFCBANK',
      name: 'HDFC Bank Ltd',
      sector: 'Banking',
      initialPrice: Money.fromPaise(172540), // ₹1,725.40
    ),
    StockInfo(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank Ltd',
      sector: 'Banking',
      initialPrice: Money.fromPaise(128460), // ₹1,284.60
    ),
    StockInfo(
      symbol: 'SBIN',
      name: 'State Bank of India',
      sector: 'Banking',
      initialPrice: Money.fromPaise(84235), // ₹842.35
    ),
    StockInfo(
      symbol: 'ITC',
      name: 'ITC Ltd',
      sector: 'FMCG',
      initialPrice: Money.fromPaise(49680), // ₹496.80
    ),
    StockInfo(
      symbol: 'LT',
      name: 'Larsen & Toubro Ltd',
      sector: 'Infrastructure',
      initialPrice: Money.fromPaise(364290), // ₹3,642.90
    ),
    StockInfo(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel Ltd',
      sector: 'Telecom',
      initialPrice: Money.fromPaise(163815), // ₹1,638.15
    ),
    StockInfo(
      symbol: 'AXISBANK',
      name: 'Axis Bank Ltd',
      sector: 'Banking',
      initialPrice: Money.fromPaise(117650), // ₹1,176.50
    ),
  ];

  static final Map<String, StockInfo> bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static final List<String> symbols = List<String>.unmodifiable(
    all.map((s) => s.symbol),
  );

  static StockInfo infoFor(String symbol) {
    final info = bySymbol[symbol];
    if (info == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return info;
  }
}
