import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/ddu_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/ordering_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/ddu/ddu_shell.dart';
import 'screens/employee/employee_shell.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'services/socket_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MealDeliveryApp());
}

class MealDeliveryApp extends StatelessWidget {
  const MealDeliveryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiService>(create: (_) => ApiService()),
        Provider<SocketService>(
          create: (_) => SocketService(),
          dispose: (_, service) => service.dispose(),
        ),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => LocaleProvider()..init(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (ctx) => AuthProvider(
            api: ctx.read<ApiService>(),
            socket: ctx.read<SocketService>(),
          )..init(),
        ),
        ChangeNotifierProvider<CartProvider>(
          create: (_) => CartProvider(),
        ),
        ChangeNotifierProvider<OrderingProvider>(
          create: (ctx) => OrderingProvider(
            api: ctx.read<ApiService>(),
            socket: ctx.read<SocketService>(),
            auth: ctx.read<AuthProvider>(),
          ),
        ),
        ChangeNotifierProvider<DduProvider>(
          create: (ctx) => DduProvider(
            api: ctx.read<ApiService>(),
            socket: ctx.read<SocketService>(),
            auth: ctx.read<AuthProvider>(),
          ),
        ),
      ],
      child: Consumer2<AuthProvider, LocaleProvider>(
        builder: (context, auth, localeProvider, _) {
          final isAr = localeProvider.isArabic;
          final strings = AppStrings(isAr);
          final title = (auth.settings.appName == 'Office Meal Delivery' && isAr)
              ? strings.defaultPortalName
              : auth.settings.appName;

          return MaterialApp(
            title: title,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildTheme(),
            locale: localeProvider.locale,
            supportedLocales: const [
              Locale('ar'),
              Locale('en'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            home: _buildHome(auth),
          );
        },
      ),
    );
  }

  Widget _buildHome(AuthProvider auth) {
    if (!auth.isInitialized) {
      return const Scaffold(
        backgroundColor: AppTheme.heroDarkStart,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.gold),
        ),
      );
    }

    final user = auth.user;
    if (user == null) {
      return const LoginScreen();
    }

    if (user.isAdmin) {
      return const AdminShell();
    }
    if (user.isDdu) {
      return const DduShell();
    }
    return const EmployeeShell();
  }
}
