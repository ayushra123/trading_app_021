import 'package:flutter/foundation.dart';

@immutable
class Watchlist {
  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
  });

  factory Watchlist.fromJson(Map<String, dynamic> json) {
    final rawSymbols = json['symbols'] as List<dynamic>? ?? const [];
    return Watchlist(
      id: json['id'] as String,
      name: json['name'] as String,
      symbols: List<String>.unmodifiable(rawSymbols.map((e) => e.toString())),
    );
  }

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({
    String? name,
    List<String>? symbols,
  }) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      symbols: symbols != null ? List<String>.unmodifiable(symbols) : this.symbols,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'symbols': symbols,
      };
}
