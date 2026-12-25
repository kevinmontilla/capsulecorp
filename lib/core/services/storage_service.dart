import 'package:shared_preferences/shared_preferences.dart';
import 'sync_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  late SharedPreferences _prefs;

  static const String exerciseKey = 'exercises_v1';
  static const String sessionKey = 'sessions_v1';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Set<String> get keys => _prefs.getKeys();

  Object? getRaw(String key) => _prefs.get(key);

  // Generic Getters/Setters
  // Los valores que llegan de la nube pueden cambiar de tipo: la web sube 70.0
  // como entero y Android lo guarda así. Por eso se convierte al leer, en vez
  // de usar los lectores estrictos de SharedPreferences, que lanzan un error.
  String? getString(String key) => _prefs.get(key)?.toString();
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
    if (key == 'gravity_checklist_v1' || key == 'favorite_exercises' || key.startsWith('user_') || key == 'profile_completed') {
      _tryPushMetadata(key, value);
    }
  }
  
  bool? getBool(String key) => _prefs.getBool(key);
  Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
    if (key == 'profile_completed' || key.startsWith('user_')) {
      _tryPushMetadata(key, value);
    }
  }

  int? getInt(String key) => switch (_prefs.get(key)) {
        final num n => n.toInt(),
        _ => null,
      };
  Future<void> setInt(String key, int value) async {
    await _prefs.setInt(key, value);
    if (key.startsWith('day_status_')) {
      _tryPushMetadata(key, value);
    }
  }

  double? getDouble(String key) => switch (_prefs.get(key)) {
        final num n => n.toDouble(),
        final String s => double.tryParse(s),
        _ => null,
      };

  Future<void> setDouble(String key, double value) async {
    await _prefs.setDouble(key, value);
    if (key.startsWith('user_')) {
      _tryPushMetadata(key, value);
    }
  }

  Future<void> remove(String key) => _prefs.remove(key);

  void _tryPushMetadata(String key, dynamic value) {
    try {
       SyncService().pushMetadata(key, value);
    } catch (e) { }
  }

  Future<void> clearUserData() async {
    final theme = _prefs.getString('theme_mode');
    await _prefs.clear();
    if (theme != null) {
      await _prefs.setString('theme_mode', theme);
    }
  }
}
