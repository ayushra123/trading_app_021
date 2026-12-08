import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/constants/stocks_catalog.dart';
import '../core/models/watchlist.dart';
import '../services/storage_service.dart';

class WatchlistController extends ChangeNotifier {
  WatchlistController(this._storage) {
    _load();
  }

  final StorageService _storage;
  List<Watchlist> _watchlists = [];
  String? _activeWatchlistId;

  List<Watchlist> get watchlists => List<Watchlist>.unmodifiable(_watchlists);

  String? get activeWatchlistId => _activeWatchlistId;

  Watchlist? get activeWatchlist {
    if (_watchlists.isEmpty) return null;
    for (final w in _watchlists) {
      if (w.id == _activeWatchlistId) return w;
    }
    return _watchlists.first;
  }

  void _load() {
    final saved = _storage.loadWatchlists();
    if (saved != null) {
      // Filter out any unknown symbols defensively.
      _watchlists = saved
          .map(
            (w) => w.copyWith(
              symbols: w.symbols
                  .where((s) => StocksCatalog.bySymbol.containsKey(s))
                  .toList(),
            ),
          )
          .toList();
    } else {
      _watchlists = const [
        Watchlist(
          id: 'wl_default_core',
          name: 'Nifty Core',
          symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'],
        ),
        Watchlist(
          id: 'wl_default_banking',
          name: 'Banking',
          symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
      ];
      unawaited(_storage.saveWatchlists(_watchlists));
    }

    final savedActiveId = _storage.loadActiveWatchlistId();
    if (savedActiveId != null &&
        _watchlists.any((w) => w.id == savedActiveId)) {
      _activeWatchlistId = savedActiveId;
    } else {
      _activeWatchlistId = _watchlists.isNotEmpty ? _watchlists.first.id : null;
    }
  }

  void selectWatchlist(String id) {
    if (_activeWatchlistId == id) return;
    if (!_watchlists.any((w) => w.id == id)) return;
    _activeWatchlistId = id;
    unawaited(_storage.saveActiveWatchlistId(id));
    notifyListeners();
  }

  String? createWatchlist(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return 'Watchlist name cannot be empty.';
    if (_watchlists.any((w) => w.name.toLowerCase() == name.toLowerCase())) {
      return 'A watchlist named "$name" already exists.';
    }

    final newWatchlist = Watchlist(
      id: 'wl_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      symbols: const [],
    );
    _watchlists = [..._watchlists, newWatchlist];
    _activeWatchlistId = newWatchlist.id;
    _persist();
    notifyListeners();
    return null;
  }

  String? renameWatchlist(String id, String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return 'Watchlist name cannot be empty.';
    if (_watchlists.any(
      (w) => w.id != id && w.name.toLowerCase() == name.toLowerCase(),
    )) {
      return 'A watchlist named "$name" already exists.';
    }

    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index == -1) return 'Watchlist not found.';

    final updated = List<Watchlist>.of(_watchlists);
    updated[index] = updated[index].copyWith(name: name);
    _watchlists = updated;
    _persist();
    notifyListeners();
    return null;
  }

  void deleteWatchlist(String id) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index == -1) return;

    final updated = List<Watchlist>.of(_watchlists)..removeAt(index);
    _watchlists = updated;

    if (_activeWatchlistId == id) {
      if (_watchlists.isEmpty) {
        _activeWatchlistId = null;
      } else {
        final nextIndex = index.clamp(0, _watchlists.length - 1);
        _activeWatchlistId = _watchlists[nextIndex].id;
      }
    }
    _persist();
    notifyListeners();
  }

  void addStock(String watchlistId, String symbol) {
    if (!StocksCatalog.bySymbol.containsKey(symbol)) return;
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;

    final current = _watchlists[index];
    if (current.symbols.contains(symbol)) return;

    final updated = List<Watchlist>.of(_watchlists);
    updated[index] = current.copyWith(symbols: [...current.symbols, symbol]);
    _watchlists = updated;
    _persist();
    notifyListeners();
  }

  void removeStock(String watchlistId, String symbol) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;

    final current = _watchlists[index];
    if (!current.symbols.contains(symbol)) return;

    final updated = List<Watchlist>.of(_watchlists);
    updated[index] = current.copyWith(
      symbols: current.symbols.where((s) => s != symbol).toList(),
    );
    _watchlists = updated;
    _persist();
    notifyListeners();
  }

  void reorderStocks(String watchlistId, int oldIndex, int newIndex) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;

    final symbols = List<String>.of(_watchlists[index].symbols);
    if (oldIndex < 0 || oldIndex >= symbols.length) return;
    var targetIndex = newIndex;
    if (targetIndex > oldIndex) {
      targetIndex -= 1;
    }
    if (targetIndex < 0 || targetIndex >= symbols.length || targetIndex == oldIndex) {
      return;
    }

    final moved = symbols.removeAt(oldIndex);
    symbols.insert(targetIndex, moved);

    final updated = List<Watchlist>.of(_watchlists);
    updated[index] = _watchlists[index].copyWith(symbols: symbols);
    _watchlists = updated;
    _persist();
    notifyListeners();
  }

  void _persist() {
    unawaited(_storage.saveWatchlists(_watchlists));
    unawaited(_storage.saveActiveWatchlistId(_activeWatchlistId));
  }
}
