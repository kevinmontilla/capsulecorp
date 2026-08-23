import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/gamification_service.dart';
import '../../data/repository/workout_repository.dart';
import '../../data/repository/agenda_repository.dart';
import '../../data/models/routine_model.dart';
import 'package:capsule_corp_training/presentation/screens/weight_tracker_view.dart';
import 'package:capsule_corp_training/presentation/screens/stats_view.dart';
import 'package:capsule_corp_training/presentation/screens/agenda_view.dart';
import 'package:capsule_corp_training/presentation/screens/profile_view.dart';
import 'package:capsule_corp_training/presentation/widgets/home_components.dart';
import 'package:capsule_corp_training/presentation/screens/catalog_view.dart';
import 'package:capsule_corp_training/presentation/widgets/battle_report_dialog.dart';
import 'package:capsule_corp_training/presentation/screens/workout_session_screen.dart';
import '../../core/services/sync_service.dart';
import 'dart:async' as dart_async;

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
      if (index == 1) { // If going to weight tracker
        _previousIndex = _selectedIndex;
      }
      _selectedIndex = index;
    });
  }

  void _refreshHub() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBody: true, 
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).cardColor,
                  border: Border.all(color: AppColors.primary),
                ),
                child: const Icon(Icons.science, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
                 Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                   mainAxisAlignment: MainAxisAlignment.center,
                   children: [
                      Text('CAPSULE CORP', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, letterSpacing: 1.5, color: Theme.of(context).textTheme.bodyLarge?.color)),
                      if (SyncService().currentUser?.displayName != null)
                         Text(SyncService().currentUser!.displayName!.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.primary)),
                   ],
                 ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (c) => const ProfileView()));
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 40, height: 40,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 2),
                      color: Theme.of(context).cardColor,
                    ),
                    child: SyncService().currentUser?.photoURL != null
                        ? CircleAvatar(
                            radius: 18,
                            backgroundImage: NetworkImage(SyncService().currentUser!.photoURL!),
                            backgroundColor: Colors.transparent,
                          )
                      : CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.transparent,
                          child: Text((SyncService().currentUser?.displayName != null && SyncService().currentUser!.displayName!.isNotEmpty) ? SyncService().currentUser!.displayName![0].toUpperCase() : '?', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black, fontSize: 16)),
                        ),
                  ),
                ),
              ],
          ),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: Container(
        height: 80,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, -5))
          ]
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
             _BottomNavItem(icon: Icons.dashboard, label: 'BASE', isActive: _selectedIndex == 0, onTap: () => _onNavigate(0)),
             _BottomNavItem(icon: Icons.fitness_center, label: 'CATÁLOGO', isActive: _selectedIndex == 4, onTap: () => _onNavigate(4)),
             _BottomNavItem(icon: Icons.bar_chart, label: 'STAT', isActive: _selectedIndex == 2, onTap: () => _onNavigate(2)),
             _BottomNavItem(icon: Icons.calendar_today, label: 'AGENDA', isActive: _selectedIndex == 3, onTap: () => _onNavigate(3)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _HubView(onNavigate: _onNavigate, onRefresh: _refreshHub);
      case 1:
        return WeightTrackerView(onBack: () => _onNavigate(_previousIndex));
      case 2:
        return StatsView(onNavigate: _onNavigate); 
      case 3:
        return const AgendaView();
      case 4:
        return const CatalogView();
      default:
        return _HubView(onNavigate: _onNavigate, onRefresh: _refreshHub);
    }
  }
}

class _HubView extends StatelessWidget {
  final Function(int) onNavigate;
  final VoidCallback onRefresh;
  const _HubView({required this.onNavigate, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          ScouterHud(onNavigate: onNavigate), 
           const SizedBox(height: 32),
           ActionCommandCenter(onNavigate: onNavigate, onRefresh: onRefresh),
           const SizedBox(height: 80),
           WeeklySync(),
           const SizedBox(height: 32),
           const GravityChamberChecklist(),
           const SizedBox(height: 80), 
        ],
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback? onTap;
  
  const _BottomNavItem({
    required this.icon, 
    required this.label, 
    this.isActive = false, 
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8.0), 
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, 
                 color: isActive ? AppColors.primary : Colors.grey[600], 
                 shadows: isActive ? [ Shadow(color: AppColors.primary.withOpacity(0.8), blurRadius: 12), Shadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 24) ] : null
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(
                fontSize: 10, 
                fontWeight: FontWeight.bold, 
                letterSpacing: 1, 
                color: isActive ? AppColors.primary : Colors.grey[600],
                shadows: isActive ? [ Shadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 8) ] : null,
            )),
          ],
        ),
      ),
    );
  }
}

class ActionCommandCenter extends StatelessWidget {
  final Function(int) onNavigate;
  final VoidCallback onRefresh;
  const ActionCommandCenter({super.key, required this.onNavigate, required this.onRefresh});
  @override
  Widget build(BuildContext context) {
    // Determine status
    final hasTrained = GamificationService().hasTrainedToday(); 

    // Manual date format
    final now = DateTime.now();
    final todayKey = 'day_status_${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
    final isRestDay = StorageService().getInt(todayKey) == 2;
    
    return Column(children: [
        LargeActionCard(
          title: hasTrained ? 'COMPLETADO' : 'INICIAR ENTRENAMIENTO', 
          subtitle: 'MISIÓN DEL DÍA', 
          icon: hasTrained ? Icons.check_circle : Icons.fitness_center, 
          baseColor: AppColors.primary,
          accentColor: Colors.white,
          isFilled: true,
          onTap: () {
            if (hasTrained) {
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Entrenamiento diario completado.")));
            } else {
               // Load today's routines
               final repo = AgendaRepository();
               final todayRoutines = repo.getAllRoutines().where((r) => r.repeatDays.contains(now.weekday)).toList();
               
                if (todayRoutines.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No tienes misiones programadas para hoy.")));
               } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WorkoutSessionScreen(
                        routines: todayRoutines, 
                        onCompleted: () => onRefresh(),
                      ),
                    )
                  );
               }
            }
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: LargeActionCard(
                title: 'LIBRE', 
                subtitle: 'ENTRENAMIENTO LIBRE', 
                icon: Icons.bolt, 
                baseColor: Theme.of(context).cardColor,
                accentColor: AppColors.capsuleGreen,
                isFilled: false,
                height: 90,
                titleFontSize: 16,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WorkoutSessionScreen(
                        routines: const [], 
                        isFreeWorkout: true,
                        onCompleted: () => onRefresh(),
                      ),
                    )
                  );
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LargeActionCard(
                title: 'DESCANSO', 
                subtitle: 'RECUPERACIÓN', 
                icon: Icons.spa, 
                baseColor: Theme.of(context).cardColor,
                accentColor: const Color(0xFF2F6DC2),
                isFilled: false,
                height: 90,
                titleFontSize: 16,
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: Theme.of(context).cardColor,
                      title: Text('¿MARCAR DESCANSO?', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
                      content: Text('¿Seguro que deseas tomarte el día libre? Esto contará para tu racha de recuperación.', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.grey))),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            final now = DateTime.now();
                            final todayKey = 'day_status_${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
                            StorageService().setInt(todayKey, 2).then((_) {
                               onRefresh(); 
                               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Día de Descanso iniciado.")));
                            });
                          },
                          child: const Text('CONFIRMAR', style: TextStyle(color: Color(0xFF2F6DC2), fontWeight: FontWeight.bold))
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
    ]);
  }
}

class ScouterHud extends StatefulWidget {
  final Function(int) onNavigate;
  const ScouterHud({super.key, required this.onNavigate});

  @override
  State<ScouterHud> createState() => _ScouterHudState();
}

class _ScouterHudState extends State<ScouterHud> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // REAL STATS
    final power = GamificationService().getPowerLevel();
    final streak = GamificationService().getCurrentStreak();
    final weight = GamificationService().getLatestWeight();
    
    final powerStr = power > 9000 ? "OVER 9000!" : power.toInt().formatWithCommas(); 
    final weightStr = weight > 0 ? weight.toStringAsFixed(1) : "--";

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Light Mode adjustments
    final hudColor = isDark ? AppColors.surfaceDark.withOpacity(0.8) : Colors.white;
    final borderColor = isDark ? AppColors.capsuleGreen.withOpacity(0.3) : AppColors.primary.withOpacity(0.3);
    final shadowColor = isDark ? AppColors.capsuleGreen.withOpacity(0.1) : Colors.black.withOpacity(0.1);
    final scanLineColor = isDark ? Colors.black.withOpacity(0.15) : Colors.green.withOpacity(0.05); // Subtle green scanline in light
    final textColor = isDark ? Colors.white : Colors.black;
    final cornerColor = isDark ? Colors.grey : Colors.grey[400]!;

    return Stack(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: hudColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(color: shadowColor, blurRadius: 20, spreadRadius: 1)
            ]
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                // LED Scanline Texture (Animated)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: _ScanLinePainter(offset: _controller.value * 4.0, color: scanLineColor),
                      );
                    }
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Text(powerStr, style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: textColor, height: 1, shadows: [Shadow(color: AppColors.capsuleGreen.withOpacity(isDark?1:0.3), blurRadius: 10)])),
                      const SizedBox(height: 4),
                      Container(width: double.infinity, padding: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!))),
                         child: Text('NIVEL DE PODER ACTUAL', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600], fontWeight: FontWeight.bold, letterSpacing: 2))),
                      const SizedBox(height: 16),
                      Row(children: [
                          Expanded(child: StatBox(
                              label: 'PESO', 
                              value: weightStr, 
                              unit: 'KG', 
                              unitColor: AppColors.primary,
                              onTap: () => widget.onNavigate(1),
                          )),
                          const SizedBox(width: 16),
                          Expanded(child: StatBox(label: 'RACHA', value: streak.toString(), unit: 'DÍAS', unitColor: AppColors.capsuleGreen)),
                      ])
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

extension IntFormatting on int {
  String formatWithCommas() {
    return toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }
}

class _ScanLinePainter extends CustomPainter {
  final double offset;
  final Color color;
  _ScanLinePainter({required this.offset, this.color = Colors.black45});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    // Draw lines with offset
    const double spacing = 4.0;
    
    for (double i = -spacing; i < size.height + spacing; i += spacing) {
      double y = (i + offset) % (size.height + spacing);
      if (y < 0) y += size.height + spacing;
      
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  @override
  bool shouldRepaint(covariant _ScanLinePainter oldDelegate) => oldDelegate.offset != offset;
}



class WeeklySync extends StatelessWidget {
  const WeeklySync({super.key});
  @override
  Widget build(BuildContext context) {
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
         final dayKey = 'day_status_${day.year}-${day.month.toString().padLeft(2,'0')}-${day.day.toString().padLeft(2,'0')}';
         final stored = StorageService().getInt(dayKey) ?? 0;
         statuses.add(stored);
       }
    }
    
    int collectedCount = statuses.where((s) => s > 0).length;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('SINCRONIZACIÓN SEMANAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.grey[400] : Colors.grey[700], letterSpacing: 1.5)),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(4), border: Border.all(color: AppColors.primary.withOpacity(0.2))),
              child: Text('${collectedCount}/7 RECOLECTADO', style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 16),
        Container(
          height: 100, 
          padding: const EdgeInsets.symmetric(horizontal: 16), 
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : theme.cardColor, 
            borderRadius: BorderRadius.circular(16), 
            border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))
          ),
          child: Stack(alignment: Alignment.center, children: [
              Container(height: 2, color: isDark ? Colors.grey[700] : Colors.grey[300]),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(7, (index) {
                  final ballNumber = index + 1;
                  return _DragonBall(
                    stars: ballNumber, 
                    status: statuses[index], 
                    isToday: ballNumber == now.weekday
                  );
              }))
            ]))]);
  }
}

class _DragonBall extends StatefulWidget {
  final int stars;
  final int status; // 0=None, 1=Trained, 2=Rest
  final bool isToday;
  const _DragonBall({required this.stars, required this.status, this.isToday = false});

  @override
  State<_DragonBall> createState() => _DragonBallState();
}

class _DragonBallState extends State<_DragonBall> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut)
    );

    if (widget.isToday) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_DragonBall oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isToday != oldWidget.isToday) {
      if (widget.isToday) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ball = AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: widget.status > 0 ? _scaleAnimation.value : 1.0,
          child: _buildBall(),
        );
      }
    );

    if (widget.isToday) {
      return Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          ball,
          Positioned(
            top: -24, 
            child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
              child: const Text("HOY", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      );
    }
    return ball;
  }

  Widget _buildBall() {
    if (widget.status == 0) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.grey[400], 
          shape: BoxShape.circle,
          border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey[300]!), 
        ),
      );
    }
    
    final isRest = widget.status == 2;
    
    return Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: AppColors.backgroundDark, 
        shape: BoxShape.circle,
        gradient: isRest 
          ? LinearGradient(
              colors: [Colors.orange[900]!, Colors.brown[900]!], 
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : LinearGradient(
              colors: [Colors.orange[400]!, Colors.orange[700]!], 
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
        border: Border.all(color: isRest ? Colors.orange[900]! : Colors.orange[300]!),
        boxShadow: widget.isToday && !isRest
        ? [
             BoxShadow(color: AppColors.primary.withOpacity(0.8), blurRadius: 15, spreadRadius: 2),
             BoxShadow(color: Colors.orange.withOpacity(0.5), blurRadius: 10)
            ]
          : [
             BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 8)
            ],
        ),
        child: Stack(
          children: _buildStars(),
        ),
      );
  }

  List<Widget> _buildStars() {
    const double size = 36.0;
    const double iconSize = 10.0; // Increased size slightly
    const double center = (size - iconSize) / 2;
    const double radius = 10.0; // Perfect radius to keep stars inside

    Widget star(double dx, double dy) {
      return Positioned(
        left: center + dx,
        top: center + dy,
        child: const Icon(Icons.star, color: Color(0xFFD32F2F), size: iconSize), // Richer red
      );
    }

    switch (widget.stars) {
      case 1: 
        return [star(0, 0)];
      case 2: 
        return [star(0, -radius/1.2), star(0, radius/1.2)];
      case 3: 
        return [
          star(0, -radius), 
          star(-radius * 0.866, radius * 0.5), 
          star(radius * 0.866, radius * 0.5)
        ];
      case 4: 
        return [
          star(-radius*0.7, -radius*0.7), 
          star(radius*0.7, -radius*0.7), 
          star(-radius*0.7, radius*0.7), 
          star(radius*0.7, radius*0.7)
        ];
      case 5:
        return List.generate(5, (i) {
           double angle = -pi / 2 + (i * 2 * pi / 5);
           return star(cos(angle) * radius, sin(angle) * radius);
        });
      case 6:
        return List.generate(6, (i) {
           double angle = -pi / 2 + (i * 2 * pi / 6);
           return star(cos(angle) * radius, sin(angle) * radius);
        });
      case 7:
        final List<Widget> starsList = [star(0, 0)];
        starsList.addAll(List.generate(6, (i) {
           double angle = -pi / 2 + (i * 2 * pi / 6);
           return star(cos(angle) * radius, sin(angle) * radius);
        }));
        return starsList;
      default: 
        return [];
    }
  }
}

class _ChecklistItemModel {
  String id;
  String label;
  bool isCompleted;

  _ChecklistItemModel({required this.id, required this.label, required this.isCompleted});

  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'isCompleted': isCompleted};
  factory _ChecklistItemModel.fromJson(Map<String, dynamic> json) => 
      _ChecklistItemModel(id: json['id'], label: json['label'], isCompleted: json['isCompleted']);
}

class GravityChamberChecklist extends StatefulWidget {
  const GravityChamberChecklist({super.key});

  @override
  State<GravityChamberChecklist> createState() => _GravityChamberChecklistState();
}

class _GravityChamberChecklistState extends State<GravityChamberChecklist> {
  List<_ChecklistItemModel> _items = [];
  dart_async.StreamSubscription<String>? _syncSub;

  @override
  void initState() {
    super.initState();
    _loadState();
    _syncSub = SyncService().onSyncUpdate.listen((key) {
      if (key == 'gravity_checklist_v1') {
        _loadState();
      }
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  void _loadState() {
    final jsonStr = StorageService().getString('gravity_checklist_v1');
    if (jsonStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        setState(() {
          _items = decoded
              .map((e) => _ChecklistItemModel.fromJson(e))
              .where((e) => e.label.trim().isNotEmpty)
              .toList();
        });
      } catch (e) {
        _seedDefault();
      }
    } else {
      _seedDefault();
    }
  }

  void _seedDefault() {
    setState(() {
      _items = [
        _ChecklistItemModel(id: '1', label: 'Superávit Calórico', isCompleted: false),
        _ChecklistItemModel(id: '2', label: 'Ingesta de Creatina', isCompleted: false),
        _ChecklistItemModel(id: '3', label: '8h Sueño Regenerador', isCompleted: false),
      ];
    });
    _saveState();
  }

  void _saveState() {
    final jsonStr = jsonEncode(_items.map((e) => e.toJson()).toList());
    StorageService().setString('gravity_checklist_v1', jsonStr);
  }

  void _toggle(String id) {
    setState(() {
      final item = _items.firstWhere((e) => e.id == id);
      item.isCompleted = !item.isCompleted;
    });
    _saveState();
  }

  void _addItem(String label) {
    if (label.trim().isEmpty) return;
    setState(() {
      _items.add(_ChecklistItemModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: label.trim(),
        isCompleted: false
      ));
    });
    _saveState();
  }

  void _editItem(String id, String newLabel) {
    if (newLabel.trim().isEmpty) return;
    setState(() {
      final item = _items.firstWhere((e) => e.id == id);
      item.label = newLabel.trim();
    });
    _saveState();
  }

  void _deleteItem(String id) {
    setState(() {
      _items.removeWhere((e) => e.id == id);
    });
    _saveState();
  }

  void _confirmDelete(_ChecklistItemModel item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: const Text('Eliminar Protocolo', style: TextStyle(color: Colors.red)),
        content: Text('¿Seguro que deseas eliminar "${item.label}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () {
              _deleteItem(item.id);
              Navigator.pop(context);
            },
            child: const Text('ELIMINAR', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))
          ),
        ],
      )
    );
  }

  void _showAddDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('Añadir Protocolo', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
          decoration: const InputDecoration(hintText: 'Descripción del protocolo', hintStyle: TextStyle(color: Colors.grey)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
          TextButton(onPressed: () {
            if (controller.text.isNotEmpty) {
              _addItem(controller.text);
              Navigator.pop(context);
            }
          }, child: const Text('AÑADIR', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  void _showEditDialog(_ChecklistItemModel item) {
    final controller = TextEditingController(text: item.label);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('Editar Protocolo', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
          decoration: const InputDecoration(hintText: 'Descripción del protocolo', hintStyle: TextStyle(color: Colors.grey)),
        ),
        actions: [
          TextButton(onPressed: () {
             _deleteItem(item.id);
             Navigator.pop(context);
          }, child: const Text('ELIMINAR', style: TextStyle(color: Colors.red))),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
          TextButton(onPressed: () {
            if (controller.text.isNotEmpty) {
              _editItem(item.id, controller.text);
              Navigator.pop(context);
            }
          }, child: const Text('GUARDAR', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [ 
            const Icon(Icons.settings, color: AppColors.primary, size: 16), 
            const SizedBox(width: 8),
            const Expanded(child: Text('PROTOCOLOS CÁMARA GRAVEDAD', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5))),
            IconButton(
              icon: const Icon(Icons.add, color: AppColors.primary, size: 20),
              onPressed: _showAddDialog,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            )
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Theme.of(context).cardColor, 
            borderRadius: BorderRadius.circular(16)
          ),
          child: _items.isEmpty
            ? InkWell(
                onTap: _showAddDialog,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Icon(Icons.playlist_add_check_rounded, color: Colors.grey[600], size: 28),
                      const SizedBox(height: 8),
                      Text(
                        "SIN PROTOCOLOS ASIGNADOS\nToca aquí o el botón '+' para añadir un hábito",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[500], fontSize: 11, letterSpacing: 0.5, height: 1.4),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: _items.map((item) {
                   return InkWell(
                     onTap: () => _toggle(item.id),
                     onLongPress: () => _showEditDialog(item),
                     child: Padding(
                       padding: const EdgeInsets.symmetric(vertical: 8),
                       child: Row(
                         children: [
                           Container(
                             width: 20, height: 20,
                             decoration: BoxDecoration(
                               color: item.isCompleted ? AppColors.primary : Colors.transparent,
                               border: Border.all(color: item.isCompleted ? AppColors.primary : Colors.grey),
                               shape: BoxShape.circle
                             ),
                             child: item.isCompleted ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
                           ),
                           const SizedBox(width: 12),
                           Expanded(child: Text(item.label, style: TextStyle(color: item.isCompleted ? Colors.grey : (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black), decoration: item.isCompleted ? TextDecoration.lineThrough : null))),
                           IconButton(
                             icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                             padding: EdgeInsets.zero,
                             constraints: const BoxConstraints(),
                             onPressed: () => _confirmDelete(item),
                           ),
                         ],
                       ),
                     ),
                   );
                }).toList()
              ),
        ),
    ]);
  }
}

