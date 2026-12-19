import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'screens/issue_screen.dart';
import 'screens/records_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/verify_screen.dart';
import 'services/ledger.dart';
import 'theme.dart';
import 'widgets/common.dart';

void main() => runApp(VeriDocApp());

class VeriDocApp extends StatelessWidget {
  VeriDocApp({super.key, DocumentLedger? ledger}) : state = AppState(ledger: ledger);

  final AppState state;

  static const tabs = ['/', '/verify', '/issue', '/records', '/settings'];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VeriDoc',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      onGenerateRoute: (settings) {
        // Routes such as /verify/valid open the verify tab and check a bundled
        // sample, which keeps demos and screenshots reproducible.
        final parts = (settings.name ?? '/').split('/').where((p) => p.isNotEmpty).toList();
        final index = parts.isEmpty ? 0 : tabs.indexOf('/${parts.first}');
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => Shell(state: state, initialIndex: index < 0 ? 0 : index, sample: parts.length > 1 ? parts[1] : null),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state, this.initialIndex = 0, this.sample});

  final AppState state;
  final int initialIndex;
  final String? sample;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _index = widget.initialIndex;

  static const _titles = ['VeriDoc', 'Verify a document', 'Issue a document', 'Anchored records', 'Settings'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final pages = [
          HomeScreen(state: widget.state, onNavigate: (i) => setState(() => _index = i)),
          VerifyScreen(state: widget.state, autoSample: _index == widget.initialIndex ? widget.sample : null),
          IssueScreen(state: widget.state),
          RecordsScreen(state: widget.state),
          SettingsScreen(state: widget.state),
        ];
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(_titles[_index], style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: NetworkChip(name: widget.state.ledger.isLive ? 'Sepolia' : 'Demo', live: widget.state.ledger.isLive),
              ),
            ],
          ),
          body: SafeArea(child: pages[_index]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check_rounded), label: 'Verify'),
              NavigationDestination(icon: Icon(Icons.add_box_outlined), selectedIcon: Icon(Icons.add_box_rounded), label: 'Issue'),
              NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt_rounded), label: 'Records'),
              NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Settings'),
            ],
          ),
        );
      },
    );
  }
}
