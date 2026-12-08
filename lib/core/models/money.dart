import 'package:flutter/foundation.dart';

/// Immutable monetary value stored strictly in integer paise (1 INR = 100 paise)
/// to eliminate IEEE-754 floating-point drift across orders, averages, and P&L.
@immutable
class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  factory Money.fromRupees(double rupees) {
    return Money.fromPaise((rupees * 100).round());
  }

  static const Money zero = Money.fromPaise(0);

  final int paise;

  double get inRupees => paise / 100.0;

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money abs() => Money.fromPaise(paise.abs());
  Money operator -() => Money.fromPaise(-paise);

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator *(int multiplier) => Money.fromPaise(paise * multiplier);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Money && other.paise == paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money(paise: $paise)';
}
