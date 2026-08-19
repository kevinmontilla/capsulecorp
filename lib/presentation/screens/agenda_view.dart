import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../data/models/routine_model.dart';
import '../../core/services/storage_service.dart';
import 'package:intl/intl.dart'; 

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

  @override
  void initState() {
    super.initState();
    _loadRoutines();
    _loadDailyStatus();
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
      floatingActionButton: _viewMode == 0 && !isRestDay ? FloatingActionButton(
        onPressed: () => _showRoutineForm(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ) : null,
      body: Column(
        children: [
          // Header / Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("AGENDA", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Theme.of(context).textTheme.bodyLarge?.color, letterSpacing: 1.5)),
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
          selectedDate: _selectedDate, 
          onDateSelected: (d) {
             setState(() { 
               _selectedDate = d; 
               _loadDailyStatus();
             });
          }
        ),
        
        Expanded(
          child: Opacity(
            opacity: isRestDay ? 0.5 : 1.0,
            child: dailyRoutines.isEmpty 
              ? Center(child: Text(isRestDay ? "DÍA DE DESCANSO" : "SIN MISIONES ASIGNADAS", style: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400], letterSpacing: 1.5, fontSize: 12)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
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
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarView() {
    // Simple Monthly Grid
    final now = DateTime.now();
    // For now, show current month or selected date's month
    final monthStart = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final daysInMonth = DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day;
    final firstWeekday = monthStart.weekday; // 1=Mon

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(DateFormat('MMMM yyyy').format(_selectedDate).toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2)),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
            itemCount: daysInMonth + (firstWeekday - 1),
            itemBuilder: (context, index) {
              if (index < firstWeekday - 1) return const SizedBox();
              
              final dayNum = index - (firstWeekday - 1) + 1;
              final date = DateTime(_selectedDate.year, _selectedDate.month, dayNum);
              
              // Get status for this day
              final statusKey = 'day_status_${DateFormat('yyyy-MM-dd').format(date)}';
              final status = StorageService().getInt(statusKey) ?? 0;
              
              return GestureDetector(
                onTap: () {
                   setState(() { _selectedDate = date; _loadDailyStatus(); _viewMode = 0; }); // Switch to list on tap
                },
                onLongPress: () => _showStatusDialog(date),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: date.day == now.day && date.month == now.month ? AppColors.primary.withOpacity(0.2) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: date.day == now.day && date.month == now.month ? Border.all(color: AppColors.primary) : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(dayNum.toString(), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: date.day == now.day ? FontWeight.bold : FontWeight.normal)),
                      const SizedBox(height: 4),
                      if (status > 0)
                        Container(
                          width: 8, height: 8, 
                          decoration: BoxDecoration(
                            color: status == 1 ? AppColors.capsuleGreen : Colors.orange[900], 
                            shape: BoxShape.circle
                          )
                        )
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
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
      backgroundColor: Colors.black.withOpacity(0.9),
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

class _DateSelectorStrip extends StatelessWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;
  const _DateSelectorStrip({required this.selectedDate, required this.onDateSelected});

  @override
  Widget build(BuildContext context) {
    // Show +/- 3 days
    final dates = List.generate(7, (i) => selectedDate.subtract(const Duration(days: 3)).add(Duration(days: i)));
    
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = date.day == selectedDate.day && date.month == selectedDate.month;
          return GestureDetector(
            onTap: () => onDateSelected(date),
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
    }
  }

  String _getDaysSummary() {
    if (_selectedDays.isEmpty) return "Seleccionar días";
    if (_selectedDays.length == 7) return "Todos los días";
    _selectedDays.sort();
    final days = _selectedDays.map((d) => ['L','M','X','J','V','S','D'][d-1]).join(", ");
    return days;
  }

  @override
  Widget build(BuildContext context) {
     return Padding(
       padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
       child: Column(
         mainAxisSize: MainAxisSize.min,
         crossAxisAlignment: CrossAxisAlignment.start,
         children: [
           const Text("PROGRAMAR MISIÓN", style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
           const SizedBox(height: 24),
           TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Título", labelStyle: TextStyle(color: Colors.grey))),
           const SizedBox(height: 16),
           TextField(controller: _muscleCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Grupo Muscular / Tipo", labelStyle: TextStyle(color: Colors.grey))),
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
                     decoration: const InputDecoration(labelText: "Hora Inicio", labelStyle: TextStyle(color: Colors.grey)),
                     child: Text("${_time.hour}:${_time.minute.toString().padLeft(2,'0')}", style: const TextStyle(color: Colors.white)),
                   ),
                 ),
               ),
               const SizedBox(width: 16),
               Expanded(
                 child: InputDecorator(
                   decoration: const InputDecoration(labelText: "Duración (min)", labelStyle: TextStyle(color: Colors.grey)),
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
                 backgroundColor: Colors.black,
                 labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey),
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
             child: ElevatedButton(
               style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
               onPressed: () {
                 if (_titleCtrl.text.isEmpty || _selectedDays.isEmpty) return;
                 widget.onSave(RoutineModel(
                   id: widget.initialRoutine?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                   title: _titleCtrl.text,
                   description: _descCtrl.text,
                   muscleGroup: _muscleCtrl.text,
                   startTime: _time,
                   durationMinutes: _duration,
                   repeatDays: _selectedDays,
                 ));
               },
               child: const Text("GUARDAR MISIÓN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
             ),
           ),
           const SizedBox(height: 32),
         ],
       ),
     );
  }
}
