import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'cores/providers/auth_provider.dart';
import 'cores/providers/chat_provider.dart';
import 'cores/providers/theme_provider.dart';
import 'cores/services/notification_service.dart';
import 'cores/services/supabase_service.dart';
import 'utils/theme.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// Load .env file
  await dotenv.load(fileName: ".env");

  /// Supabase initialization
  await SupabaseService.initialize();

  /// Local notification initialization
  await NotificationService.initialize();

  // OneSignal only works on supported native platforms.
  // Skip it when running Flutter Web.
  if (!kIsWeb) {
    OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

    OneSignal.initialize(
      dotenv.env["ONE_SIGNAL_APP_ID"]!,
    );

    await OneSignal.Notifications.requestPermission(true);
  }

  runApp(const ChronicleApp());
}

class ChronicleApp extends StatelessWidget {
  const ChronicleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..loadCurrentProfile(),
        ),
        ChangeNotifierProvider(
          create: (_) => ChatProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Chronicle Chat',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}