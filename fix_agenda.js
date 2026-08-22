const fs = require('fs');
let code = fs.readFileSync('lib/presentation/screens/agenda_view.dart', 'utf8');

// 1. Fix Calendar View: Do not change viewMode, show details below.
code = code.replace(
  setState(() { _selectedDate = date; _loadDailyStatus(); _viewMode = 0; }); // Switch to list on tap,
  setState(() { _selectedDate = date; _loadDailyStatus(); });
);

// We need to add details below the calendar grid.
code = code.replace(
          Expanded(
          child: GridView.builder(,
          Expanded(
          flex: 2,
          child: GridView.builder(
);

code = code.replace(
            ),
        ),
      ],
    );
  },
            ),
        ),
        // Daily details below calendar
        Expanded(
          flex: 1,
          child: Container(
             padding: const EdgeInsets.all(16),
             decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
             child: _buildDailyRoutinesList(_todayStatus == 2),
          )
        ),
      ],
    );
  }

  Widget _buildDailyRoutinesList(bool isRestDay) {
    final weekday = _selectedDate.weekday;
    final dailyRoutines = _routines.where((r) => r.repeatDays.contains(weekday)).toList();
    dailyRoutines.sort((a, b) => (a.startTime.hour * 60 + a.startTime.minute).compareTo(b.startTime.hour * 60 + b.startTime.minute));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Opacity(
      opacity: isRestDay ? 0.5 : 1.0,
      child: dailyRoutines.isEmpty 
        ? Center(child: Text(isRestDay ? "DÍA DE DESCANSO" : "SIN MISIONES ASIGNADAS", style: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400], letterSpacing: 1.5, fontSize: 12)))
        : ListView.builder(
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
);

// We also need to extract _buildDailyRoutinesList from _buildTimelineView
code = code.replace(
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
  },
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildDailyRoutinesList(isRestDay)
          )
        ),
      ],
    );
  }
);

// 2. Timeline Strip: Infinite scrolling centered
code = code.replace(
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
          final date = dates[index];,
  class _DateSelectorStrip extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;
  const _DateSelectorStrip({required this.selectedDate, required this.onDateSelected});

  @override
  State<_DateSelectorStrip> createState() => _DateSelectorStripState();
}

class _DateSelectorStripState extends State<_DateSelectorStrip> {
  final ScrollController _scrollCtrl = ScrollController();
  final int _halfDayCount = 365; // Total 731 days

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCenter();
    });
  }

  void _scrollToCenter() {
    if (_scrollCtrl.hasClients) {
       // Each item is 58 wide (50 + 4 margin each side).
       // Scroll to the center index (_halfDayCount)
       double screenWidth = MediaQuery.of(context).size.width;
       double offset = (_halfDayCount * 58.0) - (screenWidth / 2) + 29.0;
       _scrollCtrl.jumpTo(offset);
    }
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
);

code = code.replace(
              onTap: () => onDateSelected(date),,
              onTap: () {
               widget.onDateSelected(date);
               double screenWidth = MediaQuery.of(context).size.width;
               double offset = (index * 58.0) - (screenWidth / 2) + 29.0;
               _scrollCtrl.animateTo(offset, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
            },
);

code = code.replace(
  /enabledBorder: OutlineInputBorder/g,
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), isDense: true, enabledBorder: OutlineInputBorder
);

fs.writeFileSync('lib/presentation/screens/agenda_view.dart', code);
console.log("Success");
