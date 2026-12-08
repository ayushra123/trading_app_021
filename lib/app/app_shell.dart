import 'package:flutter/material.dart';
import '../features/holdings/holdings_screen.dart';
import '../features/market/market_screen.dart';
import '../features/watchlist/watchlist_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _goToMarket() {
    setState(() => _currentIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    // Switching tabs unmounts inactive screens so off-screen tickers do not
    // waste frames; re-mounting reads the latest live tick immediately from
    // MarketFeedService (never stale).
    final Widget body;
    switch (_currentIndex) {
      case 0:
        body = const MarketScreen();
        break;
      case 1:
        body = const WatchlistScreen();
        break;
      case 2:
        body = HoldingsScreen(onExploreMarket: _goToMarket);
        break;
      default:
        body = const MarketScreen();
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            selectedIcon: Icon(Icons.show_chart_rounded),
            label: 'Market',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Watchlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Holdings',
          ),
        ],
      ),
    );
  }
}
