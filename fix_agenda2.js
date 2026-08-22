const fs = require('fs');
let code = fs.readFileSync('lib/presentation/screens/agenda_view.dart', 'utf8');

// 1. Add state vars
code = code.replace(
    int _todayStatus = 0; ,
    int _todayStatus = 0; \n  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);\n  final GlobalKey _detailsKey = GlobalKey();\n  final ScrollController _calendarScrollCtrl = ScrollController();
);

// 2. Add Today Button
code = code.replace(
                  Text("AGENDA", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Theme.of(context).textTheme.bodyLarge?.color, letterSpacing: 1.5)),,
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
                      }
                    ),
                  ]
                ),
);

// 3. Fix _buildDailyRoutinesList signature
code = code.replace(
    Widget _buildDailyRoutinesList(bool isRestDay) {,
    Widget _buildDailyRoutinesList(bool isRestDay, {bool shrinkWrap = false}) {
);
code = code.replace(
          : ListView.builder(
            itemCount: dailyRoutines.length,,
          : ListView.builder(
            shrinkWrap: shrinkWrap,
            physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
            itemCount: dailyRoutines.length,
);

// 4. Fix _buildCalendarView
const oldCalendarView =   Widget _buildCalendarView() {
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
          flex: 2,
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
            itemCount: daysInMonth + (firstWeekday - 1),
            itemBuilder: (context, index) {
              if (index < firstWeekday - 1) return const SizedBox();
              
              final dayNum = index - (firstWeekday - 1) + 1;
              final date = DateTime(_selectedDate.year, _selectedDate.month, dayNum);
              
              // Get status for this day
              final statusKey = 'day_status_\';
              final status = StorageService().getInt(statusKey) ?? 0;
              
              return GestureDetector(
                onTap: () {
                   setState(() { _selectedDate = date; _loadDailyStatus(); }); // DO NOT switch to list on tap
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
        ),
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
  };

const newCalendarView =   Widget _buildCalendarView() {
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
              
              final statusKey = 'day_status_\';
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
  };
code = code.replace(oldCalendarView, newCalendarView);

// 5. Update _DateSelectorStripState
code = code.replace(
    void _scrollToCenter({bool animate = true}) {
    if (_scrollCtrl.hasClients) {
       double screenWidth = MediaQuery.of(context).size.width;
       double offset = (_halfDayCount * 58.0) - (screenWidth / 2) + 29.0;
       if (animate) {
         _scrollCtrl.animateTo(offset, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
       } else {
         _scrollCtrl.jumpTo(offset);
       }
    }
  },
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
);

fs.writeFileSync('lib/presentation/screens/agenda_view.dart', code);
console.log("Success");
