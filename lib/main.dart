import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'cores/providers/auth_provider.dart';
import 'cores/providers/call_provider.dart';
import 'cores/providers/chat_provider.dart';
import 'cores/providers/connection_provider.dart';
import 'cores/providers/theme_provider.dart';
import 'cores/services/notification_service.dart';
import 'cores/services/supabase_service.dart';
import 'utils/constants.dart';
import 'utils/theme.dart';
import 'screens/splash/splash_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ///initialize env file
  await dotenv.load(fileName: ".env");
  ///initialize supabase
  await SupabaseService.initialize();
  ///initialize notifications
  await NotificationService.initialize();

  /// Initialize OneSignal
  if (!kIsWeb) {
    OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
    OneSignal.initialize(dotenv.env["ONE_SIGNAL_APP_ID"]!);
    await OneSignal.Notifications.requestPermission(true);
    await savePlayerIdToProfile();
  }

  runApp(const ChronicleApp());
}

class ChronicleApp extends StatelessWidget {
  const ChronicleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..loadCurrentProfile()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => ConnectionProvider()),
        ChangeNotifierProvider(create: (_) => CallProvider(navigatorKey)..startListening(),),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            navigatorKey: navigatorKey,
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

/// Saves this device's OneSignal subscription id to the logged-in user's
/// profile row, so the backend Edge Function knows where to push
/// notifications for them. Safe to call multiple times.
Future<void> savePlayerIdToProfile() async {
  if (kIsWeb) return;
  try {
    final playerId = OneSignal.User.pushSubscription.id;
    final userId = SupabaseService.currentUserId;
    if (playerId != null && userId != null) {
      await SupabaseService.client
          .from(SupabaseTables.profiles)
          .update({'onesignal_player_id': playerId}).eq('id', userId);
    }
  }
  catch (_) {}
}