import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/holding.dart';
import '../core/models/money.dart';
import '../core/models/order.dart';
import '../core/models/watchlist.dart';

abstract class KeyValueStore {
  String? getString(String key);
  Future<bool> setString(String key, String value);
  int? getInt(String key);
  Future<bool> setInt(String key, int value);
  Future<bool> remove(String key);
}

class SharedPrefsKeyValueStore implements KeyValueStore {
  SharedPrefsKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<bool> setString(String key, String value) => _prefs.setString(key, value);

  @override
  int? getInt(String key) => _prefs.getInt(key);

  @override
  Future<bool> setInt(String key, int value) => _prefs.setInt(key, value);

  @override
  Future<bool> remove(String key) => _prefs.remove(key);
}

class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _data = {};

  @override
  String? getString(String key) => _data[key] as String?;

  @override
  Future<bool> setString(String key, String value) async {
    _data[key] = value;
    return true;
  }

  @override
  int? getInt(String key) => _data[key] as int?;

  @override
  Future<bool> setInt(String key, int value) async {
    _data[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    _data.remove(key);
    return true;
  }
}

class StorageService {
  StorageService(this._store);

  static const _kWatchlists = 'trading_021_watchlists_v1';
  static const _kActiveWatchlistId = 'trading_021_active_watchlist_v1';
  static const _kWalletBalancePaise = 'trading_021_wallet_paise_v1';
  static const _kHoldings = 'trading_021_holdings_v1';
  static const _kOrders = 'trading_021_orders_v1';

  final KeyValueStore _store;

  List<Watchlist>? loadWatchlists() {
    final raw = _store.getString(_kWatchlists);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Watchlist.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final encoded = jsonEncode(watchlists.map((w) => w.toJson()).toList());
    await _store.setString(_kWatchlists, encoded);
  }

  String? loadActiveWatchlistId() => _store.getString(_kActiveWatchlistId);

  Future<void> saveActiveWatchlistId(String? id) async {
    if (id == null) {
      await _store.remove(_kActiveWatchlistId);
    } else {
      await _store.setString(_kActiveWatchlistId, id);
    }
  }

  Money? loadWalletBalance() {
    final paise = _store.getInt(_kWalletBalancePaise);
    return paise != null ? Money.fromPaise(paise) : null;
  }

  Future<void> saveWalletBalance(Money balance) async {
    await _store.setInt(_kWalletBalancePaise, balance.paise);
  }

  List<Holding> loadHoldings() {
    final raw = _store.getString(_kHoldings);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Holding.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveHoldings(List<Holding> holdings) async {
    final encoded = jsonEncode(holdings.map((h) => h.toJson()).toList());
    await _store.setString(_kHoldings, encoded);
  }

  List<TradeOrder> loadOrders() {
    final raw = _store.getString(_kOrders);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => TradeOrder.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveOrders(List<TradeOrder> orders) async {
    final encoded = jsonEncode(orders.map((o) => o.toJson()).toList());
    await _store.setString(_kOrders, encoded);
  }
}
