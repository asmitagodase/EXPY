import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/firebase_setup_screen.dart';
import 'features/authentication/login_screen.dart';
import 'features/authentication/splash_screen.dart';
import 'features/dashboard/main_shell_screen.dart';
import 'firebase_bootstrap.dart';
import 'providers/auth_provider.dart';
import 'providers/category_provider.dart';
import 'providers/income_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/user_provider.dart';

/// Root widget configuring theme, providers, and auth-based navigation.
class ExpyApp extends StatelessWidget {
  const ExpyApp({super.key, required this.firebaseResult});

  final FirebaseBootstrapResult firebaseResult;

  @override
  Widget build(BuildContext context) {
    if (!firebaseResult.isInitialized) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: FirebaseSetupScreen(errorMessage: firebaseResult.errorMessage),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppAuthProvider()),
        ChangeNotifierProxyProvider<AppAuthProvider, UserProvider>(
          create: (_) => UserProvider(),
          update: (_, auth, userProvider) =>
              (userProvider ?? UserProvider())..bindToUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, CategoryProvider>(
          create: (_) => CategoryProvider(),
          update: (_, auth, categoryProvider) =>
              (categoryProvider ?? CategoryProvider())..bindToUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, TransactionProvider>(
          create: (_) => TransactionProvider(),
          update: (_, auth, txnProvider) =>
              (txnProvider ?? TransactionProvider())..bindToUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AppAuthProvider, IncomeProvider>(
          create: (_) => IncomeProvider(),
          update: (_, auth, incomeProvider) =>
              (incomeProvider ?? IncomeProvider())..bindToUser(auth.userId),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AppAuthProvider>().status;

    switch (status) {
      case AuthStatus.initializing:
        return const SplashScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.authenticated:
        return const MainShellScreen();
    }
  }
}
