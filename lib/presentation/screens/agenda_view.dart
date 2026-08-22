import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/models/routine_model.dart';
import '../../core/services/storage_service.dart';
import 'package:intl/intl.dart';
import '../../models/exercise.dart';
import '../../data/repository/agenda_repository.dart';
import '../widgets/battle_report_dialog.dart';
import '../../core/services/sync_service.dart';
import 'dart:async' as dart_async;
import '../../data/repository/workout_repository.dart';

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
      _todayStatus = StorageService().getInt(key) ?? 0;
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
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.today, color: AppColors.primary), 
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

  Widget _buildTimelineView(bool isRestDay) {
    // Filter routines for Selected Date (Day of Week)
    // 1=Mon ... 7=Sun
    final weekday = _selectedDate.weekday;
    final dailyRoutines = _routines.where((r) => r.repeatDays.contains(weekday)).toList();
    
    // Sort by time
    dailyRoutines.sort((a, b) {
      final aMin = a.startTime.hour * 60 + a.startTime.minute;
      final bMin = b.startTime.hour * 60 + b.startTime.minute;
      return aMin.compareTo(bMin);
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildDailyRoutinesList(isRestDay)
          )
        ),
      ],
    );
  }

  Widget _buildDailyRoutinesList(bool isRestDay, {bool shrinkWrap = false}) {
    final weekday = _selectedDate.weekday;
    final dailyRoutines = _routines.where((r) => r.repeatDays.contains(weekday)).toList();
    
    dailyRoutines.sort((a, b) {
      final aMin = a.startTime.hour * 60 + a.startTime.minute;
      final bMin = b.startTime.hour * 60 + b.startTime.minute;
      return aMin.compareTo(bMin);
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Opacity(
      opacity: isRestDay ? 0.5 : 1.0,
      child: dailyRoutines.isEmpty 
        ? Center(child: Text(isRestDay ? "DÍA DE DESCANSO" : "SIN MISIONES ASIGNADAS", style: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400], letterSpacing: 1.5, fontSize: 12)))
        : ListView.builder(
            shrinkWrap: shrinkWrap,
            physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
            itemCount: dailyRoutines.length,
            itemBuilder: (context, index) {
              final routine = dailyRoutines[index];
              return _RoutineCard(
                routine: routine, 
                onEdit: () => _showRoutineForm(context, routine: routine),
                onDelete: () async {
                   await _repo.deleteRoutine(routine.id);
                   _loadRoutines();
                },
              );
            }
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
              final status = StorageService().getInt(statusKey) ?? 0;
              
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

  void _showRoutineForm(BuildContext context, {RoutineModel? routine}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _RoutineForm(
        initialRoutine: routine, 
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
                  Text(['L','M','M','J','V','S','D'][date.weekday-1], style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(date.day.toString(), style: TextStyle(color: isSelected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : Colors.grey[600]), fontSize: 16, fontWeight: FontWeight.bold)),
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
                    Text("${routine.startTime.hour}:${routine.startTime.minute.toString().padLeft(2,'0')}", style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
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
  final Function(RoutineModel) onSave;
  const _RoutineForm({this.initialRoutine, required this.onSave});

  @override
  State<_RoutineForm> createState() => _RoutineFormState();
}

class _RoutineFormState extends State<_RoutineForm> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _muscleCtrl = TextEditingController(); // Or dropdown
  TimeOfDay _time = const TimeOfDay(hour: 12, minute: 0);
  int _duration = 60;
  List<int> _selectedDays = [];
  List<RoutineExercise> _exercises = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialRoutine != null) {
      _titleCtrl.text = widget.initialRoutine!.title;
      _descCtrl.text = widget.initialRoutine!.description;
      _muscleCtrl.text = widget.initialRoutine!.muscleGroup;
      _time = widget.initialRoutine!.startTime;
      _duration = widget.initialRoutine!.durationMinutes;
      _selectedDays = List.from(widget.initialRoutine!.repeatDays);
      _exercises = List.from(widget.initialRoutine!.exercises ?? []);
    }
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
             TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: "Título", labelStyle: const TextStyle(color: Colors.grey), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true, enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)))),
             const SizedBox(height: 16),
             TextField(controller: _muscleCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: "Grupo Muscular / Tipo", labelStyle: const TextStyle(color: Colors.grey), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true, enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)))),
             const SizedBox(height: 16),
             Row(
               children: [
                 Expanded(
                   child: InkWell(
                     onTap: () async {
                       final t = await showTimePicker(context: context, initialTime: _time);
                       if (t != null) setState(() => _time = t);
                     },
                     child: InputDecorator(
                       decoration: InputDecoration(labelText: "Hora Inicio", labelStyle: const TextStyle(color: Colors.grey), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true, enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)))),
                       child: Text("${_time.hour}:${_time.minute.toString().padLeft(2,'0')}", style: const TextStyle(color: Colors.white)),
                     ),
                   ),
                 ),
                 const SizedBox(width: 16),
                 Expanded(
                   child: InputDecorator(
                     decoration: InputDecoration(labelText: "Duración (min)", labelStyle: const TextStyle(color: Colors.grey), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true, enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)))),
                     child: DropdownButton<int>(
                       value: _duration,
                       dropdownColor: AppColors.surfaceDark,
                       underline: Container(),
                       style: const TextStyle(color: Colors.white),
                       onChanged: (v) => setState(() => _duration = v!),
                       items: [30, 45, 60, 90, 120].map((e) => DropdownMenuItem(value: e, child: Text("$e min"))).toList(),
                     ),
                   ),
                 ),
               ],
             ),
             const SizedBox(height: 24),
             const Text("REPETIR", style: TextStyle(color: Colors.grey, fontSize: 12)),
             const SizedBox(height: 8),
             Wrap(
               spacing: 8,
               children: List.generate(7, (i) {
                 final day = i + 1;
                 final isSelected = _selectedDays.contains(day);
                 return ChoiceChip(
                   label: Text(['L','M','M','J','V','S','D'][i]),
                   selected: isSelected,
                   selectedColor: AppColors.primary,
                   backgroundColor: Colors.transparent,
                   shape: const CircleBorder(),
                   side: BorderSide(color: isSelected ? AppColors.primary : Colors.grey.withOpacity(0.5)),
                   showCheckmark: false,
                   labelStyle: TextStyle(color: isSelected ? (Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white) : Colors.grey),
                   onSelected: (v) {
                     setState(() {
                       if (v) _selectedDays.add(day); else _selectedDays.remove(day);
                     });
                   },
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
                   final finalTitle = _titleCtrl.text.isEmpty ? 'Rutina de ' + _muscleCtrl.text : _titleCtrl.text;
                   widget.onSave(RoutineModel(
                     id: widget.initialRoutine?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                     title: finalTitle,
                     description: _descCtrl.text,
                     muscleGroup: _muscleCtrl.text,
                     startTime: _time,
                     durationMinutes: _duration,
                     repeatDays: _selectedDays,
                     exercises: _exercises,
                   ));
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
