import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/config/server_config.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'presentation/auth/providers/auth_provider.dart';
import 'presentation/auth/providers/theme_provider.dart';
import 'presentation/vault/providers/steganography_provider.dart';
import 'presentation/profile/providers/profile_provider.dart';
import 'presentation/history/providers/history_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The embedded Python FastAPI backend (Chaquopy) is started natively on
  // app launch by VaultBackendService; it serves 127.0.0.1:8000 with no
  // external server, PC, or network dependency.
  await ServerConfig.initialize();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0B1426),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const VaultApp());
}

class VaultApp extends StatefulWidget {
  const VaultApp({super.key});
  @override
  State<VaultApp> createState() => _VaultAppState();
}

class _VaultAppState extends State<VaultApp> {
  late final AuthProvider _authProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider()..initialize();
    _router = VaultRouter.createRouter(_authProvider);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider(create: (_) => SteganographyProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, themeProvider, _) => MaterialApp.router(
          title: 'VAULT',
          debugShowCheckedModeBanner: false,
          theme: VaultTheme.lightTheme,
          darkTheme: VaultTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
