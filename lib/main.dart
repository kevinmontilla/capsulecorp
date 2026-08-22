import 'package:capsule_corp_training/core/config/theme/app_theme.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/core/services/sync_service.dart';
import 'package:capsule_corp_training/presentation/screens/home_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';
import 'package:capsule_corp_training/presentation/providers/theme_provider.dart';
import 'package:capsule_corp_training/presentation/screens/onboarding_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    // Show splash immediately to indicate Dart is running
    runApp(const LoadingScreen());
    
    await initializeDateFormatting('es', null);
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    
    await StorageService().init();
    await SyncService().init();
    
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
      home: Scaffold(
        backgroundColor: const Color(0xFF1A1C23), // Deep dark slate
        body: Center(
          child: TweenAnimationBuilder(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1500),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.scale(
                  scale: 0.9 + (0.1 * value),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Capsule Logo
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFF26C0D), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF26C0D).withValues(alpha: 0.3 * value), 
                              blurRadius: 30 * value, 
                              spreadRadius: 2
                            )
                          ]
                        ),
                        child: const Center(
                          child: Icon(Icons.science, color: Color(0xFFF26C0D), size: 40),
                        ),
                      ),
                      const SizedBox(height: 40),
                      // Text
                      const Text(
                        "CAPSULE CORP",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 10,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Sleek Loader
                      SizedBox(
                        width: 120,
                        child: LinearProgressIndicator(
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF26C0D)),
                          minHeight: 2,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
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
        backgroundColor: Colors.black,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              const Text("SYSTEM FAILURE", style: TextStyle(color: Colors.red, fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text(error, style: const TextStyle(color: Colors.white, fontSize: 16)),
              const SizedBox(height: 16),
              Text(stack, style: const TextStyle(color: Colors.grey, fontFamily: 'monospace', fontSize: 10)),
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
