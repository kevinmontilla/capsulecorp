import 'package:capsule_corp_training/core/config/theme/app_theme.dart';
import 'package:capsule_corp_training/core/services/storage_service.dart';
import 'package:capsule_corp_training/core/services/sync_service.dart';
import 'package:capsule_corp_training/presentation/screens/home_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'package:capsule_corp_training/presentation/providers/theme_provider.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    // Show splash immediately to indicate Dart is running
    runApp(const LoadingScreen());
    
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
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF4CAF50)), // Capsule Green
              SizedBox(height: 20),
              Text("INICIALIZANDO SISTEMAS...", style: TextStyle(color: Colors.white, fontFamily: 'monospace')),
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


class CapsuleCorpApp extends ConsumerWidget {
  const CapsuleCorpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Capsule Corp Training',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const HomeScreen(),
    );
  }
}
