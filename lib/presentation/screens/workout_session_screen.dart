import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/services/exercise_catalog.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/rest_alarm.dart';
import '../../core/services/reward_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/effort_calculator.dart';
import '../../data/models/exercise_model.dart';
import '../../data/models/routine_model.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/repository/exercise_repository.dart';
import '../../data/repository/workout_repository.dart';
import '../widgets/capsule_datapad_dialog.dart';
import '../widgets/companion_avatar.dart';
import '../widgets/ship_kit.dart';
import 'catalog_view.dart';
import 'ritual_screen.dart';

class WorkoutSetData {
  int reps;
  double weight;
  bool isCompleted;
  int durationSeconds;
  double km;

  /// Las de calentamiento no cuentan para volumen, récords ni poder.
  bool warmup;

  WorkoutSetData({
    required this.reps,
    required this.weight,
    this.isCompleted = false,
    this.durationSeconds = 0,
    this.km = 0,
    this.warmup = false,
  });

  Map<String, dynamic> toJson() => {'c': isCompleted, ...record()};

  /// Lo que se guarda en el historial.
  Map<String, dynamic> record() => {
        'r': reps,
        'w': weight,
        'd': durationSeconds,
        if (km > 0) 'k': km,
        if (warmup) 'm': true,
      };

  factory WorkoutSetData.fromJson(Map<String, dynamic> j) => WorkoutSetData(
        reps: (j['r'] as num).toInt(),
        weight: (j['w'] as num).toDouble(),
        isCompleted: j['c'] as bool,
        durationSeconds: (j['d'] as num).toInt(),
        km: (j['k'] as num?)?.toDouble() ?? 0,
        warmup: j['m'] == true,
      );
}

class WorkoutActiveExercise {
  final String exerciseId;
  final String name;
  String type; // 'reps' or 'time'
  final String muscleGroup;
  List<WorkoutSetData> sets;

  /// Superserie: se hace seguido con el ejercicio de debajo.
  bool linked;

  /// Objetivo de la rutina, como «4 series de 8-12».
  final String? goal;

  WorkoutActiveExercise({
    required this.exerciseId,
    required String name,
    required this.type,
    required this.muscleGroup,
    required this.sets,
    this.linked = false,
    this.goal,
  }) : name = ExerciseCatalog.nameFor(exerciseId, name);

  Map<String, dynamic> toJson() => {
        'id': exerciseId,
        'name': name,
        'type': type,
        'muscle': muscleGroup,
        'linked': linked,
        if (goal != null) 'goal': goal,
        'sets': [for (final s in sets) s.toJson()],
      };

  factory WorkoutActiveExercise.fromJson(Map<String, dynamic> j) => WorkoutActiveExercise(
        exerciseId: j['id'],
        name: j['name'],
        type: j['type'],
        muscleGroup: j['muscle'],
        linked: j['linked'] == true,
        goal: j['goal'] as String?,
        sets: [
          for (final s in j['sets'] as List) WorkoutSetData.fromJson(Map<String, dynamic>.from(s))
        ],
      );
}

class WorkoutSessionScreen extends StatefulWidget {
  static const draftKey = 'workout_draft_v1';

  final List<RoutineModel> routines;
  final bool isFreeWorkout;
  final VoidCallback onCompleted;

  /// Continúa el entrenamiento guardado a medias.
  final bool resume;

  /// Corrige una sesión ya guardada.
  final WorkoutSessionModel? editing;

  /// Empieza con los ejercicios y series de otra sesión.
  final WorkoutSessionModel? repeat;

  const WorkoutSessionScreen({
    super.key,
    required this.routines,
    this.isFreeWorkout = false,
    required this.onCompleted,
    this.resume = false,
    this.editing,
    this.repeat,
  });

  static bool get hasDraft => StorageService().getString(draftKey) != null;

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> with WidgetsBindingObserver {
  final List<WorkoutActiveExercise> _exercises = [];
  late DateTime _date;
  late DateTime _clockStart;
  late bool _isFree;
  late String _title;
  late String _muscleGroup;
  Timer? _timer;
  // Solo el reloj y el descanso se repintan cada segundo, no toda la pantalla.
  final _clockTick = ValueNotifier<int>(0);
  int _elapsedSeconds = 0;
  final Map<String, Map<String, dynamic>?> _lastCache = {};
  DateTime? _restUntil;
  int _restSeconds = 90;

  /// El descanso lo marca la rutina: ajustarlo no cambia el general.
  bool _routineRest = false;
  bool _finishing = false;
  bool _touched = false;

  /// Siguiente ejercicio de la superserie en curso.
  String? _nextUp;

  /// Cronómetros en marcha: serie → momento en que empezó.
  final Map<WorkoutSetData, DateTime> _running = {};

  bool get _editing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _date = _clockStart = DateTime.now();
    _isFree = widget.isFreeWorkout;
    _title = widget.routines.map((r) => r.title).join(', ');
    _muscleGroup = widget.routines.map((r) => r.muscleGroup).join(', ');
    _restSeconds = StorageService().getInt('rest_seconds') ?? 90;
    final rest = widget.routines.fold(0, (m, r) => math.max(m, r.restSeconds));
    if (rest > 0) {
      _restSeconds = rest;
      _routineRest = true;
    }
    final source = widget.editing ?? widget.repeat;
    if (source != null) {
      _title = source.title;
      _muscleGroup = source.muscleGroup;
      _loadSession(source);
      if (_editing) {
        _date = source.date;
        _elapsedSeconds = source.durationMinutes * 60;
      }
    } else if (!widget.resume || !_loadDraft()) {
      _initializeExercises();
    }
    ExerciseCatalog.load().ignore(); // Para «Ver técnica».
    if (!_editing) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      RestAlarm.keepAwake(true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    RestAlarm.keepAwake(false);
    RestAlarm.cancel();
    _clockTick.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _saveDraft();
  }

  void _tick() {
    _elapsedSeconds = DateTime.now().difference(_clockStart).inSeconds;
    if (_restUntil != null && !DateTime.now().isBefore(_restUntil!)) {
      // Al volver del bloqueo ya avisó la notificación: no se pita tarde.
      final late = DateTime.now().difference(_restUntil!) > const Duration(seconds: 3);
      setState(() => _restUntil = null);
      if (!late) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        RestAlarm.beep();
      }
    }
    _clockTick.value++;
    if (_elapsedSeconds % 15 == 0) _saveDraft();
  }

  // --- Borrador ---

  bool get _hasProgress =>
      _exercises.any((e) => e.sets.any((s) => s.isCompleted)) || (_isFree && _exercises.isNotEmpty);

  void _saveDraft() {
    if (_finishing || _editing || !_hasProgress) return;
    StorageService().setString(
        WorkoutSessionScreen.draftKey,
        jsonEncode({
          'date': _date.toIso8601String(),
          'elapsed': _elapsedSeconds,
          'free': _isFree,
          'title': _title,
          'muscle': _muscleGroup,
          if (_routineRest) 'rest': _restSeconds,
          'exercises': [for (final e in _exercises) e.toJson()],
        }));
  }

  bool _loadDraft() {
    final raw = StorageService().getString(WorkoutSessionScreen.draftKey);
    if (raw == null) return false;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final loaded = [
        for (final e in j['exercises'] as List)
          WorkoutActiveExercise.fromJson(Map<String, dynamic>.from(e))
      ];
      _date = DateTime.parse(j['date']);
      _elapsedSeconds = j['elapsed'];
      // El tiempo con la app cerrada no cuenta como entrenado.
      _clockStart = DateTime.now().subtract(Duration(seconds: _elapsedSeconds));
      _isFree = j['free'];
      _title = j['title'];
      _muscleGroup = j['muscle'];
      if (j['rest'] is int) {
        _restSeconds = j['rest'];
        _routineRest = true;
      }
      _exercises.addAll(loaded);
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- Ejercicios ---

  void _loadSession(WorkoutSessionModel session) {
    final list = session.completedExercises;
    for (int i = 0; i < list.length; i++) {
      final e = list[i];
      final type = e['type'] == 'reps' ? 'reps' : 'time';
      final id = e['exerciseId'].toString();
      _exercises.add(WorkoutActiveExercise(
        exerciseId: id,
        name: e['name'] ?? '',
        type: type,
        muscleGroup: ExerciseCatalog.byId(id)?['muscleGroup'] ??
            ExerciseRepository().getAll().where((x) => x.id == id).firstOrNull?.muscleGroup ??
            session.muscleGroup,
        linked: e['superset'] != null &&
            i + 1 < list.length &&
            list[i + 1]['superset'] == e['superset'],
        sets: _setsOf(e)..forEach((s) => s.isCompleted = _editing),
      ));
    }
  }

  /// Última vez que se registró un ejercicio, para saber qué superar.
  Map<String, dynamic>? _lastTime(String exerciseId) =>
      _lastCache.putIfAbsent(exerciseId, () => _findLast(exerciseId));

  Map<String, dynamic>? _findLast(String exerciseId) {
    final sessions = [...WorkoutRepository().getAll()]..sort((a, b) => b.date.compareTo(a.date));
    for (final s in sessions) {
      for (final e in s.completedExercises) {
        if (e['exerciseId'] == exerciseId) return e;
      }
    }
    return null;
  }

  /// Series de la última vez, una a una. Los registros antiguos solo guardaban
  /// la media, así que en ellos se repite su mejor serie.
  List<WorkoutSetData> _lastSets(String id, String type) {
    final last = _lastTime(id);
    if (last == null || (last['type'] == 'reps') != (type == 'reps')) return [];
    return _setsOf(last);
  }

  static List<WorkoutSetData> _setsOf(Map<String, dynamic> last) {
    final saved = last['setList'] as List?;
    if (saved != null) {
      return [
        for (final s in saved)
          WorkoutSetData.fromJson({...Map<String, dynamic>.from(s as Map), 'c': false})
      ];
    }
    final count = math.max(1, (last['sets'] as num?)?.toInt() ?? 1);
    int whole(String key) => (last[key] as num?)?.toInt() ?? 0;
    return [
      for (int i = 0; i < count; i++)
        WorkoutSetData(
          reps: whole(last['bestReps'] == null ? 'reps' : 'bestReps'),
          weight: ((last['bestWeight'] ?? last['weight']) as num?)?.toDouble() ?? 0,
          durationSeconds: whole('durationSeconds') ~/ count,
        )
    ];
  }

  /// Series propuestas: mandan los objetivos de la rutina y, donde no los hay
  /// (0 = sin fijar), lo que hiciste la última vez.
  List<WorkoutSetData> _plan(String id, String type,
      {int sets = 0, int reps = 0, int repsMax = 0, int seconds = 0, int defaultSeconds = 60}) {
    final all = _lastSets(id, type);
    final last = all.where((s) => !s.warmup).toList();
    final count = sets > 0 ? sets : math.max(1, last.length);
    return [
      ...all.where((s) => s.warmup),
      for (int i = 0; i < count; i++)
        () {
          final l = last.isEmpty ? null : last[math.min(i, last.length - 1)];
          int pick(int goal, int? before, int fallback) =>
              goal > 0 ? goal : (before != null && before > 0 ? before : fallback);
          return type == 'reps'
              ? WorkoutSetData(
                  // En un rango se parte de lo que hiciste la última vez.
                  reps: repsMax > reps && (l?.reps ?? 0) > 0
                      ? l!.reps.clamp(reps, repsMax)
                      : pick(reps, l?.reps, 10),
                  weight: l?.weight ?? 0)
              : WorkoutSetData(
                  reps: 0,
                  weight: 0,
                  km: l?.km ?? 0,
                  durationSeconds: pick(seconds, l?.durationSeconds, defaultSeconds));
        }()
    ];
  }

  void _initializeExercises() {
    for (final routine in widget.routines) {
      for (final ex in routine.exercises) {
        _exercises.add(WorkoutActiveExercise(
          exerciseId: ex.exerciseId,
          name: ex.name,
          type: ex.type,
          muscleGroup: ex.muscleGroup,
          goal: ex.goal,
          sets: _plan(ex.exerciseId, ex.type,
              sets: ex.targetSets, reps: ex.targetReps, repsMax: ex.targetRepsMax, seconds: ex.targetDurationSeconds),
        ));
      }
    }
  }

  void _addExercise() {
    final ship = ShipPalette.of(context);
    final added = ValueNotifier<int>(0);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          backgroundColor: ship.wall,
          appBar: AppBar(
            title: ValueListenableBuilder<int>(
              valueListenable: added,
              builder: (_, n, __) => Text(
                  n == 0 ? 'Añade ejercicios' : (n == 1 ? '1 añadido' : '$n añadidos'),
                  style: TextStyle(fontWeight: FontWeight.w900, color: ship.ink, fontSize: 18)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(pageContext),
                child: Text('Listo',
                    style: TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w900)),
              ),
            ],
            backgroundColor: ship.hull,
            iconTheme: IconThemeData(color: ship.ink),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: CatalogView(
                isSelectionMode: true,
                onSelect: (ex) {
                  // Se queda abierto para añadir varios seguidos.
                  added.value++;
                  final id = ex['id'].toString();
                  final last = _lastTime(id);
                  final isTime =
                      last != null ? last['type'] != 'reps' : ex['muscleGroup'] == 'CARDIO';
                  setState(() {
                    _exercises.add(WorkoutActiveExercise(
                      exerciseId: id,
                      name: ExerciseCatalog.titleOf(ex),
                      type: isTime ? 'time' : 'reps',
                      muscleGroup: ex['muscleGroup'] ?? 'Mixto',
                      sets: _plan(id, isTime ? 'time' : 'reps',
                          defaultSeconds: ex['muscleGroup'] == 'CARDIO' ? 600 : 60),
                    ));
                  });
                  _saveDraft();
                },
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(added.dispose);
  }

  void _removeExercise(WorkoutActiveExercise ex) {
    final index = _exercises.indexOf(ex);
    setState(() => _exercises.removeAt(index));
    _touched = true;
    _saveDraft();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Has quitado ${ex.name}.'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            if (!mounted) return;
            setState(() => _exercises.insert(math.min(index, _exercises.length), ex));
            _saveDraft();
          },
        ),
      ));
  }

  void _toggleSet(WorkoutActiveExercise ex, WorkoutSetData s) {
    if (!s.isCompleted && (ex.type == 'reps' ? s.reps : s.durationSeconds) <= 0) {
      _toast(ex.type == 'reps' ? 'Pon las repeticiones primero.' : 'Pon la duración primero.');
      return;
    }
    HapticFeedback.mediumImpact();
    _running.remove(s);
    _touched = true;
    setState(() {
      s.isCompleted = !s.isCompleted;
      _restUntil = null;
      _nextUp = null;
      if (_editing || !s.isCompleted) return;
      final next = _nextInSuperset(ex);
      if (next != null) {
        // En una superserie se descansa al acabar la ronda, no entre medias.
        _nextUp = next.name;
      } else {
        _restUntil = DateTime.now().add(Duration(seconds: _restSeconds));
      }
    });
    if (_restUntil != null) RestAlarm.askPermission();
    _scheduleAlarm();
    _saveDraft();
  }

  void _scheduleAlarm() =>
      _restUntil == null ? RestAlarm.cancel() : RestAlarm.schedule(_restUntil!);

  WorkoutActiveExercise? _nextInSuperset(WorkoutActiveExercise ex) {
    final i = _exercises.indexOf(ex);
    if (!ex.linked || i + 1 >= _exercises.length) return null;
    final next = _exercises[i + 1];
    return next.sets.any((s) => !s.isCompleted) ? next : null;
  }

  /// Arranca el cronómetro de una serie; al pararlo queda hecha.
  void _toggleStopwatch(WorkoutActiveExercise ex, WorkoutSetData s) {
    final started = _running.remove(s);
    if (started == null) {
      setState(() => _running[s] = DateTime.now());
      return;
    }
    s.durationSeconds = math.max(1, DateTime.now().difference(started).inSeconds);
    _toggleSet(ex, s);
  }

  void _addWarmup(WorkoutActiveExercise ex) {
    final first = ex.sets.first;
    // La mitad del peso, a saltos de 2,5 kg.
    final weight = (first.weight / 2 / 2.5).round() * 2.5;
    setState(() => ex.sets.insert(
        0,
        WorkoutSetData(
          reps: ex.type == 'reps' ? math.max(first.reps, 10) : 0,
          weight: weight,
          durationSeconds: ex.type == 'reps' ? 0 : 180,
          warmup: true,
        )));
    _touched = true;
    _saveDraft();
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  // --- Salir y terminar ---

  Future<void> _leave() async {
    if (_editing) {
      if (_touched &&
          !await askShip(context,
              title: '¿Salir sin guardar?',
              message: 'Se perderán los cambios de este entrenamiento.',
              yes: 'Salir',
              no: 'Seguir',
              danger: true)) {
        return;
      }
      if (mounted) Navigator.pop(context);
      return;
    }
    if (!_hasProgress) {
      Navigator.pop(context);
      return;
    }
    _saveDraft();
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => ShipDialog(
        title: '¿Salir del entrenamiento?',
        message: 'Puedes guardarlo y seguir luego desde la base.',
        actions: [
          ShipAction('Guardar y salir', () => Navigator.pop(c, 'save')),
          ShipAction('Seguir aquí', () => Navigator.pop(c), kind: ShipActionKind.plain),
          ShipAction('Descartar', () => Navigator.pop(c, 'discard'), kind: ShipActionKind.danger),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'discard') {
      _finishing = true; // Evita que el temporizador lo vuelva a guardar.
      await StorageService().remove(WorkoutSessionScreen.draftKey);
    }
    widget.onCompleted();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _finishWorkout() async {
    if (_finishing) return;
    final completed = <Map<String, dynamic>>[];
    final logs = <(WorkoutActiveExercise, ExerciseLog)>[];

    int superset = 0;
    for (final (index, ex) in _exercises.indexed) {
      final all = ex.sets.where((s) => s.isCompleted).toList();
      if (all.isEmpty) continue;
      final joinsPrevious = index > 0 && _exercises[index - 1].linked;
      if (!joinsPrevious) superset++;
      final work = all.where((s) => !s.warmup).toList();
      final done = work.isEmpty ? all : work;
      final km = done.fold<double>(0, (t, s) => t + s.km);
      final isReps = ex.type == 'reps';
      final reps = done.fold<int>(0, (t, s) => t + s.reps);
      final seconds = done.fold<int>(0, (t, s) => t + s.durationSeconds);
      final avgWeight = done.fold<double>(0, (t, s) => t + s.weight) / done.length;
      // Volumen serie a serie: promediar pesos infla o recorta el resultado.
      final base = EffortCalculator.getBasePoints(
          (ExerciseCatalog.byId(ex.exerciseId)?['name'] ?? ex.name).toString());
      final value =
          isReps ? done.fold<double>(0, (t, s) => t + s.reps * (s.weight + base)) : seconds / 60.0;
      final best = done.reduce((a, b) =>
          b.weight * (1 + b.reps / 30) > a.weight * (1 + a.reps / 30) ||
                  (a.weight == 0 && b.weight == 0 && b.reps > a.reps)
              ? b
              : a);
      final avgReps = isReps ? (reps / done.length).round() : 0;

      completed.add({
        'exerciseId': ex.exerciseId,
        'name': ex.name,
        'type': ex.type,
        'value': value,
        'sets': done.length,
        'reps': avgReps,
        'weight': isReps ? avgWeight : 0.0,
        'bestReps': isReps ? best.reps : 0,
        'bestWeight': isReps ? best.weight : 0.0,
        'durationSeconds': isReps ? 0 : seconds,
        'setList': [for (final s in all) s.record()],
        if (km > 0) 'km': km,
        if (joinsPrevious || ex.linked) 'superset': superset,
        'isCompleted': true,
      });
      logs.add((
        ex,
        ExerciseLog(
          date: _date,
          value: value,
          type: isReps ? 'Weight' : 'Time',
          reps: avgReps,
          sets: done.length,
          weight: isReps ? avgWeight : 0,
          durationSeconds: isReps ? 0 : seconds,
        )
      ));
    }

    if (completed.isEmpty) {
      _toast('Marca al menos una serie para terminar.');
      return;
    }

    final left = _exercises.fold<int>(0, (t, e) => t + e.sets.where((s) => !s.isCompleted).length);
    if (left > 0) {
      final sure = await askShip(
        context,
        title: '¿Terminar ya?',
        message: left == 1
            ? 'Queda 1 serie sin marcar y no se guardará.'
            : 'Quedan $left series sin marcar y no se guardarán.',
        yes: 'Terminar',
        no: 'Seguir',
      );
      if (!sure || !mounted || _finishing) return;
    }
    _finishing = true;

    if (_editing) WorkoutRepository().removeLogs(widget.editing!);

    // Los ejercicios del catálogo entran en el historial la primera vez que
    // se usan; antes sus registros se perdían.
    final repo = ExerciseRepository();
    for (final (ex, log) in logs) {
      final model = repo.getAll().where((e) => e.id == ex.exerciseId).firstOrNull ??
          ExerciseModel(id: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup);
      model.logs.add(log);
      repo.saveExercise(model);
    }

    final game = GamificationService();
    final before = game.getPowerLevel();
    final minutes = math.max(1, _elapsedSeconds ~/ 60);
    final old = widget.editing;
    final session = WorkoutSessionModel(
      id: old?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _title.isEmpty ? 'Entrenamiento Libre' : _title,
      description:
          old?.description ?? (_isFree ? 'Entrenamiento libre no planificado' : 'Misión del Día'),
      muscleGroup: _muscleGroup.isEmpty ? 'Full Body' : _muscleGroup,
      date: _date,
      startTimeMinutes: old?.startTimeMinutes ?? _date.hour * 60 + _date.minute,
      durationMinutes: minutes,
      calories: minutes * 8,
      intensity: 'High',
      completedExercises: completed,
    );
    await WorkoutRepository().saveSession(session);
    if (!_editing) await StorageService().remove(WorkoutSessionScreen.draftKey);
    widget.onCompleted();
    if (!mounted) return;
    if (_editing) {
      _toast('Entrenamiento actualizado.');
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MissionReportScreen(
            session: session, powerBefore: before, onClosed: widget.onCompleted),
      ),
    );
  }

  // --- Interfaz ---

  static String _clock(int seconds) {
    final h = seconds ~/ 3600, m = seconds ~/ 60 % 60, s = seconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final total = _exercises.fold<int>(0, (t, e) => t + e.sets.length);
    final done = _exercises.fold<int>(0, (t, e) => t + e.sets.where((s) => s.isCompleted).length);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: ship.wall,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ShipBackdrop(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                      child: HullPanel(
                        padding: const EdgeInsets.all(10),
                        child: _monitor(done, total),
                      ),
                    ),
                    Expanded(
                      child: _exercises.isEmpty
                          ? _empty(ship)
                          : ReorderableListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                              buildDefaultDragHandles: false,
                              proxyDecorator: (child, _, __) => Material(
                                  type: MaterialType.transparency,
                                  child: Transform.scale(scale: 1.03, child: child)),
                              itemCount: _exercises.length,
                              onReorderItem: _reorder,
                              itemBuilder: (_, i) {
                                final e = _exercises[i];
                                final joined = e.linked && i + 1 < _exercises.length;
                                return Column(
                                  key: ObjectKey(e),
                                  children: [
                                    _exerciseCard(e, i, ship),
                                    joined ? _supersetLink(e, ship) : const SizedBox(height: 14),
                                  ],
                                );
                              },
                            ),
                    ),
                    if (_nextUp != null) _nextBar(),
                    if (_restUntil != null)
                      ValueListenableBuilder<int>(
                          valueListenable: _clockTick, builder: (_, __, ___) => _restBar()),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: ShipButton(
                              label: 'Ejercicio',
                              icon: Icons.add,
                              kind: ShipActionKind.plain,
                              onTap: _addExercise,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ShipButton(
                              label: _editing ? 'Guardar' : 'Terminar',
                              icon: _editing ? Icons.save : Icons.flag,
                              onTap: done == 0 ? null : _finishWorkout,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _reorder(int from, int to) {
    HapticFeedback.selectionClick();
    setState(() => _exercises.insert(to, _exercises.removeAt(from)));
    _touched = true;
    _saveDraft();
  }

  /// Eslabón entre dos ejercicios de una superserie. Un toque los separa.
  Widget _supersetLink(WorkoutActiveExercise ex, ShipPalette ship) => Tooltip(
        message: 'Separar',
        child: InkWell(
          onTap: () {
            setState(() => ex.linked = false);
            _touched = true;
            _saveDraft();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: const BoxDecoration(
              color: AppColors.crtBgDark,
              border:
                  Border.symmetric(vertical: BorderSide(color: AppColors.crtTextGreen, width: 3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.link, size: 17, color: AppColors.crtTextGreen),
                SizedBox(width: 6),
                Text('Superserie',
                    style: TextStyle(
                        color: AppColors.crtTextGreen, fontSize: 13, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );

  Widget _monitor(int done, int total) => ShipScreen(
        padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Salir',
              icon: const Icon(Icons.close, color: AppColors.crtTextGreen),
              onPressed: _leave,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _editing
                        ? 'Editando: $_title'
                        : _isFree
                            ? 'Entrenamiento libre'
                            : (_title.isEmpty ? 'Misión' : _title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.crtSubtext, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : done / total,
                      minHeight: 7,
                      backgroundColor: AppColors.crtGrid,
                      color: AppColors.crtTextGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text('$done de $total ${total == 1 ? 'serie' : 'series'}',
                      style: const TextStyle(color: AppColors.crtSubtext, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            if (_editing)
              SizedBox(
                width: 132,
                child: _Dial(
                  label: 'minutos',
                  value: (_elapsedSeconds ~/ 60).toDouble(),
                  step: 5,
                  enabled: true,
                  onChanged: (v) {
                    _touched = true;
                    _elapsedSeconds = v.round() * 60;
                  },
                ),
              )
            else
              ValueListenableBuilder<int>(
                valueListenable: _clockTick,
                builder: (_, __, ___) => Text(
                  _clock(_elapsedSeconds),
                  style: const TextStyle(
                    color: AppColors.crtTextGreen,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _empty(ShipPalette ship) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CompanionAvatar(companion: RewardService().companion, size: 120),
              const SizedBox(height: 14),
              Text('Añade el primer ejercicio para empezar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ship.ink, fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  Widget _nextBar() => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.crtBgDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text('Sin descanso: $_nextUp',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AppColors.crtTextGreen, fontSize: 16, fontWeight: FontWeight.w700)),
      );

  Widget _restBar() {
    if (_restUntil == null) return const SizedBox.shrink();
    final left = math.max(0, _restUntil!.difference(DateTime.now()).inSeconds + 1);
    void change(int delta) {
      setState(() {
        _restSeconds = (_restSeconds + delta).clamp(15, 300);
        _restUntil = _restUntil!.add(Duration(seconds: delta));
      });
      _scheduleAlarm();
      if (!_routineRest) StorageService().setInt('rest_seconds', _restSeconds);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.crtBgDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
              tooltip: '15 segundos menos',
              onPressed: () => change(-15),
              icon: const Icon(Icons.remove, color: Colors.white)),
          Expanded(
            child: Text('Descanso ${_clock(left)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.crtTextGreen, fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          IconButton(
              tooltip: '15 segundos más',
              onPressed: () => change(15),
              icon: const Icon(Icons.add, color: Colors.white)),
          TextButton(
              onPressed: () {
                setState(() => _restUntil = null);
                _scheduleAlarm();
              },
              child: const Text('Saltar', style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  Widget _exerciseCard(WorkoutActiveExercise ex, int index, ShipPalette ship) {
    final last = _lastTime(ex.exerciseId);
    final isReps = ex.type == 'reps';
    final info = ExerciseCatalog.byId(ex.exerciseId);
    String? lastText;
    if (last != null) {
      lastText = last['type'] == 'reps'
          ? 'Última vez: ${[
              for (final s in _lastSets(ex.exerciseId, 'reps').where((s) => !s.warmup))
                s.weight > 0 ? '${_number(s.weight)} kg × ${s.reps}' : '${s.reps}'
            ].join(' · ')}'
          : 'Última vez: ${_clock((last['durationSeconds'] as num?)?.toInt() ?? 0)}'
              '${last['km'] != null ? ' · ${_number((last['km'] as num).toDouble())} km' : ''}';
    }
    return HullPanel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (_exercises.length > 1)
                ReorderableDragStartListener(
                  index: index,
                  child: Tooltip(
                    message: 'Arrastra para ordenar',
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 8, 10, 8),
                      child: Icon(Icons.drag_indicator, color: ship.inkSoft),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.name.isEmpty
                          ? 'Ejercicio'
                          : ex.name[0].toUpperCase() + ex.name.substring(1),
                      style: TextStyle(color: ship.ink, fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    if (ex.goal != null)
                      Text('Objetivo: ${ex.goal}',
                          style: TextStyle(
                              color: ship.ink, fontSize: 14, fontWeight: FontWeight.w500)),
                    Text(lastText ?? 'Primera vez',
                        style: TextStyle(color: ship.inkSoft, fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opciones',
                icon: Icon(Icons.more_vert, color: ship.inkSoft),
                onSelected: (v) {
                  if (v == 'info') {
                    showDialog(
                        context: context,
                        builder: (_) => CapsuleDatapadDialog(exerciseData: info!));
                    return;
                  }
                  if (v == 'warmup') {
                    _addWarmup(ex);
                    return;
                  }
                  if (v == 'link') {
                    setState(() => ex.linked = !ex.linked);
                    _touched = true;
                    _saveDraft();
                    return;
                  }
                  if (v == 'remove') {
                    _removeExercise(ex);
                    return;
                  }
                  setState(() {
                    _touched = true;
                    ex.type = isReps ? 'time' : 'reps';
                    for (final s in ex.sets) {
                      s.isCompleted = false;
                      if (ex.type == 'time' && s.durationSeconds == 0) s.durationSeconds = 60;
                      if (ex.type == 'reps' && s.reps == 0) s.reps = 10;
                    }
                  });
                  _saveDraft();
                },
                itemBuilder: (_) => [
                  if (info != null) const PopupMenuItem(value: 'info', child: Text('Ver técnica')),
                  const PopupMenuItem(value: 'warmup', child: Text('Añadir calentamiento')),
                  if (index + 1 < _exercises.length)
                    PopupMenuItem(
                        value: 'link',
                        child: Text(ex.linked ? 'Separar superserie' : 'Unir con el siguiente')),
                  PopupMenuItem(
                      value: 'type',
                      child: Text(isReps ? 'Medir por tiempo' : 'Medir por repeticiones')),
                  const PopupMenuItem(value: 'remove', child: Text('Quitar ejercicio')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < ex.sets.length; i++) _setRow(ex, i, ship),
          Row(
            children: [
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    final l = ex.sets.last;
                    ex.sets.add(WorkoutSetData(
                        reps: l.reps,
                        weight: l.weight,
                        durationSeconds: l.durationSeconds,
                        km: l.km));
                    _touched = true;
                  });
                  _saveDraft();
                },
                icon: Icon(Icons.add, size: 18, color: ship.ink),
                label:
                    Text('Serie', style: TextStyle(color: ship.ink, fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              if (ex.sets.length > 1)
                TextButton(
                  onPressed: () {
                    setState(() => _running.remove(ex.sets.removeLast()));
                    _touched = true;
                    _saveDraft();
                  },
                  child: Text('Quitar última', style: TextStyle(color: ship.inkSoft)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _number(double v) => v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

  Widget _setRow(WorkoutActiveExercise ex, int i, ShipPalette ship) {
    final s = ex.sets[i];
    return Padding(
      key: ValueKey((s, ex.type)),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Tooltip(
            message: s.warmup ? 'Calentamiento: no suma' : 'Tocar para marcar calentamiento',
            child: InkWell(
              onTap: s.isCompleted
                  ? null
                  : () {
                      setState(() => s.warmup = !s.warmup);
                      _touched = true;
                      _saveDraft();
                    },
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 28,
                height: 44,
                child: Center(
                  child: s.warmup
                      ? Icon(Icons.local_fire_department,
                          size: 20, color: ship.readable(const Color(0xFFC2410C)))
                      : Text('${ex.sets.take(i + 1).where((x) => !x.warmup).length}',
                          style: TextStyle(
                              color: ship.inkSoft, fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (ex.type == 'reps') ...[
            Expanded(
              child: _Dial(
                label: 'kg',
                value: s.weight,
                step: 2.5,
                enabled: !s.isCompleted,
                onChanged: (v) {
                  _touched = true;
                  s.weight = v;
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Dial(
                label: 'reps',
                value: s.reps.toDouble(),
                step: 1,
                enabled: !s.isCompleted,
                onChanged: (v) {
                  _touched = true;
                  s.reps = v.round();
                },
              ),
            ),
          ] else ...[
            Expanded(child: _timeDial(ex, s)),
            if (ex.muscleGroup.toUpperCase() == 'CARDIO' || s.km > 0) ...[
              const SizedBox(width: 6),
              Expanded(
                child: _Dial(
                  label: 'km',
                  value: s.km,
                  step: 0.5,
                  compact: true,
                  enabled: !s.isCompleted,
                  onChanged: (v) {
                    _touched = true;
                    s.km = v;
                  },
                ),
              ),
            ],
            if (!_editing) ...[
              const SizedBox(width: 4),
              IconButton.filled(
                tooltip: _running.containsKey(s) ? 'Parar y marcar' : 'Cronometrar',
                style: IconButton.styleFrom(
                  backgroundColor:
                      _running.containsKey(s) ? AppColors.danger : AppColors.actionOrange,
                  foregroundColor: _running.containsKey(s) ? Colors.white : ShipPalette.plateInk,
                ),
                onPressed: s.isCompleted ? null : () => _toggleStopwatch(ex, s),
                icon: Icon(_running.containsKey(s) ? Icons.stop : Icons.timer_outlined, size: 21),
              ),
            ],
          ],
          const SizedBox(width: 8),
          Semantics(
            button: true,
            checked: s.isCompleted,
            label: 'Serie ${i + 1} hecha',
            child: InkWell(
              onTap: () => _toggleSet(ex, s),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                child: ShipLever(on: s.isCompleted, color: AppColors.crtTextGreen),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeDial(WorkoutActiveExercise ex, WorkoutSetData s) {
    if (_running.containsKey(s)) {
      return ValueListenableBuilder<int>(
        valueListenable: _clockTick,
        builder: (_, __, ___) => Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.crtBgDark,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(_clock(DateTime.now().difference(_running[s] ?? DateTime.now()).inSeconds),
              style: const TextStyle(
                  color: AppColors.crtTextGreen,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ),
      );
    }
    final cardio = ex.muscleGroup.toUpperCase() == 'CARDIO' || s.km > 0;
    return _Dial(
      label: 'min:seg',
      value: s.durationSeconds.toDouble(),
      step: s.durationSeconds >= 300 ? 60 : 15,
      compact: cardio,
      format: (v) => _clock(v.round()),
      parse: parseClock,
      enabled: !s.isCompleted,
      onChanged: (v) {
        _touched = true;
        s.durationSeconds = v.round();
      },
    );
  }
}

/// «12» son minutos; «1:30», minutos y segundos; «1:02:00», con horas.
double parseClock(String text) {
  final parts = text.trim().split(RegExp('[:.,]')).map((p) => int.tryParse(p) ?? 0).toList();
  if (parts.length == 1) return parts[0] * 60;
  return parts.fold<int>(0, (t, p) => t * 60 + p).toDouble();
}

/// Mando numérico: botones a los lados y número editable en el centro.
class _Dial extends StatefulWidget {
  final String label;
  final double value;
  final double step;
  final bool enabled;
  final ValueChanged<double> onChanged;

  /// Sin botones a los lados, para filas con varios mandos.
  final bool compact;
  final String Function(double)? format;
  final double Function(String)? parse;
  const _Dial({
    required this.label,
    required this.value,
    required this.step,
    required this.enabled,
    required this.onChanged,
    this.compact = false,
    this.format,
    this.parse,
  });

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> {
  late final _text = TextEditingController(text: _format(widget.value));

  String _format(double v) => (widget.format ?? _WorkoutSessionScreenState._number)(v);
  double get _current =>
      widget.parse?.call(_text.text) ?? double.tryParse(_text.text.replaceAll(',', '.')) ?? 0;

  void _nudge(double delta) {
    final next = math.max(0.0, _current + delta);
    HapticFeedback.selectionClick();
    _text.text = _format(next);
    widget.onChanged(next);
  }

  @override
  void didUpdateWidget(_Dial old) {
    super.didUpdateWidget(old);
    // El cronómetro cambia el valor desde fuera.
    if (!old.enabled || widget.enabled) return;
    _text.text = _format(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    Widget button(IconData icon, double delta, String tip) => SizedBox(
          width: 32,
          height: 46,
          child: IconButton(
            tooltip: tip,
            padding: EdgeInsets.zero,
            icon: Icon(icon, size: 18, color: ship.ink),
            onPressed: widget.enabled ? () => _nudge(delta) : null,
          ),
        );
    return Opacity(
      opacity: widget.enabled ? 1 : 0.6,
      child: SizedBox(
        height: 48,
        child: InsetWell(
        radius: 12,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            if (!widget.compact) button(Icons.remove, -widget.step, 'Menos ${widget.label}'),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextField(
                    controller: _text,
                    enabled: widget.enabled,
                    textAlign: TextAlign.center,
                    // El teclado numérico del móvil no trae los dos puntos.
                    keyboardType: widget.parse == null
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.datetime,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,:]'))],
                    style: TextStyle(
                        color: ship.ink, fontSize: 17, height: 1.1, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(
                      hintText: '0',
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                    onTap: () => _text.selection =
                        TextSelection(baseOffset: 0, extentOffset: _text.text.length),
                    onChanged: (_) => widget.onChanged(_current),
                  ),
                  Text(widget.label,
                      style: TextStyle(color: ship.inkSoft, fontSize: 13, height: 1.1)),
                ],
              ),
            ),
            if (!widget.compact) button(Icons.add, widget.step, 'Más ${widget.label}'),
          ],
        ),
        ),
      ),
    );
  }
}

/// Resultado de la sesión: poder ganado y créditos.
class MissionReportScreen extends StatelessWidget {
  final WorkoutSessionModel session;
  final double powerBefore;
  final VoidCallback onClosed;
  const MissionReportScreen({
    super.key,
    required this.session,
    required this.powerBefore,
    required this.onClosed,
  });

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final game = GamificationService();
    final after = game.getPowerLevel();
    final score = game.scoreOf(session.id)!;
    final pending = RewardService().pendingWeek();

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(color: ship.inkSoft, fontSize: 15))),
              Text(value,
                  style: TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w900)),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: ship.wall,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ShipBackdrop(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CompanionAvatar(companion: RewardService().companion, size: 130),
                      const SizedBox(height: 8),
                      Text('Misión completada',
                          style: TextStyle(
                              color: ship.ink, fontSize: 26, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 16),
                      HullPanel(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            ShipScreen(
                              child: SizedBox(width: double.infinity, child: Column(
                                children: [
                                  const Text('Nivel de poder',
                                      style: TextStyle(color: AppColors.crtSubtext, fontSize: 14)),
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: powerBefore, end: after),
                                    duration: MediaQuery.of(context).disableAnimations
                                        ? Duration.zero
                                        : const Duration(milliseconds: 1400),
                                    curve: Curves.easeOutCubic,
                                    builder: (_, v, __) => Text('${v.round()}',
                                        style: const TextStyle(
                                            color: AppColors.crtTextGreen,
                                            fontSize: 56,
                                            height: 1.1,
                                            fontWeight: FontWeight.w900)),
                                  ),
                                  Text('+${(after - powerBefore).round()}',
                                      style: const TextStyle(
                                          color: AppColors.actionOrange,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700)),
                                ],
                              )),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
                              child: Column(
                                children: [
                                  row('Tiempo', '${session.durationMinutes} min'),
                                  row('Esfuerzo', '+${score.effort.round()}'),
                                  row('Récords personales', '${score.records}'),
                                  row('Créditos', '+${score.credits}'),
                                  row('Racha', '${game.getCurrentStreak()} días'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (pending != null) ...[
                        ShipButton(
                          label: 'Invocar a Auralis',
                          icon: Icons.auto_awesome,
                          onTap: () async {
                            await Navigator.pushReplacement(context,
                                MaterialPageRoute(builder: (_) => RitualScreen(monday: pending)));
                            onClosed();
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                      ShipButton(
                        label: 'Volver a la base',
                        kind: pending == null ? ShipActionKind.primary : ShipActionKind.plain,
                        onTap: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
