import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/services/storage_service.dart';
import 'package:trading_app_021/state/watchlist_controller.dart';

void main() {
  late InMemoryKeyValueStore store;
  late StorageService storage;
  late WatchlistController controller;

  setUp(() {
    store = InMemoryKeyValueStore();
    storage = StorageService(store);
    controller = WatchlistController(storage);
  });

  tearDown(() {
    controller.dispose();
  });

  group('WatchlistController CRUD, reorder, and persistence', () {
    test('seeds default watchlists on first launch', () {
      expect(controller.watchlists.length, 2);
      expect(controller.activeWatchlist, isNotNull);
    });

    test('creates, renames, reorders, removes stocks, and persists across restart', () {
      expect(controller.createWatchlist('IT Leaders'), isNull);
      final wl = controller.activeWatchlist!;
      expect(wl.name, 'IT Leaders');

      controller.addStock(wl.id, 'TCS');
      controller.addStock(wl.id, 'INFY');
      controller.addStock(wl.id, 'RELIANCE');
      expect(controller.activeWatchlist!.symbols, ['TCS', 'INFY', 'RELIANCE']);

      // Drag TCS (0) past RELIANCE (3 in ReorderableListView convention)
      controller.reorderStocks(wl.id, 0, 3);
      expect(controller.activeWatchlist!.symbols, ['INFY', 'RELIANCE', 'TCS']);

      controller.removeStock(wl.id, 'RELIANCE');
      expect(controller.activeWatchlist!.symbols, ['INFY', 'TCS']);

      expect(controller.renameWatchlist(wl.id, 'Tech Watch'), isNull);
      expect(controller.activeWatchlist!.name, 'Tech Watch');

      // Simulate restart
      final restored = WatchlistController(storage);
      expect(restored.activeWatchlist!.name, 'Tech Watch');
      expect(restored.activeWatchlist!.symbols, ['INFY', 'TCS']);
      restored.dispose();
    });

    test('deletes active watchlist and selects neighbor cleanly', () {
      final initialCount = controller.watchlists.length;
      final firstId = controller.watchlists.first.id;
      controller.deleteWatchlist(firstId);
      expect(controller.watchlists.length, initialCount - 1);
      expect(controller.activeWatchlist, isNotNull);
    });
  });
}
