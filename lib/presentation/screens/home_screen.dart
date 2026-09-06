import 'dart:async' as dart_async;
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/gamification_service.dart';
import '../../data/repository/workout_repository.dart';
import '../../data/repository/agenda_repository.dart';
import 'package:capsule_corp_training/presentation/screens/weight_tracker_view.dart';
import 'package:capsule_corp_training/presentation/screens/stats_view.dart';
import 'package:capsule_corp_training/presentation/screens/agenda_view.dart';
import 'package:capsule_corp_training/presentation/screens/profile_view.dart';
import 'package:capsule_corp_training/presentation/screens/catalog_view.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import 'package:capsule_corp_training/presentation/widgets/home_components.dart';
import 'package:capsule_corp_training/presentation/widgets/cockpit_vector_background.dart';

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
      backgroundColor: const Color(0xFF070B14),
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
          backgroundColor: AppColors.actionOrange,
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

  void _startFreeWorkout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutSessionScreen(
          routines: const [],
          isFreeWorkout: true,
          onCompleted: () {
            widget.onRefresh();
            setState(() {});
          },
        ),
      ),
    );
  }

  void _markRestDay() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF131F33),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.actionLavenderAccent, width: 1.5),
        ),
        title: const Text(
          "¿MARCAR DÍA DE DESCANSO?",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 1.2,
          ),
        ),
        content: const Text(
          "¿Deseas activar el protocolo de recuperación? Mantendrá tu racha de entrenamiento activa.",
          style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionLavenderAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              final now = DateTime.now();
              final todayKey =
                  'day_status_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
              StorageService().setInt(todayKey, 2).then((_) {
                widget.onRefresh();
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Día de recuperación registrado."),
                    backgroundColor: AppColors.actionLavenderAccent,
                  ),
                );
              });
            },
            child: const Text("CONFIRMAR"),
          ),
        ],
      ),
    );
  }

  List<int> _calculateWeeklyStatuses() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final repo = WorkoutRepository();

    List<int> statuses = [];
    for (int i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      if (day.isAfter(now) && day.day != now.day) {
        statuses.add(0);
        continue;
      }
      if (repo.getForDate(day).isNotEmpty) {
        statuses.add(1);
      } else {
        final dayKey =
            'day_status_${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        final stored = StorageService().getInt(dayKey) ?? 0;
        statuses.add(stored);
      }
    }
    return statuses;
  }

  @override
  Widget build(BuildContext context) {
    final hasTrained = GamificationService().hasTrainedToday();
    final now = DateTime.now();
    final weeklyStatuses = _calculateWeeklyStatuses();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Stack(
        children: [
          // 1. SCENIC BACKGROUND (Continuous 100% Vector Cockpit down to Subterranean Reactor)
          const Positioned.fill(
            child: RepaintBoundary(
              child: CockpitVectorScenicBackground(),
            ),
          ),

          // 2. INTERACTIVE UI FOREGROUND
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  // Top Floating Capsule Corp Pill Header
                  FloatingCockpitHeader(onProfileTap: widget.onProfileTap),
                  const SizedBox(height: 18),

                  // Monitor Scouter CRT
                  CockpitScouterMonitor(onNavigate: widget.onNavigate),
                  const SizedBox(height: 20),

                  // Mission Action Card (Orange)
                  SciFiMissionCard(
                    subtitle: "MISIÓN DEL DÍA",
                    title: hasTrained ? "COMPLETADO" : "INICIAR ENTRENAMIENTO",
                    icon: hasTrained ? Icons.check_circle : Icons.fitness_center,
                    isCompleted: hasTrained,
                    onTap: () {
                      if (hasTrained) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("¡Entrenamiento del día completado con éxito!"),
                          ),
                        );
                      } else {
                        _startDailyWorkout();
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  // Secondary Action Cards: Libre & Descanso
                  Row(
                    children: [
                      Expanded(
                        child: SciFiMiniActionCard(
                          subtitle: "ENTRENAMIENTO LIBRE",
                          title: "LIBRE",
                          icon: Icons.bolt,
                          bgColor: AppColors.actionMint,
                          accentColor: AppColors.actionMintAccent,
                          onTap: _startFreeWorkout,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SciFiMiniActionCard(
                          subtitle: "RECUPERACIÓN",
                          title: "DESCANSO",
                          icon: Icons.spa,
                          bgColor: AppColors.actionLavender,
                          accentColor: AppColors.actionLavenderAccent,
                          onTap: _markRestDay,
                        ),
                      ),
                    ],
                  ),

                  // Transition towards Lower Deck (Level 2 - Circular Hatch Gateway)
                  const SizedBox(height: 155),

                  // Dragon Ball Pedestal (Weekly Sync)
                  CockpitDragonBallPedestal(
                    statuses: weeklyStatuses,
                    todayWeekday: now.weekday,
                  ),
                  const SizedBox(height: 32),

                  // Mission Terminal Checklist (Gravity Chamber)
                  const CockpitMissionTerminalChecklist(),

                  // Bottom padding to clear floating navigation bar
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
