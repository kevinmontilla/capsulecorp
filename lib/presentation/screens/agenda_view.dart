import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/models/routine_model.dart';
import '../../core/services/storage_service.dart';
import 'package:intl/intl.dart';
import '../../models/exercise.dart';
import '../../data/repository/agenda_repository.dart';

import '../../core/services/sync_service.dart';
import 'dart:async' as dart_async;
import 'dart:math' as math;
import '../../data/repository/workout_repository.dart';
import 'catalog_view.dart';

class AgendaView extends StatefulWidget {
  const AgendaView({super.key});

  @override
  State<AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<AgendaView> {
  // 0 = List/Timeline, 1 = Calendar
  int _viewMode = 0; 
  DateTime _selectedDate = DateTime.now();
  final AgendaRepository _repo = AgendaRepository();
  List<RoutineModel> _routines = [];
  
  // 0=None, 1=Trained, 2=Rest
  int _todayStatus = 0; 
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  final GlobalKey<_DateSelectorStripState> _stripKey = GlobalKey<_DateSelectorStripState>();
  final GlobalKey _detailsKey = GlobalKey();
  final ScrollController _calendarScrollCtrl = ScrollController();
  dart_async.StreamSubscription<String>? _syncSub;

  @override
  void initState() {
    super.initState();
    _loadRoutines();
    _loadDailyStatus();
    _syncSub = SyncService().onSyncUpdate.listen((key) {
      if (key == 'routines_v1' || key == StorageService.sessionKey || key.startsWith('day_status_')) {
        _loadRoutines();
        _loadDailyStatus();
      }
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  void _loadRoutines() {
    setState(() {
      _routines = _repo.getAllRoutines();
    });
  }

  void _loadDailyStatus() {
    final key = 'day_status_${DateFormat('yyyy-MM-dd').format(_selectedDate)}';
    setState(() {
      final manualStatus = StorageService().getInt(key);
      if (manualStatus != null && manualStatus == 2) {
         _todayStatus = 2; // Explicit rest
      } else {
         final hasSessions = WorkoutRepository().getForDate(_selectedDate).isNotEmpty;
         _todayStatus = hasSessions ? 1 : (manualStatus ?? 0);
      }
    });
  }

  void _setStatus(int status) {
    final key = 'day_status_${DateFormat('yyyy-MM-dd').format(_selectedDate)}';
    StorageService().setInt(key, status).then((_) {
      setState(() {
        _todayStatus = status;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    // Check if "Rest Day" is active for selected date
    final isRestDay = _todayStatus == 2;
    // Note: We do NOT hide routines anymore, just dim them (as per user request)

    return Scaffold(
      backgroundColor: Colors.transparent, // Handled by parent
      floatingActionButton: _viewMode == 0 && !isRestDay ? Padding(
        padding: const EdgeInsets.only(bottom: 70.0),
        child: FloatingActionButton(
          onPressed: () => _showRoutineForm(context),
          backgroundColor: AppColors.primary,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ) : null,
      body: Column(
        children: [
          // Header / Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text("AGENDA", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Theme.of(context).textTheme.bodyLarge?.color, letterSpacing: 1.5)),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.primary.withOpacity(0.3))),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.my_location, color: AppColors.primary, size: 14),
                      label: const Text('HOY', style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                      onPressed: () {
                        setState(() { 
                          _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
                          _selectedDate = DateTime.now();
                          _loadDailyStatus();
                        });
                        _stripKey.currentState?.scrollToToday();
                        if (_viewMode == 1 && _calendarScrollCtrl.hasClients) {
                          _calendarScrollCtrl.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                        }
                      }
                    ),
                  ]
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).dividerColor)
                  ),
                  child: Row(
                    children: [
                      _ViewToggleButton(icon: Icons.list, isActive: _viewMode == 0, onTap: () => setState(() => _viewMode = 0)),
                      _ViewToggleButton(icon: Icons.calendar_month, isActive: _viewMode == 1, onTap: () => setState(() => _viewMode = 1)),
                    ],
                  ),
                )
              ],
            ),
          ),
          
          if (_viewMode == 0)
             Expanded(child: _buildTimelineView(isRestDay))
          else
             Expanded(child: _buildCalendarView()),
        ],
      ),
    );
  }

  final ScrollController _timelineScrollCtrl = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentHour();
    });
  }

  void _scrollToCurrentHour() {
    if (_timelineScrollCtrl.hasClients) {
      final hour = DateTime.now().hour;
      final targetOffset = math.max(0.0, (hour * 70.0) - 120.0);
      _timelineScrollCtrl.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  List<List<RoutineModel>> _computeOverlappingGroups(List<RoutineModel> routines) {
    if (routines.isEmpty) return [];
    List<List<RoutineModel>> groups = [];
    List<RoutineModel> currentGroup = [routines.first];
    int currentGroupEnd = (routines.first.startTime.hour * 60 + routines.first.startTime.minute) + routines.first.durationMinutes;

    for (int i = 1; i < routines.length; i++) {
      final r = routines[i];
      final startMin = r.startTime.hour * 60 + r.startTime.minute;
      
      if (startMin < currentGroupEnd) {
        currentGroup.add(r);
        final endMin = startMin + r.durationMinutes;
        if (endMin > currentGroupEnd) {
          currentGroupEnd = endMin;
        }
      } else {
        groups.add(currentGroup);
        currentGroup = [r];
        currentGroupEnd = startMin + r.durationMinutes;
      }
    }
    if (currentGroup.isNotEmpty) {
      groups.add(currentGroup);
    }
    return groups;
  }

  Widget _buildTimelineView(bool isRestDay) {
    final weekday = _selectedDate.weekday;
    final dailyRoutines = _routines.where((r) => r.repeatDays.contains(weekday)).toList();
    
    dailyRoutines.sort((a, b) {
      final aMin = a.startTime.hour * 60 + a.startTime.minute;
      final bMin = b.startTime.hour * 60 + b.startTime.minute;
      return aMin.compareTo(bMin);
    });

    final overlappingGroups = _computeOverlappingGroups(dailyRoutines);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    const hourHeight = 70.0;
    const totalHeight = 24 * hourHeight;
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year && _selectedDate.month == now.month && _selectedDate.day == now.day;
    final currentMinuteOfDay = now.hour * 60 + now.minute;
    final currentTop = (currentMinuteOfDay / 60.0) * hourHeight;

    return Column(
      children: [
        _DateSelectorStrip(
          key: _stripKey,
          selectedDate: _selectedDate, 
          onDateSelected: (d) {
             setState(() { 
               _selectedDate = d; 
               _loadDailyStatus();
             });
          }
        ),
        
        if (isRestDay)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.orange.withOpacity(0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.bedtime, color: Colors.orange, size: 18),
                SizedBox(width: 10),
                Text("DÍA DE DESCANSO Y RECUPERACIÓN", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
              ],
            ),
          ),

        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final totalCanvasWidth = constraints.maxWidth - 64 - 16;
              
              return SingleChildScrollView(
                controller: _timelineScrollCtrl,
                padding: const EdgeInsets.only(top: 8, bottom: 80),
                child: SizedBox(
                  height: totalHeight,
                  child: Stack(
                    children: [
                      // Hour Grid Lines and Labels
                      for (int hour = 0; hour < 24; hour++)
                        Positioned(
                          top: hour * hourHeight,
                          left: 0,
                          right: 0,
                          child: InkWell(
                            onTap: () {
                              _showRoutineForm(
                                context,
                                initialTime: TimeOfDay(hour: hour, minute: 0),
                                initialDay: _selectedDate.weekday,
                              );
                            },
                            child: SizedBox(
                              height: hourHeight,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // The divider line exactly at top (y=0)
                                  Positioned(
                                    top: 0,
                                    left: 56,
                                    right: 16,
                                    child: Container(
                                      height: 1,
                                      color: Theme.of(context).dividerColor.withOpacity(0.4),
                                    ),
                                  ),
                                  // The time text shifted up so its center aligns with the line
                                  Positioned(
                                    top: -7,
                                    left: 14,
                                    width: 42,
                                    child: Text(
                                      "${hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)} ${hour >= 12 ? 'PM' : 'AM'}",
                                      style: TextStyle(
                                        color: isDark ? Colors.grey[500] : Colors.grey[600],
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                      // Positioned Routine Cards on the Hourly Canvas
                      for (final group in overlappingGroups)
                        for (int i = 0; i < group.length; i++) ...[
                          Builder(builder: (context) {
                            final routine = group[i];
                            final startMin = routine.startTime.hour * 60 + routine.startTime.minute;
                            final exactTopPos = (startMin / 60.0) * hourHeight;
                            final exactHeight = math.max((routine.durationMinutes / 60.0) * hourHeight, 52.0);
                            final topPos = exactTopPos + 2.0;
                            final cardHeight = exactHeight - 4.0;
                            final endHour = (startMin + routine.durationMinutes) ~/ 60;
                            final endMin = (startMin + routine.durationMinutes) % 60;
                            
                            final cardWidth = totalCanvasWidth / group.length;
                            final leftOffset = 64.0 + (i * cardWidth);
                            final rightOffset = 16.0 + ((group.length - 1 - i) * cardWidth);
                            
                            final mg = routine.muscleGroup.toLowerCase();
                            Color baseColor = AppColors.primary;
                            IconData iconData = Icons.fitness_center;
                            
                            if (mg.contains('pecho') || mg.contains('chest')) { baseColor = Colors.blue; iconData = Icons.monitor_weight; }
                            else if (mg.contains('espalda') || mg.contains('back')) { baseColor = Colors.green; iconData = Icons.rowing; }
                            else if (mg.contains('pierna') || mg.contains('leg')) { baseColor = Colors.orange; iconData = Icons.directions_run; }
                            else if (mg.contains('brazo') || mg.contains('arm') || mg.contains('bicep') || mg.contains('tricep') || mg.contains('hombro') || mg.contains('shoulder')) { baseColor = Colors.purple; iconData = Icons.sports_gymnastics; }
                            else if (mg.contains('cardio') || mg.contains('libre')) { baseColor = Colors.redAccent; iconData = Icons.favorite; }
                            else if (mg.contains('mixto') || mg.contains('full') || mg.contains('completo') || mg.contains('combinado')) { baseColor = Colors.cyan.shade700; iconData = Icons.all_inclusive; }

                            return Positioned(
                              top: topPos,
                              left: leftOffset,
                              right: rightOffset,
                              height: cardHeight,
                              child: GestureDetector(
                                onTap: () => _showRoutineForm(context, routine: routine),
                                onLongPress: () => _showRoutineActionSheet(routine),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: group.length > 1 ? 8 : 14, vertical: 8),
                                  margin: EdgeInsets.only(left: i > 0 ? 4 : 0),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        baseColor.withOpacity(isRestDay ? 0.3 : 0.85),
                                        baseColor.withOpacity(isRestDay ? 0.2 : 0.65),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
                                    boxShadow: [
                                      BoxShadow(
                                        color: baseColor.withOpacity(0.25),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      )
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      if (group.length <= 2)
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(0.25),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(iconData, color: Colors.white, size: group.length == 2 ? 14 : 18),
                                        ),
                                      if (group.length <= 2) const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              routine.title,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: group.length > 2 ? 11 : 14,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    "${routine.startTime.hour == 0 ? 12 : (routine.startTime.hour > 12 ? routine.startTime.hour - 12 : routine.startTime.hour)}:${routine.startTime.minute.toString().padLeft(2,'0')} ${routine.startTime.hour >= 12 ? 'PM' : 'AM'} - ${endHour == 0 ? 12 : (endHour > 12 ? endHour - 12 : endHour)}:${endMin.toString().padLeft(2,'0')} ${endHour >= 12 ? 'PM' : 'AM'}",
                                                    style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: group.length > 2 ? 9 : 10, fontWeight: FontWeight.w600),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (group.length == 1) ...[
                                                  const SizedBox(width: 8),
                                                  Flexible(
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                                      decoration: BoxDecoration(
                                                        color: Colors.black.withOpacity(0.3),
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: Text(
                                                        routine.muscleGroup.toUpperCase(),
                                                        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],

                  // Real-time Current Hour/Minute Marker Line (if viewing today)
                  if (isToday)
                    Positioned(
                      top: currentTop,
                      left: 48,
                      right: 0,
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF334B),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFFFF334B),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                )
                              ],
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 2,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF334B),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xFFFF334B),
                                    blurRadius: 4,
                                  )
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ); // SingleChildScrollView end
         }, // LayoutBuilder builder end
        ), // LayoutBuilder end
        ), // Expanded end
      ],
    );
  }

  void _showRoutineActionSheet(RoutineModel routine) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: AppColors.primary),
                title: const Text("Editar Misión"),
                onTap: () {
                  Navigator.pop(context);
                  _showRoutineForm(context, routine: routine);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text("Eliminar Misión", style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  await _repo.deleteRoutine(routine.id);
                  _loadRoutines();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailyRoutinesList(bool isRestDay, {bool shrinkWrap = false}) {
    final weekday = _selectedDate.weekday;
    final dailyRoutines = _routines.where((r) => r.repeatDays.contains(weekday)).toList();
    final completedSessions = WorkoutRepository().getForDate(_selectedDate);
    
    dailyRoutines.sort((a, b) {
      final aMin = a.startTime.hour * 60 + a.startTime.minute;
      final bMin = b.startTime.hour * 60 + b.startTime.minute;
      return aMin.compareTo(bMin);
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (dailyRoutines.isEmpty && completedSessions.isEmpty) {
      return Opacity(
        opacity: isRestDay ? 0.5 : 1.0,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              isRestDay ? "DÍA DE DESCANSO" : "SIN MISIONES NI ENTRENAMIENTO",
              style: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400], letterSpacing: 1.5, fontSize: 12),
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: isRestDay ? 0.5 : 1.0,
      child: ListView(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        children: [
          if (dailyRoutines.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0, top: 4.0),
              child: Text("MISIONES PROGRAMADAS", style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[700], fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            ),
            ...dailyRoutines.map((routine) => _RoutineCard(
              routine: routine, 
              onEdit: () => _showRoutineForm(context, routine: routine),
              onDelete: () async {
                 await _repo.deleteRoutine(routine.id);
                 _loadRoutines();
              },
            )),
          ],
          if (completedSessions.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(top: dailyRoutines.isNotEmpty ? 16.0 : 4.0, bottom: 12.0),
              child: Text("REGISTRO DE SESIONES", style: TextStyle(color: AppColors.capsuleGreen, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            ),
            ...completedSessions.map((session) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.capsuleGreen.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.capsuleGreen, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session.title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(session.description, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("${session.durationMinutes} min", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      Text("${session.calories.toInt()} kcal", style: const TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  )
                ],
              ),
            )),
          ]
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    final now = DateTime.now();
    final monthStart = _calendarMonth;
    final daysInMonth = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final firstWeekday = monthStart.weekday; // 1=Mon

    return SingleChildScrollView(
      controller: _calendarScrollCtrl,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month - 1, 1))),
                Text(DateFormat('MMMM yyyy').format(_calendarMonth).toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2)),
                IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: ['L', 'M', 'X', 'J', 'V', 'S', 'D'].map((e) => Expanded(
                child: Center(child: Text(e, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12))),
              )).toList(),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
            itemCount: daysInMonth + (firstWeekday - 1),
            itemBuilder: (context, index) {
              if (index < firstWeekday - 1) return const SizedBox();
              
              final dayNum = index - (firstWeekday - 1) + 1;
              final date = DateTime(_calendarMonth.year, _calendarMonth.month, dayNum);
              
              final statusKey = 'day_status_${DateFormat('yyyy-MM-dd').format(date)}';
              int status = StorageService().getInt(statusKey) ?? 0;
              if (status != 2) {
                 final hasSessions = WorkoutRepository().getForDate(date).isNotEmpty;
                 if (hasSessions) status = 1;
              }
              
              final isSelected = date.year == _selectedDate.year && date.month == _selectedDate.month && date.day == _selectedDate.day;

              return GestureDetector(
                onTap: () {
                   setState(() { _selectedDate = date; _loadDailyStatus(); }); 
                   if (_detailsKey.currentContext != null) {
                      Scrollable.ensureVisible(_detailsKey.currentContext!, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
                   }
                },
                onLongPress: () => _showStatusDialog(date),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary.withOpacity(0.4) : (date.day == now.day && date.month == now.month && date.year == now.year ? AppColors.primary.withOpacity(0.1) : Colors.transparent),
                    borderRadius: BorderRadius.circular(8),
                    border: date.day == now.day && date.month == now.month && date.year == now.year ? Border.all(color: AppColors.primary) : (isSelected ? Border.all(color: Colors.white) : null),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(dayNum.toString(), style: TextStyle(color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color, fontWeight: date.day == now.day ? FontWeight.bold : FontWeight.normal)),
                      if (status == 1)
                         Container(margin: const EdgeInsets.only(top:2), width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.capsuleGreen, shape: BoxShape.circle))
                      else if (status == 2)
                         Container(margin: const EdgeInsets.only(top:2), width: 4, height: 4, decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle))
                      else
                         const SizedBox(height: 6)
                    ],
                  ),
                ),
              );
            },
          ),
          // Daily details below calendar
          Container(
             key: _detailsKey,
             constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height * 0.4),
             padding: const EdgeInsets.all(16),
             decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
             child: _buildDailyRoutinesList(_todayStatus == 2, shrinkWrap: true),
          ),
        ],
      ),
    );
  }

  void _showStatusDialog(DateTime date) {
     showDialog(
       context: context,
       builder: (context) => SimpleDialog(
         backgroundColor: AppColors.surfaceDark,
         title: Text("ESTADO DEL DÍA ${date.day}"),
         children: [
           SimpleDialogOption(
             onPressed: () { _updateStatusFor(date, 0); Navigator.pop(context); },
             child: const Text('Sin Registro', style: TextStyle(color: Colors.grey)),
           ),
           SimpleDialogOption(
             onPressed: () { _updateStatusFor(date, 1); Navigator.pop(context); },
             child: const Text('Entrenado (Esfera)', style: TextStyle(color: AppColors.capsuleGreen)),
           ),
           SimpleDialogOption(
             onPressed: () { _updateStatusFor(date, 2); Navigator.pop(context); },
             child: const Text('Descanso (Recuperación)', style: TextStyle(color: Colors.orange)),
           ),
         ],
       )
     );
  }

  void _updateStatusFor(DateTime date, int status) {
      final key = 'day_status_${DateFormat('yyyy-MM-dd').format(date)}';
      StorageService().setInt(key, status).then((_) {
         setState(() {}); // Refresh calendar
      });
  }

  void _showRoutineForm(BuildContext context, {RoutineModel? routine, TimeOfDay? initialTime, int? initialDay}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _RoutineForm(
        initialRoutine: routine, 
        initialTime: initialTime,
        initialDay: initialDay,
        onSave: (r) async {
           await _repo.saveRoutine(r);
           _loadRoutines();
           Navigator.pop(context);
        }
      )
    );
  }
}

class _ViewToggleButton extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  const _ViewToggleButton({required this.icon, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          shape: BoxShape.circle
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _DateSelectorStrip extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;
  const _DateSelectorStrip({super.key, required this.selectedDate, required this.onDateSelected});

  @override
  State<_DateSelectorStrip> createState() => _DateSelectorStripState();
}

class _DateSelectorStripState extends State<_DateSelectorStrip> {
  final ScrollController _scrollCtrl = ScrollController();
  final int _halfDayCount = 365;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCenter(animate: false);
    });
  }

  void scrollToToday({bool animate = true}) {
    _scrollToDate(DateTime.now(), animate: animate);
  }

  void _scrollToDate(DateTime date, {bool animate = true}) {
    if (_scrollCtrl.hasClients) {
       final diff = DateTime(date.year, date.month, date.day).difference(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)).inDays;
       final index = _halfDayCount + diff;
       double screenWidth = MediaQuery.of(context).size.width;
       double offset = (index * 58.0) - (screenWidth / 2) + 29.0;
       if (animate) {
         _scrollCtrl.animateTo(offset, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
       } else {
         _scrollCtrl.jumpTo(offset);
       }
    }
  }

  @override
  void didUpdateWidget(covariant _DateSelectorStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate.day != oldWidget.selectedDate.day || widget.selectedDate.month != oldWidget.selectedDate.month || widget.selectedDate.year != oldWidget.selectedDate.year) {
      _scrollToDate(widget.selectedDate);
    }
  }

  void _scrollToCenter({bool animate = true}) {
    _scrollToDate(DateTime.now(), animate: animate);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        controller: _scrollCtrl,
        scrollDirection: Axis.horizontal,
        itemCount: _halfDayCount * 2 + 1,
        itemBuilder: (context, index) {
          final date = DateTime.now().add(Duration(days: index - _halfDayCount));
          final isSelected = date.day == widget.selectedDate.day && date.month == widget.selectedDate.month && date.year == widget.selectedDate.year;
          
          final statusKey = 'day_status_${DateFormat('yyyy-MM-dd').format(date)}';
          int status = StorageService().getInt(statusKey) ?? 0;
          if (status != 2) {
             final hasSessions = WorkoutRepository().getForDate(date).isNotEmpty;
             if (hasSessions) status = 1;
          }

          return GestureDetector(
            onTap: () {
               widget.onDateSelected(date);
               double screenWidth = MediaQuery.of(context).size.width;
               double offset = (index * 58.0) - (screenWidth / 2) + 29.0;
               _scrollCtrl.animateTo(offset, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
            },
            child: Container(
              width: 50,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
                border: isSelected ? Border.all(color: Colors.white) : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(['L','M','X','J','V','S','D'][date.weekday-1], style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(date.day.toString(), style: TextStyle(color: isSelected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : Colors.grey[600]), fontSize: 16, fontWeight: FontWeight.bold)),
                  if (status == 1)
                     Container(margin: const EdgeInsets.only(top:4), width: 4, height: 4, decoration: BoxDecoration(color: isSelected ? Colors.white : AppColors.capsuleGreen, shape: BoxShape.circle))
                  else if (status == 2)
                     Container(margin: const EdgeInsets.only(top:4), width: 4, height: 4, decoration: BoxDecoration(color: isSelected ? Colors.white : Colors.orange, shape: BoxShape.circle))
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  final RoutineModel routine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  
  const _RoutineCard({required this.routine, required this.onEdit, required this.onDelete});

  String _getRepeatSummary(List<int> days) {
    if (days.isEmpty) return "Una vez";
    if (days.length == 7) return "Todos los días";
    if (days.length == 5 && [1,2,3,4,5].every((d) => days.contains(d))) return "Lun-Vie";
    
    final sorted = List<int>.from(days)..sort();
    return sorted.map((d) => ['L','M','X','J','V','S','D'][d-1]).join(", ");
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12), 
        border: Border.all(color: Theme.of(context).dividerColor)
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.backgroundDark, borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.fitness_center, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(routine.title, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text("${routine.startTime.hour == 0 ? 12 : (routine.startTime.hour > 12 ? routine.startTime.hour - 12 : routine.startTime.hour)}:${routine.startTime.minute.toString().padLeft(2,'0')} ${routine.startTime.hour >= 12 ? 'PM' : 'AM'}", style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.2), borderRadius: BorderRadius.circular(4)), child: Text(routine.muscleGroup.toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold))),
                  ],
                ),
                const SizedBox(height: 4),
                Text(_getRepeatSummary(routine.repeatDays), style: TextStyle(color: Colors.grey[500], fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(icon: Icon(Icons.edit, color: Colors.grey[700]), onPressed: onEdit),
        ],
      ),
    );
  }
}

class _RoutineForm extends StatefulWidget {
  final RoutineModel? initialRoutine;
  final TimeOfDay? initialTime;
  final int? initialDay;
  final Function(RoutineModel) onSave;
  const _RoutineForm({this.initialRoutine, this.initialTime, this.initialDay, required this.onSave});

  @override
  State<_RoutineForm> createState() => _RoutineFormState();
}

class _RoutineFormState extends State<_RoutineForm> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  TimeOfDay _time = TimeOfDay.now();
  int _duration = 60;
  List<int> _selectedDays = [];
  List<RoutineExercise> _exercises = [];
  bool _splitIndividual = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialRoutine != null) {
      _titleCtrl.text = widget.initialRoutine!.title;
      _descCtrl.text = widget.initialRoutine!.description;
      _time = widget.initialRoutine!.startTime;
      _duration = widget.initialRoutine!.durationMinutes;
      _selectedDays = List.from(widget.initialRoutine!.repeatDays);
      _exercises = List.from(widget.initialRoutine!.exercises);
    } else {
      if (widget.initialTime != null) {
        _time = widget.initialTime!;
      }
      if (widget.initialDay != null) {
        _selectedDays = [widget.initialDay!];
      }
    }
  }

  String get _computedMuscleGroup {
    if (_exercises.isEmpty) return 'Mixto';
    final groups = _exercises.map((e) => e.muscleGroup.toLowerCase()).toSet();
    if (groups.length == 1) return _exercises.first.muscleGroup;
    return 'Mixto';
  }

  void _addExercise() {
      Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
        appBar: AppBar(
          title: const Text('SELECCIONAR EJERCICIO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 16, color: AppColors.primary)),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: AppColors.primary),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: CatalogView(
           isSelectionMode: true,
           onSelect: (ex) {
             Navigator.pop(context);
             setState(() {
                _exercises.add(RoutineExercise(
                   id: DateTime.now().millisecondsSinceEpoch.toString(),
                   exerciseId: ex['id'].toString(),
                   name: ex['name'] ?? '',
                   muscleGroup: ex['muscleGroup'] ?? 'Mixto',
                   type: 'reps',
                   targetSets: 0,
                   targetReps: 0,
                ));
             });
           }
        )
     )));
  }

  @override
  Widget build(BuildContext context) {
     return Padding(
       padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
       child: SingleChildScrollView(
         child: Column(
           mainAxisSize: MainAxisSize.min,
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             const Text("PROGRAMAR MISIÓN", style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
             const SizedBox(height: 24),
             TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Título", labelStyle: TextStyle(color: Colors.grey), contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true)),
             const SizedBox(height: 16),
             Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      readOnly: true,
                      onTap: () async {
                        final t = await showTimePicker(
                          context: context, 
                          initialTime: _time,
                          cancelText: 'CANCELAR',
                          confirmText: 'ACEPTAR',
                          builder: (context, child) {
                            return Localizations.override(
                              context: context,
                              locale: const Locale('en', 'US'),
                              child: MediaQuery(
                                data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
                                child: child!,
                              ),
                            );
                          },
                        );
                        if (t != null) setState(() => _time = t);
                      },
                      controller: TextEditingController(text: "${_time.hourOfPeriod == 0 ? 12 : _time.hourOfPeriod}:${_time.minute.toString().padLeft(2,'0')} ${_time.period == DayPeriod.am ? 'AM' : 'PM'}"),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: "Hora Inicio", 
                        labelStyle: const TextStyle(color: Colors.grey), 
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), 
                        isDense: true, 
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary))
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _duration,
                      dropdownColor: AppColors.surfaceDark,
                      isExpanded: true,
                      iconSize: 20,
                      decoration: InputDecoration(
                        labelText: "Duración (min)", 
                        labelStyle: const TextStyle(color: Colors.grey), 
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), 
                        isDense: true, 
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary))
                      ),
                      style: const TextStyle(color: Colors.white),
                        onChanged: (v) => setState(() => _duration = v!),
                        items: [30, 45, 60, 90, 120, 150, 180].map((e) => DropdownMenuItem(value: e, child: Text("$e min"))).toList(),
                      ),
                    ),
                ],
              ),
             const SizedBox(height: 24),
             Row(
               mainAxisAlignment: MainAxisAlignment.spaceBetween,
               children: [
                 const Text("EJERCICIOS", style: TextStyle(color: Colors.grey, fontSize: 12)),
                 TextButton.icon(
                   onPressed: _addExercise, 
                   icon: const Icon(Icons.add, size: 16, color: AppColors.primary), 
                   label: const Text("Agregar", style: TextStyle(color: AppColors.primary, fontSize: 12))
                 )
               ],
             ),
             if (_exercises.isEmpty)
               Container(
                 padding: const EdgeInsets.all(16),
                 decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                 child: const Center(child: Text("Sin ejercicios. Se calculará músculo mixto.", style: TextStyle(color: Colors.grey, fontSize: 12))),
               )
             else
               ListView.builder(
                 shrinkWrap: true,
                 physics: const NeverScrollableScrollPhysics(),
                 itemCount: _exercises.length,
                 itemBuilder: (context, i) {
                   final ex = _exercises[i];
                   return Container(
                     margin: const EdgeInsets.only(bottom: 8),
                     padding: const EdgeInsets.all(12),
                     decoration: BoxDecoration(color: AppColors.surfaceDark, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.2))),
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Row(
                            children: [
                              Expanded(child: Text(ex.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                              IconButton(icon: const Icon(Icons.close, size: 16, color: Colors.red), onPressed: () => setState(() => _exercises.removeAt(i)), padding: EdgeInsets.zero, constraints: const BoxConstraints(), splashRadius: 16),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: ex.type == 'time' ? 'time' : 'reps',
                                  dropdownColor: AppColors.surfaceDark,
                                  isExpanded: true,
                                  iconSize: 16,
                                  decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                  style: const TextStyle(color: Colors.white, fontSize: 13),
                                  onChanged: (v) {
                                    setState(() {
                                      _exercises[i] = RoutineExercise(id: ex.id, exerciseId: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup, type: v ?? 'reps', targetSets: ex.targetSets, targetReps: ex.targetReps, targetDurationSeconds: ex.targetDurationSeconds);
                                    });
                                  },
                                  items: const [
                                    DropdownMenuItem(value: 'reps', child: Text("Series/Repes")),
                                    DropdownMenuItem(value: 'time', child: Text("Por Tiempo")),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (ex.type == 'time')
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    key: Key('dur_${ex.id}'),
                                    initialValue: ex.targetDurationSeconds > 0 ? (ex.targetDurationSeconds ~/ 60).toString() : '',
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    decoration: InputDecoration(labelText: "Minutos", hintText: "Ej. 15", hintStyle: TextStyle(color: Colors.grey[600], fontSize: 11), labelStyle: const TextStyle(color: Colors.grey, fontSize: 11), floatingLabelBehavior: FloatingLabelBehavior.always, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                    onChanged: (v) => _exercises[i] = RoutineExercise(id: ex.id, exerciseId: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup, type: ex.type, targetSets: _exercises[i].targetSets, targetReps: _exercises[i].targetReps, targetDurationSeconds: (int.tryParse(v) ?? 0) * 60),
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    key: Key('set_${ex.id}'),
                                    initialValue: ex.targetSets > 0 ? ex.targetSets.toString() : '',
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    decoration: const InputDecoration(labelText: "Series (Opcional)", labelStyle: TextStyle(color: Colors.grey, fontSize: 11), floatingLabelBehavior: FloatingLabelBehavior.always, isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                    onChanged: (v) => _exercises[i] = RoutineExercise(id: ex.id, exerciseId: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup, type: ex.type, targetSets: int.tryParse(v) ?? 0, targetReps: _exercises[i].targetReps, targetDurationSeconds: ex.targetDurationSeconds),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    key: Key('rep_${ex.id}'),
                                    initialValue: ex.targetReps > 0 ? ex.targetReps.toString() : '',
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    decoration: const InputDecoration(labelText: "Repes (Opcional)", labelStyle: TextStyle(color: Colors.grey, fontSize: 11), floatingLabelBehavior: FloatingLabelBehavior.always, isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                    onChanged: (v) => _exercises[i] = RoutineExercise(id: ex.id, exerciseId: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup, type: ex.type, targetSets: _exercises[i].targetSets, targetReps: int.tryParse(v) ?? 0, targetDurationSeconds: ex.targetDurationSeconds),
                                  ),
                                ),
                              ],
                            )
                       ],
                     ),
                   );
                 },
               ),
              if (_exercises.length > 1)
                CheckboxListTile(
                  title: const Text("Dividir en misiones individuales", style: TextStyle(color: Colors.white, fontSize: 13)),
                  subtitle: const Text("Separa los ejercicios equitativamente en bloques separados de la agenda", style: TextStyle(color: Colors.grey, fontSize: 11)),
                  value: _splitIndividual,
                  activeColor: AppColors.primary,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (v) => setState(() => _splitIndividual = v ?? false),
                ),
             const SizedBox(height: 24),
             const Text("REPETIR", style: TextStyle(color: Colors.grey, fontSize: 12)),
             const SizedBox(height: 8),
             Row(
               mainAxisAlignment: MainAxisAlignment.spaceBetween,
               children: List.generate(7, (i) {
                 final day = i + 1;
                 final isSelected = _selectedDays.contains(day);
                 return GestureDetector(
                   onTap: () {
                     setState(() {
                       if (isSelected) _selectedDays.remove(day); else _selectedDays.add(day);
                     });
                   },
                   child: Container(
                     width: 36,
                     height: 36,
                     decoration: BoxDecoration(
                       color: isSelected ? AppColors.primary : Colors.transparent,
                       shape: BoxShape.circle,
                       border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.withOpacity(0.5)),
                     ),
                     child: Center(
                       child: Text(
                         ['L','M','M','J','V','S','D'][i],
                         style: TextStyle(
                           color: isSelected ? (Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white) : Colors.grey,
                           fontWeight: FontWeight.bold,
                           fontSize: 12
                         ),
                       ),
                     ),
                   ),
                 );
               }),
             ),
             const SizedBox(height: 32),
             SizedBox(
               width: double.infinity,
               height: 56,
               child: ElevatedButton(
                 style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                 onPressed: () {
                    if (_selectedDays.isEmpty) return;
                    final mGroup = _computedMuscleGroup;
                    final finalTitle = _titleCtrl.text.isEmpty ? 'Rutina de $mGroup' : _titleCtrl.text;
                    
                    if (_splitIndividual && _exercises.length > 1) {
                       final int chunkDuration = _duration ~/ _exercises.length;
                       int currentMin = _time.hour * 60 + _time.minute;
                       
                       for (int i = 0; i < _exercises.length; i++) {
                         final chunkTitle = _titleCtrl.text.isEmpty ? _exercises[i].name : '$finalTitle - ${_exercises[i].name}';
                         final startTime = TimeOfDay(hour: currentMin ~/ 60, minute: currentMin % 60);
                         
                         widget.onSave(RoutineModel(
                           id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
                           title: chunkTitle,
                           description: _descCtrl.text,
                           muscleGroup: _exercises[i].muscleGroup,
                           startTime: startTime,
                           durationMinutes: chunkDuration,
                           repeatDays: _selectedDays,
                           exercises: [_exercises[i]],
                         ));
                         
                         currentMin += chunkDuration;
                       }
                    } else {
                       widget.onSave(RoutineModel(
                         id: widget.initialRoutine?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                         title: finalTitle,
                         description: _descCtrl.text,
                         muscleGroup: mGroup,
                         startTime: _time,
                         durationMinutes: _duration,
                         repeatDays: _selectedDays,
                         exercises: _exercises,
                       ));
                    }
                  },
                 child: Text("GUARDAR MISIÓN", style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
               ),
             ),
             const SizedBox(height: 32),
           ],
         ),
       ),
     );
  }
}
