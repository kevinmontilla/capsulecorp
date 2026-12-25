import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'storage_service.dart';
import '../../data/models/exercise_model.dart';
import '../../data/models/workout_session_model.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/repository/agenda_repository.dart';
import '../../data/repository/exercise_repository.dart';
import '../../data/repository/workout_repository.dart';
import '../utils/sync_merger.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  FirebaseAuth? _auth;
  FirebaseFirestore? _db;
  bool _isInitialized = false;

  // En web se inicializa al construirse y falla sin clientId; allí se usa el
  // popup de Firebase, así que solo se crea si hace falta (móvil).
  // `serverClientId` es el cliente web del proyecto: sin él, Android no entrega
  // el idToken que Firebase necesita. Es un identificador público.
  late final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId:
        '612617568175-kv1tp0pde1a1dfoenrgvj75eebei65aa.apps.googleusercontent.com',
  );
  
  final _syncUpdateController = StreamController<String>.broadcast();
  Stream<String> get onSyncUpdate => _syncUpdateController.stream;
  
  // Subscriptions
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _exercisesSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sessionsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _routinesSub;

  User? get currentUser => _auth?.currentUser;
  Stream<User?> get authChanges => _auth?.authStateChanges() ?? const Stream.empty();
  bool get isAnonymous => currentUser?.isAnonymous ?? true;

  Future<void> init() async {
    if (_isInitialized) return;
    
    try {
      _auth = FirebaseAuth.instance;
      _db = FirebaseFirestore.instance;
      // Copia local de la nube: las escrituras sin red quedan en cola y se
      // envían solas al volver la conexión (en web viene desactivado).
      _db!.settings = const Settings(persistenceEnabled: true);
    } catch (e) {
      debugPrint("Firebase not initialized yet. SyncService disabled: $e");
      return;
    }
    
    // 1. Auth State Listener
    _auth?.authStateChanges().listen((User? user) {
      if (user != null) {
        debugPrint("User detected: ${user.uid} (Anon: ${user.isAnonymous})");
        _flushPending(user);
        _migrateLocalToCloud();
        _startListeners();
      } else {
        // If logged out, sign in anonymously again to keep app working
        debugPrint("User logged out. Re-authenticating anonymously...");
        _signInAnonymously();
      }
    });

    // 2. Al volver la red, reintenta la identidad si arrancamos sin ella.
    // No se espera a la red: la app tiene que abrir igual sin conexión.
    Connectivity().onConnectivityChanged.listen((result) {
      final online = !result.contains(ConnectivityResult.none);
      if (online != isOnline.value) isOnline.value = online;
      if (online && _auth?.currentUser == null) _signInAnonymously();
    });
    unawaited(Connectivity().checkConnectivity().then((result) {
      isOnline.value = !result.contains(ConnectivityResult.none);
    }).catchError((Object _) {}));

    _isInitialized = true;
  }
  
  final ValueNotifier<bool> isOnline = ValueNotifier(true);

  bool _signingIn = false;

  Future<void> _signInAnonymously() async {
    if (_signingIn) return;
    _signingIn = true;
    try {
      await _auth?.signInAnonymously();
    } catch (e) {
      debugPrint("Sin identidad en la nube por ahora: $e");
    } finally {
      _signingIn = false;
    }
  }

  // --- Cambios hechos sin identidad (primer uso sin conexión) ---

  static const _pendingMetaKey = 'pending_metadata';
  static const _pendingDeleteKey = 'pending_deletes';

  List<String> _pending(String key) {
    final raw = StorageService().getString(key);
    return raw == null ? [] : List<String>.from(jsonDecode(raw));
  }

  void _addPending(String key, String value) {
    final list = _pending(key);
    if (list.contains(value)) return;
    StorageService().setString(key, jsonEncode([...list, value]));
  }

  /// Sube lo pendiente ANTES de escuchar la nube, para que la primera
  /// lectura ya incluya estos cambios y no los pise.
  void _flushPending(User user) {
    final storage = StorageService();
    final root = _db!.collection('users').doc(user.uid);
    for (final path in _pending(_pendingDeleteKey)) {
      final i = path.indexOf('/');
      root.collection(path.substring(0, i)).doc(path.substring(i + 1)).delete();
    }
    storage.remove(_pendingDeleteKey);
    for (final key in _pending(_pendingMetaKey)) {
      final value = storage.getRaw(key);
      if (value != null) pushMetadata(key, value);
    }
    storage.remove(_pendingMetaKey);
  }

  Future<void> _delete(String collection, String id) async {
    if (_hasNoUser) {
      _addPending(_pendingDeleteKey, '$collection/$id');
      return;
    }
    try {
      await _db!.collection('users').doc(_auth!.currentUser!.uid)
          .collection(collection).doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting $collection/$id: $e");
    }
  }

  bool get _hasNoUser => _auth?.currentUser == null || _db == null;

  // --- Auth Actions ---
  
  String? lastAuthError;

  Future<UserCredential?> signInWithGoogle() async {
     lastAuthError = null;
     if (_auth == null) {
       lastAuthError = "La nube no está disponible. Cierra la app y vuelve a abrirla con internet.";
       return null;
     }

     try {
       UserCredential? credential;

       if (kIsWeb) {
          final GoogleAuthProvider googleProvider = GoogleAuthProvider();
          final currentUser = _auth?.currentUser;
          
          if (currentUser != null && currentUser.isAnonymous) {
             try {
                credential = await currentUser.linkWithPopup(googleProvider);
             } on FirebaseAuthException catch (e) {
                if (e.code == 'credential-already-in-use') {
                   // Force migration of local anonymous data to the existing Google account
                   final storage = StorageService();
                   await storage.setBool('exercises_migrated', false);
                   await storage.setBool('sessions_migrated', false);
                   await storage.setBool('routines_migrated', false);
                   await storage.setBool('weight_migrated', false);
                   
                   credential = await _auth!.signInWithPopup(googleProvider);
                } else {
                   rethrow;
                }
             }
          } else {
             credential = await _auth!.signInWithPopup(googleProvider);
          }
       } else {
          final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
          if (googleUser == null) {
              lastAuthError = "No elegiste ninguna cuenta.";
              return null;
          }
          final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
          if (googleAuth.idToken == null && googleAuth.accessToken == null) {
              lastAuthError = "Google no devolvió la identificación. Inténtalo otra vez.";
              return null;
          }
          final AuthCredential cred = GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          );
          
          final currentUser = _auth?.currentUser;
          if (currentUser != null && currentUser.isAnonymous) {
             try {
                credential = await currentUser.linkWithCredential(cred);
             } on FirebaseAuthException catch (e) {
                 if (e.code == 'credential-already-in-use') {
                   final storage = StorageService();
                   await storage.setBool('exercises_migrated', false);
                   await storage.setBool('sessions_migrated', false);
                   await storage.setBool('routines_migrated', false);
                   await storage.setBool('weight_migrated', false);
                   
                   credential = await _auth!.signInWithCredential(cred);
                 } else {
                   rethrow;
                 }
             }
          } else {
             credential = await _auth!.signInWithCredential(cred);
          }
       }

       // SYNC PROFILE DATA
       if (credential.user != null) {
          final user = credential.user!;
          for (var profile in user.providerData) {
            if (profile.providerId == 'google.com') {
               bool updated = false;
               if (user.displayName == null || user.displayName!.isEmpty) {
                  await user.updateDisplayName(profile.displayName);
                  updated = true;
               }
               if (user.photoURL == null) {
                  await user.updatePhotoURL(profile.photoURL);
                  updated = true;
               }
               if (updated) {
                 await user.reload();
               }
               break;
            }
          }
       }
       
       return credential;
     } catch (e) {
       lastAuthError = e.toString();
       debugPrint("Google Sign In Error: $e");
       return null;
     }
  }

  Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        await _googleSignIn.signOut();
      }
    } catch (e) {
      debugPrint("Error signing out of Google: $e");
    }
    await _auth?.signOut();
    AgendaRepository.clearCache();
    ExerciseRepository().clearCache();
    WorkoutRepository().clearCache();
    await StorageService().clearUserData();
  }

  // --- Migration ---
  Future<void> _migrateLocalToCloud() async {
    // ... existing implementation same ...
    final user = _auth?.currentUser;
    if (user == null || _db == null) return;
    
    final storage = StorageService();
    
    // Check flags. Note: If we switch users, we probably shouldn't auto-migrate 
    // strictly based on local boolean, as that might merge different user's data?
    // For now, we assume "Device Owner" wants their data on whatever account they use.
    // Ideally we reset these flags on logout? 
    // Let's keep simpler logic for now.
    
    // A. Migrate Exercises
    if (storage.getBool('exercises_migrated') != true) {
      final exercisesJson = storage.getString(StorageService.exerciseKey);
      if (exercisesJson != null) {
         try {
           final List<dynamic> decoded = jsonDecode(exercisesJson);
           final exercises = decoded.map((e) => ExerciseModel.fromJson(e)).toList();
           
           final batch = _db!.batch();
           for (var ex in exercises) {
              final ref = _db!.collection('users').doc(user.uid).collection('exercises').doc(ex.id);
              batch.set(ref, ex.toJson());
           }
           await batch.commit();
           await storage.setBool('exercises_migrated', true);
           debugPrint("Exercises migrated to Cloud (${user.uid}).");
         } catch (e) {
           debugPrint("Migration error (Exercises): $e");
         }
      }
    }
    
    // B. Migrate Workout Sessions
    if (storage.getBool('sessions_migrated') != true) {
      final sessionsJson = storage.getString(StorageService.sessionKey);
      if (sessionsJson != null) {
         try {
           final List<dynamic> decoded = jsonDecode(sessionsJson);
           final sessions = decoded.map((e) => WorkoutSessionModel.fromJson(e)).toList();
           
           final batch = _db!.batch();
           for (var s in sessions) {
              final ref = _db!.collection('users').doc(user.uid).collection('sessions').doc(s.id);
              batch.set(ref, s.toJson());
           }
           await batch.commit();
           await storage.setBool('sessions_migrated', true);
           debugPrint("Sessions migrated to Cloud (${user.uid}).");
         } catch (e) {
           debugPrint("Migration error (Sessions): $e");
         }
      }
    }

    // C. Migrate Routines
    if (storage.getBool('routines_migrated') != true) {
      final routinesJson = storage.getString('routines_v1');
      if (routinesJson != null) {
         try {
           final List<dynamic> decoded = jsonDecode(routinesJson);
           final batch = _db!.batch();
           for (var r in decoded) {
              final ref = _db!.collection('users').doc(user.uid).collection('routines').doc(r['id']);
              batch.set(ref, r);
           }
           await batch.commit();
           await storage.setBool('routines_migrated', true);
           debugPrint("Routines migrated to Cloud (${user.uid}).");
         } catch (e) {
           debugPrint("Migration error (Routines): $e");
         }
      }
    }

    // D. Migrate Weight Logs
    if (storage.getBool('weight_migrated') != true) {
      final weightJson = storage.getString('weight_log_v1');
      if (weightJson != null) {
         try {
           final List<dynamic> decoded = jsonDecode(weightJson);
           final batch = _db!.batch();
           for (var w in decoded) {
              final ref = _db!.collection('users').doc(user.uid).collection('weight_logs').doc(w['id']);
              batch.set(ref, w);
           }
           await batch.commit();
           await storage.setBool('weight_migrated', true);
           debugPrint("Weight logs migrated to Cloud (${user.uid}).");
         } catch (e) {
           debugPrint("Migration error (Weight logs): $e");
         }
      }
    }
  }

  // --- Push Methods ---
  Future<void> pushExercise(ExerciseModel exercise) async {
    final user = _auth?.currentUser;
    if (user == null || _db == null) {
      // Se subirá entero cuando haya identidad.
      await StorageService().setBool('exercises_migrated', false);
      return;
    }
    
    try {
      await _db!.collection('users').doc(user.uid)
          .collection('exercises').doc(exercise.id).set(exercise.toJson());
    } catch (e) {
      debugPrint("Error pushing exercise: $e");
    }
  }

  Future<void> pushSession(WorkoutSessionModel session) async {
    final user = _auth?.currentUser;
    if (user == null || _db == null) {
      // Se subirá entero cuando haya identidad.
      await StorageService().setBool('sessions_migrated', false);
      return;
    }

    try {
      await _db!.collection('users').doc(user.uid)
          .collection('sessions').doc(session.id).set(session.toJson());
    } catch (e) {
      debugPrint("Error pushing session: $e");
    }
  }

  Future<void> pushRoutine(Map<String, dynamic> routineJson) async {
    final user = _auth?.currentUser;
    if (user == null || _db == null) {
      // Se subirá entero cuando haya identidad.
      await StorageService().setBool('routines_migrated', false);
      return;
    }

    try {
      await _db!.collection('users').doc(user.uid)
          .collection('routines').doc(routineJson['id']).set(routineJson);
    } catch (e) {
      debugPrint("Error pushing routine: $e");
    }
  }

  Future<void> pushWeightLog(Map<String, dynamic> weightJson) async {
    final user = _auth?.currentUser;
    if (user == null || _db == null) {
      // Se subirá entero cuando haya identidad.
      await StorageService().setBool('weight_migrated', false);
      return;
    }

    try {
      await _db!.collection('users').doc(user.uid)
          .collection('weight_logs').doc(weightJson['id']).set(weightJson);
    } catch (e) {
      debugPrint("Error pushing weight log: $e");
    }
  }

  Future<void> deleteRoutine(String id) => _delete('routines', id);
  Future<void> deleteWeightLog(String id) => _delete('weight_logs', id);
  Future<void> deleteSession(String id) => _delete('sessions', id);

  /// Mientras lo local no haya terminado de subir, la nube se une a lo local
  /// en vez de sustituirlo.
  List<Map<String, dynamic>> _reconcile(
    String key,
    String flag,
    QuerySnapshot<Map<String, dynamic>> snapshot, {
    bool exercises = false,
  }) {
    final cloud = snapshot.docs.map((d) => d.data()).toList();
    final storage = StorageService();
    if (storage.getBool(flag) == true) return cloud;
    final local = SyncMerger.decodeList(storage.getString(key));
    return exercises
        ? SyncMerger.exercises(local, cloud)
        : SyncMerger.byId(local, cloud);
  }

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _weightSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _metadataSub;

  Future<void> pushMetadata(String key, dynamic value) async {
    final user = _auth?.currentUser;
    if (user == null || _db == null) {
      _addPending(_pendingMetaKey, key);
      return;
    }
    try {
      await _db!.collection('users').doc(user.uid).collection('metadata').doc('general').set({
        key: value
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error pushing metadata: $e");
    }
  }

  // --- Listeners (One-way Cloud -> Local) ---
  void _startListeners() {
    final user = _auth?.currentUser;
    if (user == null || _db == null) return;
    
    // Cancel old subs
    _exercisesSub?.cancel();
    _sessionsSub?.cancel();
    _routinesSub?.cancel();
    _weightSub?.cancel();
    _metadataSub?.cancel();

    debugPrint("Starting listeners for ${user.uid}...");

    // Listen to Exercises
    _exercisesSub = _db!.collection('users').doc(user.uid).collection('exercises').snapshots().listen((snapshot) {
      try {
        final exercises = _reconcile(StorageService.exerciseKey, 'exercises_migrated', snapshot, exercises: true).map(ExerciseModel.fromJson).toList();
          if (exercises.isNotEmpty) {
               final jsonStr = jsonEncode(exercises.map((e) => e.toJson()).toList());
               StorageService().setString(StorageService.exerciseKey, jsonStr);
               ExerciseRepository().clearCache();
               _syncUpdateController.add(StorageService.exerciseKey);
             debugPrint("Local exercises updated from Cloud.");
          }
      } catch (e) {
        debugPrint("Listener error (Exercises): $e");
      }
    });

    // Listen to Sessions
    _sessionsSub = _db!.collection('users').doc(user.uid).collection('sessions').snapshots().listen((snapshot) {
      try {
        final sessions = _reconcile(StorageService.sessionKey, 'sessions_migrated', snapshot).map(WorkoutSessionModel.fromJson).toList();
          if (sessions.isNotEmpty) {
               final jsonStr = jsonEncode(sessions.map((e) => e.toJson()).toList());
               StorageService().setString(StorageService.sessionKey, jsonStr);
               WorkoutRepository().clearCache();
               _syncUpdateController.add(StorageService.sessionKey);
             debugPrint("Local sessions updated from Cloud.");
          }
      } catch (e) {
        debugPrint("Listener error (Sessions): $e");
      }
    });

    // Listen to Routines
    _routinesSub = _db!.collection('users').doc(user.uid).collection('routines').snapshots().listen((snapshot) {
      try {
        final routines = _reconcile('routines_v1', 'routines_migrated', snapshot);
          if (routines.isNotEmpty) {
               final jsonStr = jsonEncode(routines);
               StorageService().setString('routines_v1', jsonStr);
               AgendaRepository.clearCache();
               _syncUpdateController.add('routines_v1');
             debugPrint("Local routines updated from Cloud.");
          }
      } catch (e) {
        debugPrint("Listener error (Routines): $e");
      }
    });

    // Listen to Weight Logs
    _weightSub = _db!.collection('users').doc(user.uid).collection('weight_logs').snapshots().listen((snapshot) {
      try {
        final weightLogs = _reconcile('weight_log_v1', 'weight_migrated', snapshot);
          if (weightLogs.isNotEmpty) {
             final jsonStr = jsonEncode(weightLogs);
             StorageService().setString('weight_log_v1', jsonStr);
             _syncUpdateController.add('weight_log_v1');
             debugPrint("Local weight logs updated from Cloud.");
          }
      } catch (e) {
        debugPrint("Listener error (Weight Logs): $e");
      }
    });

    // Listen to Metadata
    _metadataSub = _db!.collection('users').doc(user.uid).collection('metadata').doc('general').snapshots().listen((snapshot) {
      try {
        if (snapshot.exists && snapshot.data() != null) {
          final data = snapshot.data()!;
          data.forEach((key, value) async {
             final prefs = await SharedPreferences.getInstance();
             if (key == 'user_rewards_v1' && value is String) {
               final current = StorageService().getString(key);
               final merged = SyncMerger.ledger(current, value);
               if (merged != current) {
                  await prefs.setString(key, merged);
                  _syncUpdateController.add(key);
               }
               if (merged != value) pushMetadata(key, merged);
             } else if (value is String) {
               final current = StorageService().getString(key);
               if (current != value) {
                  await prefs.setString(key, value);
                  _syncUpdateController.add(key);
               }
             } else if (value is bool) {
               final current = StorageService().getBool(key);
               if (current != value) {
                  await prefs.setBool(key, value);
                  _syncUpdateController.add(key);
               }
             } else if (value is int) {
               final current = StorageService().getInt(key);
               if (current != value) {
                  await prefs.setInt(key, value);
                  _syncUpdateController.add(key);
               }
             } else if (value is double) {
               final current = StorageService().getDouble(key);
               if (current != value) {
                  await prefs.setDouble(key, value);
                  _syncUpdateController.add(key);
               }
             } else if (value is num) {
               final current = StorageService().getDouble(key);
               if (current != value.toDouble()) {
                  await prefs.setDouble(key, value.toDouble());
                  _syncUpdateController.add(key);
               }
             }
          });
          debugPrint("Local metadata updated from Cloud.");
        }
      } catch (e) {
        debugPrint("Listener error (Metadata): $e");
      }
    });
  }
}

