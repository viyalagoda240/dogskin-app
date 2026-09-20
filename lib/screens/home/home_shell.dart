import 'package:flutter/material.dart';

import '../dogs/dog_list_screen.dart';
import '../more/more_screen.dart';
import '../scans/history_screen.dart';
import 'home_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // keys let a tab be refreshed when the user comes back to it
  final _homeKey = GlobalKey<HomeScreenState>();
  final _dogsKey = GlobalKey<DogListScreenState>();
  final _historyKey = GlobalKey<HistoryScreenState>();

  void _select(int i) {
    setState(() => _index = i);
    switch (i) {
      case 0:
        _homeKey.currentState?.reload();
      case 1:
        _dogsKey.currentState?.reload();
      case 2:
        _historyKey.currentState?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: [
        HomeScreen(key: _homeKey, onOpenTab: _select),
        DogListScreen(key: _dogsKey),
        HistoryScreen(key: _historyKey),
        const MoreScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.pets_outlined), selectedIcon: Icon(Icons.pets), label: 'My dogs'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }
}
