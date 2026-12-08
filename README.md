# 021 Trading App (Flutter)

A high-frequency simulated NSE trading app built in Flutter featuring a single-source-of-truth mock market data feed, persistent multi-watchlists, a live Buy/Sell market order ticket with exact integer-paise money arithmetic, and a real-time dynamically sorted portfolio holdings view.

## Quick Start

```bash
flutter pub get
flutter run
```

To run the unit and widget test suite:

```bash
flutter test
```

## Walkthrough Video

> Paste your walkthrough video link here before submitting:
> - **Demo Video:** _[Add Loom / Google Drive / YouTube link here]_

> **Note on platform runners:** If you cloned or extracted a source-only archive without `android/` / `ios/` / `web/` folders, run `flutter create . --platforms=android,ios,web` once (this generates platform runners matching your local Flutter stable SDK without overwriting `lib/`, `test/`, or `pubspec.yaml`), then run `flutter pub get && flutter run`.

## Features

1. **Live Market (Live Prices Mimic)**
   - Continuously streams realistic 5-paise price ticks for all 10 required NSE stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).
   - Brief green/red row flash animation on price uptick/downtick with tabular numerals (`FontFeature.tabularFigures()`) to prevent digit jitter.
   - Configurable tick-rate bar (`1/s`, `2/s`, `5/s = 50 ticks/s`, `10/s = 100 ticks/s` stress mode, plus Pause/Resume).

2. **Watchlists**
   - Create, rename, and delete multiple watchlists persisted via `SharedPreferences`.
   - Add/toggle stocks from the 10-stock picker, drag-to-reorder (`ReorderableListView.builder`), and remove stocks.
   - Strict per-symbol `ValueKey` + `ValueListenable` binding ensures reordered rows never display stale ticks and removed stocks immediately unsubscribe.
   - Multiple watchlists containing the same stock share the exact same live `ValueNotifier<StockTick>`.

3. **Buy/Sell Ticket**
   - Pre-filled when tapping any stock from Market, Watchlist, or Holdings.
   - Displays live LTP and real-time projected order value (`quantity × live LTP`).
   - Inline validation blocks empty, zero, negative, or fractional quantities, insufficient margin (Buy), and overselling beyond held quantity (Sell).
   - Executes atomically against the exact live LTP at submission time, navigates to an Order Confirmation receipt, and persists wallet balance (starting at ₹10,00,000.00), holdings, and order history across restarts.

4. **Holdings**
   - Live portfolio rows showing symbol, quantity, avg cost, LTP, current value, and P&L (₹ and %) with an aggregate top summary card (Total Invested, Current Value, Total P&L).
   - Sortable by **P&L** (default descending), **Symbol**, or **Current Value**; dynamically reorders when live ticks change relative rankings without rebuilding the list on unchanged ticks.
   - Exact integer-paise cost basis (`totalInvested`) guarantees the aggregate summary always equals the exact sum of individual rows at every tick.

## Architecture & Performance Decisions

```text
lib/
├── main.dart                     # App bootstrap (SharedPreferences + services)
├── app/                          # Theme, AppScope DI, AppShell bottom navigation
├── core/
│   ├── constants/stocks_catalog.dart
│   ├── models/                   # Money (int paise), StockTick, Watchlist, Holding, TradeOrder
│   └── utils/formatters.dart     # Indian digit grouping (₹10,00,000.00), % & timestamps
├── services/
│   ├── market_feed_service.dart  # Single source of truth, per-symbol ValueNotifiers
│   └── storage_service.dart      # SharedPreferences JSON persistence + KeyValueStore interface
├── state/
│   ├── watchlist_controller.dart
│   └── portfolio_controller.dart
└── features/
    ├── market/                   # Live Market screen, LivePriceTile, TickRateBar
    ├── watchlist/                # Watchlist screen, StockPickerSheet
    ├── order_ticket/             # BuySellSheet, OrderConfirmationScreen
    └── holdings/                 # Holdings screen, PortfolioSummaryCard, HoldingRow, OrderHistorySheet
```

- **Surgical Rebuilds Under Stress (50–100 ticks/sec):** `MarketFeedService` maintains one `ValueNotifier<StockTick>` per stock. Each `LivePriceTile` and `HoldingRow` is wrapped in a `RepaintBoundary` and listens *only* to its own symbol's notifier—updating `RELIANCE` never rebuilds `TCS` or sibling cells. At >50 ticks/sec, ticks are batched at 50 Hz (20 ms) to keep frame times smooth.
- **Zero Floating-Point Drift:** All monetary values are represented by an immutable `Money` value object storing exact integer paise (`₹1.00 = 100 paise`). `Holding` stores exact `totalInvested` paise so aggregate invested capital and aggregate P&L always match the exact sum of rows.
- **Zero External State/Codegen Overhead:** Uses Flutter's built-in `ValueNotifier` / `ChangeNotifier` / `InheritedWidget` and `shared_preferences` only—so `flutter pub get && flutter run` works cleanly on Flutter stable with zero extra setup.
