import '../../data/models/workout_session_model.dart';
import '../../core/services/exercise_catalog.dart';
import '../widgets/session_sheet.dart';
import '../widgets/ship_kit.dart';
import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/models/routine_model.dart';
import '../../data/my_week.dart';
import '../../core/services/storage_service.dart';
import 'package:intl/intl.dart';
import '../../data/repository/agenda_repository.dart';

import '../../core/services/sync_service.dart';
import 'dart:async' as dart_async;
import 'dart:math' as math;
import '../../data/repository/workout_repository.dart';
import 'catalog_view.dart';
import '../../core/config/theme/ship_palette.dart';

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

  @override
  Widget build(BuildContext context) {
    // Check if "Rest Day" is active for selected date
    final isRestDay = _todayStatus == 2;
    // Note: We do NOT hide routines anymore, just dim them (as per user request)

    return Scaffold(
      backgroundColor: Colors.transparent, // Handled by parent
      floatingActionButton: _viewMode == 0 && !isRestDay ? Padding(
        padding: const EdgeInsets.only(bottom: 96.0),
        child: Tooltip(
          message: 'Nueva misión',
          child: SizedBox(
            width: 124,
            child: ShipButton(label: 'Misión', icon: Icons.add, onTap: () => _showRoutineForm(context)),
          ),
        ),
      ) : null,
      body: ShipBackdrop(child: SafeArea(bottom: false, child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: ShipConsole(
              children: [
                ShipHeader(
                  title: 'Agenda',
                  actions: [
                    TextButton(
                      onPressed: _goToToday,
                      child: const Text('Hoy',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 4),
                    ShipTabs(
                      iconsOnly: true,
                      items: const [(Icons.view_day, 'Día'), (Icons.calendar_month, 'Mes')],
                      index: _viewMode,
                      onChanged: (i) => setState(() => _viewMode = i),
                    ),
                  ],
                ),
                if (_viewMode == 0)
                  _DateSelectorStrip(
                    key: _stripKey,
                    selectedDate: _selectedDate,
                    onDateSelected: (d) {
                      setState(() => _selectedDate = d);
                      _loadDailyStatus();
                    },
                  ),
              ],
            ),
          ),

          if (_viewMode == 0)
             Expanded(child: _buildTimelineView(isRestDay))
          else
             Expanded(child: _buildCalendarView()),
        ],
      ))),
    );
  }

  void _goToToday() {
    setState(() {
      _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
      _selectedDate = DateTime.now();
    });
    _loadDailyStatus();
    _stripKey.currentState?.scrollToToday();
    if (_viewMode == 1 && _calendarScrollCtrl.hasClients) {
      _calendarScrollCtrl.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  static String _hm(int minutes) {
    final h = minutes ~/ 60 % 24;
    return '${h % 12 == 0 ? 12 : h % 12}:${(minutes % 60).toString().padLeft(2, '0')} ${h >= 12 ? 'PM' : 'AM'}';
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

    final ship = ShipPalette.of(context);
    const hourHeight = 70.0;
    const totalHeight = 24 * hourHeight;
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year && _selectedDate.month == now.month && _selectedDate.day == now.day;
    final currentMinuteOfDay = now.hour * 60 + now.minute;
    final currentTop = (currentMinuteOfDay / 60.0) * hourHeight;

    return Column(
      children: [
        if (isRestDay)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
            child: InsetWell(
              child: Row(
                children: [
                  Icon(Icons.spa, color: ship.readable(AppColors.actionLavenderAccent), size: 20),
                  const SizedBox(width: 10),
                  Text('Día de descanso',
                      style: TextStyle(
                          color: ship.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),

        for (final session in WorkoutRepository().getForDate(_selectedDate).take(2))
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: _sessionPlate(session),
          ),

        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final totalCanvasWidth = constraints.maxWidth - 64 - 16;
              
              return SingleChildScrollView(
                controller: _timelineScrollCtrl,
                padding: const EdgeInsets.only(top: 10, bottom: 110),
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
                                      color: ship.line,
                                    ),
                                  ),
                                  // The time text shifted up so its center aligns with the line
                                  Positioned(
                                    top: -7,
                                    left: 12,
                                    width: 46,
                                    child: Text(
                                      "${hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)} ${hour >= 12 ? 'PM' : 'AM'}",
                                      style: TextStyle(
                                        color: ship.inkSoft,
                                        fontSize: 13,
                                        height: 1.1,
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
                            
                            final cardWidth = totalCanvasWidth / group.length;
                            final leftOffset = 64.0 + (i * cardWidth);
                            final rightOffset = 16.0 + ((group.length - 1 - i) * cardWidth);
                            
                            final face = muscleColor(routine.muscleGroup);
                            final ink = face.computeLuminance() > 0.24
                                ? ShipPalette.plateInk
                                : Colors.white;

                            return Positioned(
                              top: topPos,
                              left: leftOffset,
                              right: rightOffset,
                              height: cardHeight,
                              child: GestureDetector(
                                onTap: () => _showRoutineForm(context, routine: routine),
                                onLongPress: () => _showRoutineActionSheet(routine),
                                child: Opacity(
                                  opacity: isRestDay ? 0.55 : 1,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: group.length > 1 ? 9 : 14, vertical: 4),
                                    margin: EdgeInsets.only(left: i > 0 ? 4 : 0),
                                    decoration: shipKey(ship, radius: 12, color: face),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                            maxWidth: math.max(
                                                40, cardWidth - (group.length > 1 ? 24 : 30))),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(routine.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    color: ink,
                                                    fontSize: 15,
                                                    height: 1.25,
                                                    fontWeight: FontWeight.w700)),
                                            Text(
                                                '${_hm(startMin)} – ${_hm(startMin + routine.durationMinutes)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    color: ink, fontSize: 13, height: 1.25)),
                                          ],
                                        ),
                                      ),
                                    ),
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
                                color: AppColors.danger, shape: BoxShape.circle),
                          ),
                          const Expanded(
                              child: ColoredBox(
                                  color: AppColors.danger, child: SizedBox(height: 2))),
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
    showShipSheet(
      context,
      title: routine.title,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShipButton(
            label: 'Editar misión',
            icon: Icons.edit,
            onTap: () {
              Navigator.pop(sheet);
              _showRoutineForm(context, routine: routine);
            },
          ),
          const SizedBox(height: 10),
          ShipButton(
            label: 'Eliminar misión',
            icon: Icons.delete,
            kind: ShipActionKind.danger,
            onTap: () async {
              Navigator.pop(sheet);
              await _repo.deleteRoutine(routine.id);
              _loadRoutines();
            },
          ),
        ],
      ),
    );
  }

  Widget _sessionPlate(WorkoutSessionModel session) => SessionPlate(
        session: session,
        onTap: () => showSessionSheet(context, session, () {
          if (mounted) setState(_loadDailyStatus);
        }),
      );

  Widget _heading(String text) => Text(text,
      style: TextStyle(
          color: ShipPalette.of(context).ink, fontSize: 16, fontWeight: FontWeight.w700));

  Widget _buildDailyRoutinesList(bool isRestDay, {bool shrinkWrap = false}) {
    final weekday = _selectedDate.weekday;
    final dailyRoutines = _routines.where((r) => r.repeatDays.contains(weekday)).toList();
    final completedSessions = WorkoutRepository().getForDate(_selectedDate);
    
    dailyRoutines.sort((a, b) {
      final aMin = a.startTime.hour * 60 + a.startTime.minute;
      final bMin = b.startTime.hour * 60 + b.startTime.minute;
      return aMin.compareTo(bMin);
    });

    if (dailyRoutines.isEmpty && completedSessions.isEmpty) {
      return Opacity(
        opacity: isRestDay ? 0.5 : 1.0,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              isRestDay ? 'Día de descanso' : 'Sin misiones ni entrenamientos este día.',
              style: TextStyle(color: ShipPalette.of(context).inkSoft, fontSize: 15),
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
              child: _heading('Misiones programadas'),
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
              child: _heading('Entrenamientos guardados'),
            ),
            ...completedSessions.map((session) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _sessionPlate(session),
            )),
          ]
        ],
      ),
    );
  }

  static String _monthName(DateTime d) {
    final name = DateFormat("MMMM 'de' yyyy", 'es').format(d);
    return name[0].toUpperCase() + name.substring(1);
  }

  Widget _buildCalendarView() {
    final ship = ShipPalette.of(context);
    final now = DateTime.now();
    final monthStart = _calendarMonth;
    final daysInMonth = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final firstWeekday = monthStart.weekday; // 1 = lunes
    void move(int months) => setState(() =>
        _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + months, 1));

    return SingleChildScrollView(
      controller: _calendarScrollCtrl,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            child: ShipConsole(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: [
                      IconButton(
                          tooltip: 'Mes anterior',
                          icon: Icon(Icons.chevron_left, color: ship.ink),
                          onPressed: () => move(-1)),
                      Expanded(
                        child: Text(_monthName(_calendarMonth),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: ship.ink, fontSize: 17, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                          tooltip: 'Mes siguiente',
                          icon: Icon(Icons.chevron_right, color: ship.ink),
                          onPressed: () => move(1)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final d in const ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
                            Expanded(
                              child: Text(d,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: ship.inkSoft, fontSize: 14)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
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

              final isToday = date.day == now.day && date.month == now.month && date.year == now.year;

              final ink = isSelected ? ShipPalette.plateInk : ship.ink;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _selectedDate = date);
                  _loadDailyStatus();
                  if (_detailsKey.currentContext != null) {
                    Scrollable.ensureVisible(_detailsKey.currentContext!,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
                  }
                },
                onLongPress: () => _showStatusDialog(date),
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: isSelected
                      ? shipKey(ship, active: true, radius: 12)
                      : isToday
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.actionOrange, width: 2))
                          : null,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$dayNum',
                          style: TextStyle(
                              color: ink,
                              fontSize: 15.5,
                              fontWeight:
                                  isToday || isSelected ? FontWeight.w700 : FontWeight.w400)),
                      const SizedBox(height: 2),
                      _StatusDot(status: status, selected: isSelected),
                    ],
                  ),
                ),
              );
            },
          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Daily details below calendar
          Container(
             key: _detailsKey,
             constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height * 0.4),
             padding: const EdgeInsets.fromLTRB(12, 0, 12, 110),
             child: _buildDailyRoutinesList(_todayStatus == 2, shrinkWrap: true),
          ),
        ],
      ),
    );
  }

  void _showStatusDialog(DateTime date) {
    void set(BuildContext c, int status) {
      _updateStatusFor(date, status);
      Navigator.pop(c);
    }

    showDialog(
      context: context,
      builder: (c) => ShipDialog(
        title: 'Día ${date.day}',
        message: '¿Qué hiciste este día?',
        actions: [
          ShipAction('Entrené', () => set(c, 1)),
          ShipAction('Descansé', () => set(c, 2), kind: ShipActionKind.plain),
          ShipAction('Sin registro', () => set(c, 0), kind: ShipActionKind.plain),
        ],
      ),
    );
  }

  void _updateStatusFor(DateTime date, int status) {
      final key = 'day_status_${DateFormat('yyyy-MM-dd').format(date)}';
      StorageService().setInt(key, status).then((_) {
         setState(() {}); // Refresh calendar
      });
  }

  void _showRoutineForm(BuildContext context, {RoutineModel? routine, TimeOfDay? initialTime, int? initialDay}) {
    showShipSheet(
      context,
      title: routine == null ? 'Nueva misión' : 'Editar misión',
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (routine == null && !_routines.any((r) => r.id.startsWith(myWeekId))) ...[
            ShipButton(
              label: 'Cargar mi rutina semanal',
              icon: Icons.event_repeat,
              kind: ShipActionKind.plain,
              onTap: () => _loadMyWeek(sheet),
            ),
            const SizedBox(height: 20),
          ],
          _RoutineForm(
            initialRoutine: routine,
            initialTime: initialTime,
            initialDay: initialDay,
            onSave: (r) async {
              await _repo.saveRoutine(r);
              _loadRoutines();
            },
            onDone: () => Navigator.pop(sheet),
          ),
        ],
      ),
    );
  }

  Future<void> _loadMyWeek(BuildContext sheet) async {
    final time = await showTimePicker(
      context: sheet,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
      helpText: '¿A qué hora entrenas?',
      cancelText: 'Cancelar',
      confirmText: 'Cargar',
      // AM/PM, como el resto de la agenda.
      builder: (context, child) => Localizations.override(
        context: context,
        locale: const Locale('en', 'US'),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        ),
      ),
    );
    if (time == null) return;
    await ExerciseCatalog.load();
    for (final r in myWeek(time)) {
      await _repo.saveRoutine(r);
    }
    if (!mounted) return;
    _loadRoutines();
    if (sheet.mounted) Navigator.pop(sheet);
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rutina cargada: 5 misiones, de lunes a viernes.')));
  }
}

/// Punto del día: verde entrenado, lavanda descanso.
class _StatusDot extends StatelessWidget {
  final int status;
  final bool selected;
  const _StatusDot({required this.status, required this.selected});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    if (status == 0) return const SizedBox(height: 6);
    return ShipLed(
        size: 6,
        color: selected
            ? ShipPalette.plateInk
            : ship.readable(
                status == 1 ? AppColors.actionMintAccent : AppColors.actionLavenderAccent));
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
       final offset = index * 54.0 - _scrollCtrl.position.viewportDimension / 2 + 27;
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
    final ship = ShipPalette.of(context);
    return SizedBox(
      height: 80,
      child: ListView.builder(
        controller: _scrollCtrl,
        scrollDirection: Axis.horizontal,
        itemExtent: 54,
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

          final ink = isSelected ? ShipPalette.plateInk : ship.ink;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              widget.onDateSelected(date);
              _scrollToDate(date);
            },
            child: Container(
              margin: const EdgeInsets.fromLTRB(3, 8, 3, 10),
              decoration: isSelected ? shipKey(ship, active: true) : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][date.weekday - 1],
                      style: TextStyle(
                          color: isSelected ? ink : ship.inkSoft, fontSize: 13, height: 1.2)),
                  Text('${date.day}',
                      style: TextStyle(
                          color: ink, fontSize: 18, height: 1.2, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  _StatusDot(status: status, selected: isSelected),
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
    final ship = ShipPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HullPanel(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          ShipLed(color: muscleColor(routine.muscleGroup), size: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(routine.title,
                    style: TextStyle(color: ship.ink, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text(
                    '${_AgendaViewState._hm(routine.startTime.hour * 60 + routine.startTime.minute)} · '
                    '${_getRepeatSummary(routine.repeatDays)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ship.inkSoft, fontSize: 14)),
              ],
            ),
          ),
          IconButton(tooltip: 'Editar misión', icon: Icon(Icons.edit, color: ship.inkSoft), onPressed: onEdit),
        ],
      ),
    ));
  }
}

class _RoutineForm extends StatefulWidget {
  final RoutineModel? initialRoutine;
  final TimeOfDay? initialTime;
  final int? initialDay;
  final Future<void> Function(RoutineModel) onSave;
  final VoidCallback onDone;
  const _RoutineForm({this.initialRoutine, this.initialTime, this.initialDay, required this.onSave, required this.onDone});

  @override
  State<_RoutineForm> createState() => _RoutineFormState();
}

class _RoutineFormState extends State<_RoutineForm> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  TimeOfDay _time = TimeOfDay.now();
  int _duration = 60;
  int _rest = 0;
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
      _rest = widget.initialRoutine!.restSeconds;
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
          title: const Text('Elige un ejercicio'),
          backgroundColor: ShipPalette.of(context).hull,
        ),
        body: CatalogView(
           isSelectionMode: true,
           onSelect: (ex) {
             Navigator.pop(context);
             setState(() {
                _exercises.add(RoutineExercise(
                   id: DateTime.now().millisecondsSinceEpoch.toString(),
                   exerciseId: ex['id'].toString(),
                   name: ExerciseCatalog.titleOf(ex),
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
     final ship = ShipPalette.of(context);
     return Column(
           mainAxisSize: MainAxisSize.min,
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             TextField(controller: _titleCtrl, style: TextStyle(color: ship.ink, fontSize: 15), decoration: const InputDecoration(labelText: "Título", contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true)),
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
                          cancelText: 'Cancelar',
                          confirmText: 'Aceptar',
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
                      style: TextStyle(color: ship.ink, fontSize: 15),
                      decoration: InputDecoration(
                        labelText: "Hora de inicio", 
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), 
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _duration,
                      isExpanded: true,
                      iconSize: 20,
                      decoration: InputDecoration(
                        labelText: "Duración (min)", 
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), 
                        isDense: true,
                      ),
                      style: TextStyle(color: ship.ink, fontSize: 15),
                        onChanged: (v) => setState(() => _duration = v!),
                        items: [30, 45, 60, 90, 120, 150, 180].map((e) => DropdownMenuItem(value: e, child: Text("$e min"))).toList(),
                      ),
                    ),
                ],
              ),
             const SizedBox(height: 16),
             DropdownButtonFormField<int>(
               initialValue: _rest,
               isExpanded: true,
               iconSize: 20,
               decoration: const InputDecoration(labelText: 'Descanso entre series', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true),
               style: TextStyle(color: ship.ink, fontSize: 15),
               onChanged: (v) => setState(() => _rest = v!),
               items: [
                 for (final s in {0, 30, 60, 90, 120, 180, 240, 300, _rest}.toList()..sort())
                   DropdownMenuItem(value: s, child: Text(s == 0 ? 'El habitual' : s < 60 || s % 60 != 0 ? '$s s' : '${s ~/ 60} min')),
               ],
             ),
             const SizedBox(height: 24),
             Row(
               mainAxisAlignment: MainAxisAlignment.spaceBetween,
               children: [
                 Text("Ejercicios", style: TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                 TextButton.icon(
                   onPressed: _addExercise, 
                   icon: const Icon(Icons.add, size: 18), 
                   label: const Text("Agregar", style: TextStyle(fontSize: 14))
                 )
               ],
             ),
             if (_exercises.isEmpty)
               InsetWell(
                 child: Center(child: Text('Añade los ejercicios de esta misión.', style: TextStyle(color: ship.inkSoft, fontSize: 14))),
               )
             else
               ListView.builder(
                 shrinkWrap: true,
                 physics: const NeverScrollableScrollPhysics(),
                 itemCount: _exercises.length,
                 itemBuilder: (context, i) {
                   final ex = _exercises[i];
                   return Padding(
                     padding: const EdgeInsets.only(bottom: 12),
                     child: InsetWell(
                     padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Row(
                            children: [
                              Expanded(child: Text(ExerciseCatalog.nameFor(ex.exerciseId, ex.name), style: TextStyle(color: ship.ink, fontSize: 15, fontWeight: FontWeight.w700))),
                              IconButton(tooltip: 'Quitar', icon: Icon(Icons.close, size: 20, color: ship.inkSoft), onPressed: () => setState(() => _exercises.removeAt(i))),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: ex.type == 'time' ? 'time' : 'reps',
                                  isExpanded: true,
                                  iconSize: 16,
                                  decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                  style: TextStyle(color: ship.ink, fontSize: 15),
                                  onChanged: (v) {
                                    setState(() {
                                      _exercises[i] = _exercises[i].copyWith(type: v ?? 'reps');
                                    });
                                  },
                                  items: const [
                                    DropdownMenuItem(value: 'reps', child: Text("Series y repes")),
                                    DropdownMenuItem(value: 'time', child: Text("Por tiempo")),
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
                                    style: TextStyle(color: ship.ink, fontSize: 15),
                                    decoration: InputDecoration(labelText: "Minutos", hintText: "Ej. 15", floatingLabelBehavior: FloatingLabelBehavior.always, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                    onChanged: (v) => _exercises[i] = _exercises[i].copyWith(targetDurationSeconds: (int.tryParse(v) ?? 0) * 60),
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
                                    style: TextStyle(color: ship.ink, fontSize: 15),
                                    decoration: const InputDecoration(labelText: "Series (opcional)", floatingLabelBehavior: FloatingLabelBehavior.always, isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                    onChanged: (v) => _exercises[i] = _exercises[i].copyWith(targetSets: int.tryParse(v) ?? 0),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    key: Key('rep_${ex.id}'),
                                    initialValue: ex.repsText,
                                    style: TextStyle(color: ship.ink, fontSize: 15),
                                    decoration: const InputDecoration(labelText: "Repes (opcional)", hintText: "8-12 o al fallo", floatingLabelBehavior: FloatingLabelBehavior.always, isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                                    onChanged: (v) => _exercises[i] = _exercises[i].withReps(v),
                                  ),
                                ),
                              ],
                            )
                       ],
                     ),
                   ));
                 },
               ),
              if (_exercises.length > 1)
                CheckboxListTile(
                  title: Text("Dividir en misiones individuales", style: TextStyle(color: ship.ink, fontSize: 14)),
                  subtitle: Text("Cada ejercicio ocupa su propio bloque en la agenda", style: TextStyle(color: ship.inkSoft, fontSize: 13.5)),
                  value: _splitIndividual,
                  activeColor: AppColors.actionOrange,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (v) => setState(() => _splitIndividual = v ?? false),
                ),
             const SizedBox(height: 24),
             Text("Se repite", style: TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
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
                     width: 40,
                     height: 40,
                     decoration: shipKey(ship, active: isSelected, radius: 12),
                     child: Center(
                       child: Text(
                         ['L','M','X','J','V','S','D'][i],
                         style: TextStyle(
                           color: isSelected ? ShipPalette.plateInk : ship.ink,
                           fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                           fontSize: 15
                         ),
                       ),
                     ),
                   ),
                 );
               }),
             ),
             const SizedBox(height: 32),
             ShipButton(
                 label: 'Guardar misión',
                 icon: Icons.save,
                 onTap: () async {
                    if (_selectedDays.isEmpty) {
                      // Un aviso normal quedaría tapado por esta bandeja.
                      showDialog(
                        context: context,
                        builder: (c) => ShipDialog(
                          title: 'Falta el día',
                          message: 'Elige al menos un día de la semana para esta misión.',
                          actions: [ShipAction('Entendido', () => Navigator.pop(c))],
                        ),
                      );
                      return;
                    }
                    final mGroup = _computedMuscleGroup;
                    final finalTitle = _titleCtrl.text.isEmpty ? 'Rutina de $mGroup' : _titleCtrl.text;
                    
                    if (_splitIndividual && _exercises.length > 1) {
                       final int chunkDuration = _duration ~/ _exercises.length;
                       int currentMin = _time.hour * 60 + _time.minute;
                       
                       for (int i = 0; i < _exercises.length; i++) {
                         final chunkTitle = _titleCtrl.text.isEmpty ? _exercises[i].name : '$finalTitle - ${_exercises[i].name}';
                         final startTime = TimeOfDay(hour: currentMin ~/ 60, minute: currentMin % 60);
                         
                         await widget.onSave(RoutineModel(
                           id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
                           title: chunkTitle,
                           description: _descCtrl.text,
                           muscleGroup: _exercises[i].muscleGroup,
                           startTime: startTime,
                           durationMinutes: chunkDuration,
                           repeatDays: _selectedDays,
                           exercises: [_exercises[i]],
                           restSeconds: _rest,
                         ));
                         
                         currentMin += chunkDuration;
                       }
                    } else {
                       await widget.onSave(RoutineModel(
                         id: widget.initialRoutine?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                         title: finalTitle,
                         description: _descCtrl.text,
                         muscleGroup: mGroup,
                         startTime: _time,
                         durationMinutes: _duration,
                         repeatDays: _selectedDays,
                         exercises: _exercises,
                         restSeconds: _rest,
                       ));
                    }
                    widget.onDone();
                  },
             ),
           ],
         );
  }
}
