import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'presentation/auth/providers/auth_provider.dart';
import 'presentation/auth/providers/theme_provider.dart';
import 'presentation/vault/providers/vault_provider.dart';
import 'presentation/vault/providers/steganography_provider.dart';
import 'presentation/profile/providers/profile_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0B1426),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const VaultApp());
}

class VaultApp extends StatelessWidget {
  const VaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => VaultProvider()),
        ChangeNotifierProvider(create: (_) => SteganographyProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, themeProvider, _) => MaterialApp.router(
          title: 'VAULT',
          debugShowCheckedModeBanner: false,
          theme: VaultTheme.lightTheme,
          darkTheme: VaultTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          routerConfig: VaultRouter.router,
        ),
      ),
    );
  }
}
