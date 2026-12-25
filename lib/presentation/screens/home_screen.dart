import 'dart:async' as dart_async;
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/gamification_service.dart';
import '../../data/repository/agenda_repository.dart';
import 'package:capsule_corp_training/presentation/screens/weight_tracker_view.dart';
import 'package:capsule_corp_training/presentation/screens/stats_view.dart';
import 'package:capsule_corp_training/presentation/screens/agenda_view.dart';
import 'package:capsule_corp_training/presentation/screens/profile_view.dart';
import 'package:capsule_corp_training/presentation/screens/catalog_view.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import 'package:capsule_corp_training/presentation/widgets/home_components.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/logic/guide.dart';
import '../../core/logic/power_engine.dart';
import '../../core/logic/rewards.dart';
import '../../core/services/reward_service.dart';
import '../widgets/companion_avatar.dart';
import '../../data/models/workout_session_model.dart';
import '../../data/repository/workout_repository.dart';
import '../widgets/session_sheet.dart';
import '../widgets/ship_kit.dart';
import 'hangar_view.dart';
import 'ritual_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _previousIndex = 0;

  void _onNavigate(int index) {
    setState(() {
      if (index == 1) {
        _previousIndex = _selectedIndex;
      }
      _selectedIndex = index;
    });
  }

  void _refreshHub() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ShipPalette.of(context).deckLow,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Stack(
            children: [
              // 1. Main View Content (Scrolls underneath floating nav bar)
              Positioned.fill(
                child: _buildBody(),
              ),

              // 2. Fixed Floating Nav Bar pinned strictly to the bottom
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: FloatingCockpitNavBar(
                    selectedIndex: _selectedIndex,
                    onNavigate: _onNavigate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _CockpitHubView(
          onNavigate: _onNavigate,
          onRefresh: _refreshHub,
          onProfileTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (c) => const ProfileView()),
            ).then((_) => _refreshHub());
          },
        );
      case 1:
        return WeightTrackerView(onBack: () => _onNavigate(_previousIndex));
      case 2:
        return StatsView(onNavigate: _onNavigate);
      case 3:
        return const AgendaView();
      case 4:
        return const CatalogView();
      default:
        return _CockpitHubView(
          onNavigate: _onNavigate,
          onRefresh: _refreshHub,
          onProfileTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (c) => const ProfileView()),
            ).then((_) => _refreshHub());
          },
        );
    }
  }
}

class _CockpitHubView extends StatefulWidget {
  final Function(int) onNavigate;
  final VoidCallback onRefresh;
  final VoidCallback onProfileTap;

  const _CockpitHubView({
    required this.onNavigate,
    required this.onRefresh,
    required this.onProfileTap,
  });

  @override
  State<_CockpitHubView> createState() => _CockpitHubViewState();
}

class _CockpitHubViewState extends State<_CockpitHubView> {
  dart_async.StreamSubscription<String>? _syncSub;

  @override
  void initState() {
    super.initState();
    _syncSub = SyncService().onSyncUpdate.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    // El color de los mandos y la semana pueden haber cambiado.
    widget.onRefresh();
    if (mounted) setState(() {});
  }

  void _resumeWorkout() => _open(WorkoutSessionScreen(
        routines: const [],
        resume: true,
        onCompleted: () {
          widget.onRefresh();
          if (mounted) setState(() {});
        },
      ));

  void _startDailyWorkout() {
    final now = DateTime.now();
    final repo = AgendaRepository();
    final todayRoutines = repo
        .getAllRoutines()
        .where((r) => r.repeatDays.contains(now.weekday))
        .toList();

    if (todayRoutines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No tienes misiones programadas para hoy."),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutSessionScreen(
            routines: todayRoutines,
            onCompleted: () {
              widget.onRefresh();
              setState(() {});
            },
          ),
        ),
      );
    }
  }

  Future<void> _startFreeWorkout() async {
    // Empezar otro pisaría el borrador del que está a medias.
    if (WorkoutSessionScreen.hasDraft) {
      final choice = await showDialog<String>(
        context: context,
        builder: (c) => ShipDialog(
          title: 'Entrenamiento a medias',
          message: 'Si empiezas otro, se pierde lo que llevabas marcado.',
          actions: [
            ShipAction('Seguir con él', () => Navigator.pop(c, 'resume')),
            ShipAction('Empezar otro', () => Navigator.pop(c, 'new'),
                kind: ShipActionKind.danger),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      if (choice == 'resume') {
        _resumeWorkout();
        return;
      }
      await StorageService().remove(WorkoutSessionScreen.draftKey);
      if (!mounted) return;
    }
    // Las tres últimas sesiones con títulos distintos.
    final titles = <String>{};
    final recent =
        WorkoutRepository().recent().where((s) => titles.add(s.title)).take(3).toList();
    if (recent.isEmpty) {
      _openFree();
      return;
    }
    await showShipSheet(
      context,
      title: 'Entrenamiento libre',
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShipButton(
            label: 'Empezar de cero',
            icon: Icons.bolt,
            onTap: () {
              Navigator.pop(sheet);
              _openFree();
            },
          ),
          const SizedBox(height: 16),
          Text('Repetir',
              style: TextStyle(
                  color: ShipPalette.of(sheet).ink, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final s in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SessionPlate(
                session: s,
                onTap: () {
                  Navigator.pop(sheet);
                  _openFree(repeat: s);
                },
              ),
            ),
        ],
      ),
    );
  }

  void _openFree({WorkoutSessionModel? repeat}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutSessionScreen(
          routines: const [],
          isFreeWorkout: repeat == null,
          repeat: repeat,
          onCompleted: () {
            widget.onRefresh();
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  Future<void> _markRestDay() async {
    final sure = await askShip(
      context,
      title: '¿Hoy toca descansar?',
      message: 'El descanso mantiene tu racha y enciende la esfera de hoy.',
      yes: 'Descansar',
    );
    if (!sure) return;
    final now = DateTime.now();
    final todayKey =
        'day_status_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await StorageService().setInt(todayKey, 2);
    widget.onRefresh();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Día de descanso registrado.')));
  }

  @override
  Widget build(BuildContext context) {
    final hasTrained = GamificationService().hasTrainedToday();
    final now = DateTime.now();
    final game = GamificationService();
    final rewards = RewardService();
    final weeklyStatuses = game.weekStatuses(PowerEngine.mondayOf(now));
    final pendingWeek = rewards.pendingWeek();
    final hasDraft = WorkoutSessionScreen.hasDraft;
    final report = game.report();
    final message = guideMessage(
      rewards.companion.id,
      GuideContext(
        trainedToday: hasTrained,
        restingToday: game.statusOf(now) == 2,
        streak: report.streak,
        form: report.form,
        trainedThisWeek: weeklyStatuses.where((s) => s == 1).length,
        coveredThisWeek: weeklyStatuses.where((s) => s > 0).length,
        ritualReady: pendingWeek != null,
        routinesToday: AgendaRepository()
            .getAllRoutines()
            .where((r) => r.repeatDays.contains(now.weekday))
            .length,
        hour: now.hour,
        shields: rewards.shields,
      ),
    );

    final ship = ShipPalette.of(context);
    void mission() {
      if (hasDraft) {
        _resumeWorkout();
      } else if (hasTrained) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('El entrenamiento de hoy ya está hecho.')));
      } else {
        _startDailyWorkout();
      }
    }

    return Stack(
      children: [
        // Lo que asoma al estirar por arriba o por abajo.
        Positioned.fill(
          child: Column(
            children: [
              Expanded(child: ColoredBox(color: ship.wall, child: const SizedBox.expand())),
              Expanded(child: ColoredBox(color: ship.deck, child: const SizedBox.expand())),
            ],
          ),
        ),
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShipBackdrop(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ShipConsole(
                          children: [
                            FloatingCockpitHeader(onProfileTap: widget.onProfileTap),
                            CockpitScouterMonitor(onNavigate: widget.onNavigate),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
                              child: ShipButton(
                                label: hasDraft
                                    ? 'Seguir entrenando'
                                    : hasTrained
                                        ? 'Misión de hoy hecha'
                                        : 'Empezar la misión de hoy',
                                icon: hasTrained && !hasDraft ? Icons.check : Icons.play_arrow,
                                kind: hasTrained && !hasDraft
                                    ? ShipActionKind.plain
                                    : ShipActionKind.primary,
                                height: 58,
                                onTap: mission,
                              ),
                            ),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ConsoleKey(
                                      title: 'Libre',
                                      subtitle: 'Sin plan',
                                      icon: Icons.bolt,
                                      accent: AppColors.actionMintAccent,
                                      onTap: _startFreeWorkout,
                                    ),
                                  ),
                                  const ShipSeam(axis: Axis.vertical),
                                  Expanded(
                                    child: ConsoleKey(
                                      title: 'Descanso',
                                      subtitle: 'Recuperar',
                                      icon: Icons.spa,
                                      accent: AppColors.actionLavenderAccent,
                                      onTap: _markRestDay,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _GuideOnHatch(
                          companion: rewards.companion,
                          message: message,
                          onTap: () => _open(const HangarView()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ShipDeck(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 34, 16, 116),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CockpitDragonBallPedestal(
                        statuses: weeklyStatuses,
                        todayWeekday: now.weekday,
                      ),
                      if (pendingWeek != null) ...[
                        const SizedBox(height: 20),
                        ShipButton(
                          label: 'Invocar a Auralis',
                          icon: Icons.auto_awesome,
                          height: 56,
                          onTap: () => _open(RitualScreen(monday: pendingWeek)),
                        ),
                      ],
                      const SizedBox(height: 32),
                      // Sin const: se relee al volver a la base.
                      // ignore: prefer_const_constructors
                      CockpitMissionTerminalChecklist(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// El compañero, de pie en el borde de la bodega.
class _GuideOnHatch extends StatelessWidget {
  final Companion companion;
  final String message;
  final VoidCallback onTap;
  const _GuideOnHatch(
      {required this.companion, required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return Semantics(
      button: true,
      label: '${companion.name}. $message Abrir el hangar.',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CompanionAvatar(companion: companion, size: 96),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: BoxDecoration(
                  color: ship.hull,
                  boxShadow: [BoxShadow(color: ship.line, offset: const Offset(0, 2))],
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(companion.name,
                        style: TextStyle(
                            color: ship.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(message,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: ship.inkSoft, fontSize: 14.5, height: 1.35)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
