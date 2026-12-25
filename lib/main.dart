import 'package:capsule_corp_training/core/services/exercise_catalog.dart';
import 'package:capsule_corp_training/core/config/theme/app_colors.dart';
import 'package:capsule_corp_training/core/config/theme/app_theme.dart';
import 'package:capsule_corp_training/presentation/widgets/ship_kit.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/core/services/sync_service.dart';
import 'package:capsule_corp_training/core/services/reward_service.dart';
import 'package:capsule_corp_training/presentation/screens/home_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';
import 'package:capsule_corp_training/presentation/providers/theme_provider.dart';
import 'package:capsule_corp_training/presentation/screens/onboarding_view.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// `--dart-define=LOCAL_ONLY=true` arranca sin tocar Firebase (pruebas).
const localOnly = bool.fromEnvironment('LOCAL_ONLY');

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    // Show splash immediately to indicate Dart is running
    runApp(const LoadingScreen());
    
    await initializeDateFormatting('es', null);
    await StorageService().init();

    // La nube es opcional: sin internet la app abre con los datos locales.
    if (!localOnly) {
      try {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
            .timeout(const Duration(seconds: 6));
        await SyncService().init();
      } catch (e) {
        debugPrint('Arranque sin nube: $e');
        SyncService().isOnline.value = false;
      }
    }
    await RewardService().protectStreak();
    // Se adelanta para que los nombres guardados salgan ya en español.
    ExerciseCatalog.load().ignore();
    
    runApp(const ProviderScope(child: CapsuleCorpApp()));
  } catch (e, stack) {
    // Failsafe for startup errors
    runApp(ErrorMessageApp(error: e.toString(), stack: stack.toString()));
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const Scaffold(
        backgroundColor: Color(0xFF131A27),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShipEmblem(size: 92),
              SizedBox(height: 28),
              SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                  backgroundColor: Color(0xFF26314A),
                  color: AppColors.actionOrange,
                  minHeight: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorMessageApp extends StatelessWidget {
  final String error;
  final String stack;
  const ErrorMessageApp({super.key, required this.error, required this.stack});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF131A27),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              const Text("La nave no ha podido arrancar", style: TextStyle(color: Colors.red, fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text(error, style: const TextStyle(color: Colors.white, fontSize: 16)),
              const SizedBox(height: 16),
              Text(stack, style: const TextStyle(color: Colors.grey, fontFamily: 'Roboto', fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}


class CapsuleCorpApp extends ConsumerStatefulWidget {
  const CapsuleCorpApp({super.key});

  @override
  ConsumerState<CapsuleCorpApp> createState() => _CapsuleCorpAppState();
}

class _CapsuleCorpAppState extends ConsumerState<CapsuleCorpApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WidgetsBinding.instance.scheduleFrame();
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Capsule Corp Training',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'), // Spanish
      ],
      home: const InitialScreenWrapper(),
    );
  }
}

class InitialScreenWrapper extends StatefulWidget {
  const InitialScreenWrapper({super.key});
  @override
  State<InitialScreenWrapper> createState() => _InitialScreenWrapperState();
}

class _InitialScreenWrapperState extends State<InitialScreenWrapper> {
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _isCompleted = StorageService().getBool('profile_completed') ?? false;
    
    // Auto-navigate if profile is synced from cloud
    SyncService().onSyncUpdate.listen((key) {
       if (key == 'profile_completed') {
          final val = StorageService().getBool('profile_completed') ?? false;
          if (val && !_isCompleted) {
             if (mounted) setState(() => _isCompleted = true);
          }
       }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCompleted) return const HomeScreen();
    return OnboardingView(
      onComplete: () {
        setState(() => _isCompleted = true);
      }
    );
  }
}
