import 'package:flutter/material.dart';
import 'dart:convert';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/gamification_service.dart';
import '../../data/repository/workout_repository.dart';

import 'package:capsule_corp_training/presentation/screens/weight_tracker_view.dart';
import 'package:capsule_corp_training/presentation/screens/stats_view.dart';
import 'package:capsule_corp_training/presentation/screens/agenda_view.dart';
import 'package:capsule_corp_training/presentation/screens/profile_view.dart';
import 'package:capsule_corp_training/presentation/widgets/home_components.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  void _onNavigate(int index) {
    setState(() {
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
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Icon(Icons.science, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black, size: 20),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text('CAPSULE CORP', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.grey)),
                   Text('SISTEMA LISTO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2.0, color: AppColors.primary)),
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
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 2),
                    color: Theme.of(context).cardColor,
                  ),
                  child: Center(
                    child: Text('K', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 16)),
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
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
             _BottomNavItem(icon: Icons.dashboard, label: 'BASE', isActive: _selectedIndex == 0, onTap: () => _onNavigate(0)),
             _BottomNavItem(icon: Icons.restaurant_menu, label: 'NUTRICIÓN', isActive: _selectedIndex == 1, onTap: () => _onNavigate(1)),
             _BottomNavItem(icon: Icons.bar_chart, label: 'ESTADÍSTICAS', isActive: _selectedIndex == 2, onTap: () => _onNavigate(2)),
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
        return const WeightTrackerView();
      case 2:
        return const StatsView(); 
      case 3:
        return const AgendaView();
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
          const ScouterHud(), 
           const SizedBox(height: 32),
           ActionCommandCenter(onNavigate: onNavigate, onRefresh: onRefresh),
           const SizedBox(height: 32),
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
            Icon(icon, color: isActive ? AppColors.primary : Colors.grey, shadows: isActive ? [ const Shadow(color: AppColors.primary, blurRadius: 8) ] : null),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1, color: isActive ? Theme.of(context).primaryColor : Theme.of(context).disabledColor)),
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
    // Determine status (stubbed for now as GamificationService might be involved)
    final hasTrained = false; 

    // Manual date format
    final now = DateTime.now();
    final todayKey = 'day_status_${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
    final isRestDay = StorageService().getInt(todayKey) == 2;
    
    return Column(children: [
        LargeActionCard(
          title: hasTrained ? 'COMPLETADO' : 'ENTRENAR', 
          subtitle: 'SIMULACIÓN DE COMBATE', 
          icon: hasTrained ? Icons.check_circle : Icons.fitness_center, 
          baseColor: AppColors.primary,
          accentColor: Colors.white,
          isFilled: true,
          onTap: () {
            if (hasTrained) {
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Entrenamiento diario completado.")));
            } else {
               onNavigate(3); 
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Iniciando Simulación...")));
            }
          },
        ),
        const SizedBox(height: 16),
        LargeActionCard(
          title: 'DÍA DE DESCANSO', 
          subtitle: 'CÁMARA DE RECUPERACIÓN', 
          icon: Icons.spa, 
          baseColor: Theme.of(context).cardColor,
          accentColor: const Color(0xFF2F6DC2),
          isFilled: false,
          height: 80,
          titleFontSize: 20,
          onTap: () {
            final now = DateTime.now();
            final todayKey = 'day_status_${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
            StorageService().setInt(todayKey, 2).then((_) {
               onRefresh(); 
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Día de Descanso iniciado.")));
            });
          },
        ),
    ]);
  }
}

class ScouterHud extends StatefulWidget {
  const ScouterHud({super.key});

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
    final scanLineColor = isDark ? Colors.black.withOpacity(0.4) : Colors.green.withOpacity(0.05); // Subtle green scanline in light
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
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          // Blinking Icon
                          FadeTransition(
                            opacity: _controller,
                            child: const Icon(Icons.visibility, color: AppColors.capsuleGreen, size: 16)
                          ),
                          const SizedBox(width: 8),
                          const Text('SCOUTER_HUD_V2.1', style: TextStyle(fontFamily: 'monospace', color: AppColors.capsuleGreen, fontSize: 12, letterSpacing: 2)),
                      ]),
                      const SizedBox(height: 12),
                      Text(powerStr, style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: textColor, height: 1, shadows: [Shadow(color: AppColors.capsuleGreen.withOpacity(isDark?1:0.3), blurRadius: 10)])),
                      const SizedBox(height: 4),
                      Container(width: double.infinity, padding: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!))),
                         child: Text('NIVEL DE PODER ACTUAL', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600], fontWeight: FontWeight.bold, letterSpacing: 2))),
                      const SizedBox(height: 16),
                      Row(children: [
                          Expanded(child: StatBox(label: 'PESO', value: weightStr, unit: 'KG', unitColor: AppColors.primary)),
                          SizedBox(width: 16),
                          Expanded(child: StatBox(label: 'RACHA', value: streak.toString(), unit: 'DÍAS', unitColor: AppColors.capsuleGreen)),
                      ])
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(top: -1, right: -1, child: CustomPaint(size: const Size(20, 20), painter: _CornerPainter(isTopRight: true, color: cornerColor))),
        Positioned(bottom: -1, left: -1, child: CustomPaint(size: const Size(20, 20), painter: _CornerPainter(isTopRight: false, color: cornerColor))),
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

class _CornerPainter extends CustomPainter {
  final bool isTopRight;
  final Color color;
  _CornerPainter({required this.isTopRight, this.color = Colors.grey});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final path = Path();
    if (isTopRight) {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, 0); 
      path.lineTo(0, size.height);
      path.lineTo(size.width, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    const double iconSize = 8.0;
    const double center = (size - iconSize) / 2;

    Widget star(double left, double top) {
      return Positioned(
        left: left,
        top: top,
        child: const Icon(Icons.star, color: Color(0xFFB71C1C), size: iconSize),
      );
    }

    switch (widget.stars) {
      case 1: return [star(center, center)];
      case 2: return [star(center, center - 6), star(center, center + 6)];
      case 3: return [star(center, center - 7), star(center - 7, center + 5), star(center + 7, center + 5)];
      case 4: return [star(center - 5, center - 8), star(center + 5, center - 8), star(center - 8, center + 3), star(center + 8, center + 3)];
      case 5: return [star(center, center - 9), star(center - 8, center - 2), star(center + 8, center - 2), star(center - 5, center + 8), star(center + 5, center + 8)];
      case 6: return [star(center - 6, center - 9), star(center + 6, center - 9), star(center - 9, center), star(center + 9, center), star(center - 6, center + 9), star(center + 6, center + 9)];
      case 7: return [star(center, center), star(center, center - 10), star(center + 8, center - 5), star(center + 8, center + 5), star(center, center + 10), star(center - 8, center + 5), star(center - 8, center - 5)];
      default: return [];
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

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  void _loadState() {
    final jsonStr = StorageService().getString('gravity_checklist_v1');
    if (jsonStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        setState(() {
          _items = decoded.map((e) => _ChecklistItemModel.fromJson(e)).toList();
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
    setState(() {
      _items.add(_ChecklistItemModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: label,
        isCompleted: false
      ));
    });
    _saveState();
  }

  void _editItem(String id, String newLabel) {
    setState(() {
      final item = _items.firstWhere((e) => e.id == id);
      item.label = newLabel;
    });
    _saveState();
  }

  void _deleteItem(String id) {
    setState(() {
      _items.removeWhere((e) => e.id == id);
    });
    _saveState();
  }

  void _showAddDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        title: const Text('Añadir Protocolo', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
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
        backgroundColor: AppColors.surfaceDark,
        title: const Text('Editar Protocolo', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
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
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Theme.of(context).cardColor, 
            borderRadius: BorderRadius.circular(16)
          ),
          child: Column(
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

