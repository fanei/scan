import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';
import 'providers/scan_provider.dart';
import 'providers/generate_provider.dart';
import 'providers/history_provider.dart';
import 'providers/batch_scan_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/rate_app_provider.dart';
import 'providers/premium_provider.dart';
import 'screens/scan/scan_screen.dart';
import 'screens/generate/generate_screen.dart';
import 'screens/history/history_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'widgets/rate_dialog.dart';
import 'config/app_theme.dart';

/// 应用主类
class SmartScanApp extends StatelessWidget {
  const SmartScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => ScanProvider()),
        ChangeNotifierProvider(create: (_) => GenerateProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider(create: (_) => BatchScanProvider()),
        ChangeNotifierProvider(create: (_) => RateAppProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => PremiumProvider()..initialize()),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) {
          return MaterialApp(
            title: 'SmartScan',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system,
            locale: localeProvider.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en', ''), Locale('zh', '')],
            home: const HomePage(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}

/// 主页（底部导航）
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  bool _isRateDialogShowing = false;
  bool _isHandlingBack = false;

  final List<Widget> _pages = const [
    ScanScreen(),
    GenerateScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  Future<bool> _onWillPop() async {
    // Prevent multiple simultaneous back press handling
    if (_isHandlingBack) return false;

    _isHandlingBack = true;

    try {
      // Check if we should show the rate dialog
      if (!_isRateDialogShowing) {
        _isRateDialogShowing = true;

        final provider = context.read<RateAppProvider>();
        final shouldShow = await provider.shouldShowDialog();

        if (shouldShow && mounted) {
          // Mark as shown
          await provider.markAsShown();
          provider.showDialog();

          if (mounted) {
            await showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => const RateDialog(),
            );

            provider.hideDialog();
            _isRateDialogShowing = false;
            _isHandlingBack = false;
            return false; // Don't exit yet
          }
        }

        _isRateDialogShowing = false;
      }

      // Allow exit
      _isHandlingBack = false;
      return true;
    } catch (e) {
      _isRateDialogShowing = false;
      _isHandlingBack = false;
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;

        final shouldExit = await _onWillPop();
        if (shouldExit && mounted) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _currentIndex, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.qr_code_scanner),
              label: l10n.scan,
            ),
            NavigationDestination(
              icon: const Icon(Icons.qr_code),
              label: l10n.generate,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history),
              label: l10n.history,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings),
              label: l10n.settings,
            ),
          ],
        ),
      ),
    );
  }
}
