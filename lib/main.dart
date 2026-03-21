import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens/create_estimate_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/session_flow_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const OdontoPresupuestoApp());
}

class OdontoPresupuestoApp extends StatelessWidget {
  const OdontoPresupuestoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B7A75),
      brightness: Brightness.light,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PresDent',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF5F7F8),
        appBarTheme: const AppBarTheme(centerTitle: false),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
      ),
      home: SessionFlowScreen(
        onSessionReady: (selection) {
          return MainShell(
            doctorName: selection.doctor.name,
            selectedPatientId: selection.patient.id,
            selectedPatientName: selection.patient.name,
          );
        },
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final String doctorName;
  final int? selectedPatientId;
  final String selectedPatientName;

  const MainShell({
    super.key,
    required this.doctorName,
    required this.selectedPatientId,
    required this.selectedPatientName,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  static const _clinicLogoAssetCandidates = [
    'assets/images/LOGO PERFIL WHATSAPP 3.png',
    'assets/images/app_icon.png',
  ];

  Widget _buildClinicLogo() {
    return Container(
      width: 34,
      height: 34,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Image.asset(
        _clinicLogoAssetCandidates.first,
        fit: BoxFit.contain,
        errorBuilder: (_, error, stackTrace) => Image.asset(
          _clinicLogoAssetCandidates.last,
          fit: BoxFit.contain,
          errorBuilder: (_, fallbackError, fallbackStackTrace) => const Icon(Icons.local_hospital, size: 18),
        ),
      ),
    );
  }

  void _openNewEstimate() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateEstimateScreen(
          initialPatientId: widget.selectedPatientId,
        ),
      ),
    );
    setState(() {});
  }

  Future<void> _goBackToSessionFlow() async {
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SessionFlowScreen(
          onSessionReady: (selection) {
            return MainShell(
              doctorName: selection.doctor.name,
              selectedPatientId: selection.patient.id,
              selectedPatientName: selection.patient.name,
            );
          },
        ),
      ),
    );
  }

  Future<bool> _handleBackPressed() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false;
    }

    await _goBackToSessionFlow();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onRefreshParent: () => setState(() {})),
      HistoryScreen(onRefreshParent: () => setState(() {})),
      const SettingsScreen(),
    ];

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPressed();
      },
      child: Scaffold(
        body: screens[_currentIndex],
        floatingActionButton: _currentIndex == 2
            ? null
            : FloatingActionButton.extended(
                onPressed: _openNewEstimate,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo presupuesto'),
              ),
        appBar: AppBar(
          title: Row(
            children: [
              _buildClinicLogo(),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Doctor: ${widget.doctorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Paciente: ${widget.selectedPatientName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Historial',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Ajustes',
            ),
          ],
        ),
      ),
    );
  }
}
