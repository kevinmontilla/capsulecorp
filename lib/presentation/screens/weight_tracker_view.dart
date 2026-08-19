import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';

// --- Model ---
class WeightEntry {
  final String id;
  final DateTime date;
  final double weight;

  WeightEntry({required this.id, required this.date, required this.weight});

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'weight': weight,
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
    id: json['id'],
    date: DateTime.parse(json['date']),
    weight: json['weight'].toDouble(),
  );
}

class WeightTrackerView extends StatefulWidget {
  const WeightTrackerView({super.key});

  @override
  State<WeightTrackerView> createState() => _WeightTrackerViewState();
}

class _WeightTrackerViewState extends State<WeightTrackerView> {
  List<WeightEntry> _entries = [];
  bool _isCollapsed = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final jsonStr = StorageService().getString('weight_log_v1');
    if (jsonStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        setState(() {
          _entries = decoded.map((e) => WeightEntry.fromJson(e)).toList();
          // Sort by date ascending
          _entries.sort((a, b) => a.date.compareTo(b.date));
        });
      } catch (e) {
        _seedData();
      }
    } else {
      _seedData();
    }
  }

  void _seedData() {
    setState(() {
      _entries = [];
    });
  }

  void _saveData() {
    final jsonStr = jsonEncode(_entries.map((e) => e.toJson()).toList());
    StorageService().setString('weight_log_v1', jsonStr);
  }

  void _addEntry(double weight) {
    setState(() {
      _entries.add(WeightEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: DateTime.now(),
        weight: weight,
      ));
      _entries.sort((a, b) => a.date.compareTo(b.date));
    });
    _saveData();
  }

  void _editEntry(WeightEntry entry, double newWeight) {
    setState(() {
      final index = _entries.indexWhere((e) => e.id == entry.id);
      if (index != -1) {
        _entries[index] = WeightEntry(id: entry.id, date: entry.date, weight: newWeight);
      }
    });
    _saveData();
  }

  void _deleteEntry(String id) {
    setState(() {
        _entries.removeWhere((e) => e.id == id);
    });
    _saveData();
  }

  void _showEditWeightDialog(WeightEntry entry) {
    final controller = TextEditingController(text: entry.weight.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('EDITAR PESO', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            hintText: '00.0', 
            hintStyle: TextStyle(color: Colors.grey),
            suffixText: 'kg',
            suffixStyle: TextStyle(color: AppColors.primary)
          ),
        ),
        actions: [
          TextButton(onPressed: () {
             _deleteEntry(entry.id);
             Navigator.pop(context);
          }, child: const Text('ELIMINAR', style: TextStyle(color: Colors.red))),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.grey))),
          TextButton(onPressed: () {
            final val = double.tryParse(controller.text);
            if (val != null) {
              _editEntry(entry, val);
              Navigator.pop(context);
            }
          }, child: const Text('ACTUALIZAR', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  void _showAddWeightDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('REGISTRAR PESO', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            hintText: '00.0', 
            hintStyle: TextStyle(color: Colors.grey),
            suffixText: 'kg',
            suffixStyle: TextStyle(color: AppColors.primary)
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.grey))),
          TextButton(onPressed: () {
            final val = double.tryParse(controller.text);
            if (val != null) {
              _addEntry(val);
              Navigator.pop(context);
            }
          }, child: const Text('GUARDAR', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timelineMaxHeight = MediaQuery.of(context).size.height * 0.65;

    return SingleChildScrollView(
      child: Column(
        children: [
          // Header Controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
            child: _TimelineControls(
              isCollapsed: _isCollapsed,
              onCollapse: () => setState(() => _isCollapsed = true),
              onExpand: () => setState(() => _isCollapsed = false),
            ),
          ),

          SizedBox(
            height: timelineMaxHeight,
             // Center the internal scrollable area so edges allow global scrolling
            child: Center(
              child: SizedBox(
                width: 260, // Restricted width for the active timeline "touch zone"
                child: _WeightTimelineItems(
                  entries: _entries,
                  isCollapsed: _isCollapsed,
                  onAddTap: _showAddWeightDialog,
                  onEdit: _showEditWeightDialog,
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          _WeightLogChart(entries: _entries),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _TimelineControls extends StatelessWidget {
  final bool isCollapsed;
  final VoidCallback onCollapse;
  final VoidCallback onExpand;

  const _TimelineControls({required this.isCollapsed, required this.onCollapse, required this.onExpand});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (isCollapsed)
          IconButton(
            onPressed: onExpand, 
            icon: const Icon(Icons.undo, color: AppColors.primary),
            tooltip: "Show All History",
          )
        else
          const SizedBox(width: 48), // Spacer
          
        const Text("LÍNEA DE TIEMPO", style: TextStyle(color: Colors.grey, letterSpacing: 2, fontSize: 10, fontWeight: FontWeight.bold)),

        if (!isCollapsed)
           IconButton(
            onPressed: onCollapse,
            icon: const Icon(Icons.keyboard_arrow_up, color: AppColors.primary),
            tooltip: "Collapse View",
          )
        else
           const SizedBox(width: 48),
      ],
    );
  }
}

class _WeightTimelineItems extends StatefulWidget {
  final List<WeightEntry> entries;
  final bool isCollapsed;
  final VoidCallback onAddTap;
  final Function(WeightEntry) onEdit;

  const _WeightTimelineItems({
    required this.entries, 
    required this.isCollapsed, 
    required this.onAddTap,
    required this.onEdit,
  });

  @override
  State<_WeightTimelineItems> createState() => _WeightTimelineItemsState();
}

class _WeightTimelineItemsState extends State<_WeightTimelineItems> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }
  
  @override
  void didUpdateWidget(covariant _WeightTimelineItems oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entries.length > oldWidget.entries.length) {
       WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent, 
              duration: const Duration(milliseconds: 300), 
              curve: Curves.easeOut
            );
          }
       });
    }
  }

  @override
  Widget build(BuildContext context) {
    // EMPTY STATE: Show Initial Circle Placeholder that adds the first weight
    if (widget.entries.isEmpty) {
        return Center(
             child: GestureDetector(
               onTap: widget.onAddTap,
               child: const _InitialWeightEmptyNode(),
             )
        );
    }

    List<Widget> items = [];

    if (widget.isCollapsed && widget.entries.length >= 2) {
      // COLLAPSED VIEW
      final first = widget.entries.first;
      final last = widget.entries.last;
      
      items.add(_TimelineNode(
        isFirst: true,
        child: _WeightEntryCard(
           entry: first, 
           isFirst: true, 
           onLongPress: () => widget.onEdit(first)
        ),
      ));

      final diff = last.weight - first.weight;
      items.add(_TimelineNode(
        child: _DifferencePill(diff: diff, isTotal: true),
      ));

      items.add(_TimelineNode(
        showLineAfter: true,
        child: _WeightEntryCard(
           entry: last, 
           isLatest: true, 
           onLongPress: () => widget.onEdit(last)
        ),
      ));

    } else {
      // EXPANDED VIEW
      for (int i = 0; i < widget.entries.length; i++) {
        final entry = widget.entries[i];
        final isFirst = i == 0;
        
        items.add(_TimelineNode(
          isFirst: isFirst,
          child: _WeightEntryCard(
            entry: entry, 
            isFirst: isFirst, 
            isLatest: i == widget.entries.length - 1,
            onLongPress: () => widget.onEdit(entry),
          ),
        ));

        if (i < widget.entries.length - 1) {
          final next = widget.entries[i+1];
          final diff = next.weight - entry.weight;
          items.add(_TimelineNode(
             child: _DifferencePill(diff: diff),
          ));
        }
      }
    }

    // Add Button
    items.add(_TimelineNode(
      isLast: true,
      child: _AddWeightButton(onTap: widget.onAddTap),
    ));
    items.add(const SizedBox(height: 16));
    items.add(const _StatusText());
    
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 20),
        clipBehavior: Clip.hardEdge,
        children: items,
      ),
    );
  }
}

// --- Components ---

class _WeightEntryCard extends StatelessWidget {
  final WeightEntry entry;
  final bool isFirst;
  final bool isLatest;
  final VoidCallback? onLongPress;

  const _WeightEntryCard({
    required this.entry, 
    this.isFirst = false, 
    this.isLatest = false,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (isFirst) {
      content = _InitialWeightCircle(weight: entry.weight, date: entry.date);
    } else if (isLatest) {
      content = _CurrentWeightCircle(weight: entry.weight, date: entry.date);
    } else {
      content = Column(
        children: [
          Text('${entry.date.day} ${['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'][entry.date.month - 1]} ${entry.date.year}', style: TextStyle(color: Colors.grey[600], fontSize: 10)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
            ),
            child: Column(
              children: [
                Text(entry.weight.toStringAsFixed(1), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 24, fontWeight: FontWeight.bold)),
                const Text('kg', style: TextStyle(color: Colors.grey, fontSize: 10)),
              ],
            ),
          ),
        ],
      );
    }
    
    return GestureDetector(
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque, // Ensure clicks are caught
      child: content,
    );
  }
}

class _DifferencePill extends StatelessWidget {
  final double diff;
  final bool isTotal;
  const _DifferencePill({required this.diff, this.isTotal = false});

  @override
  Widget build(BuildContext context) {
    final displayColor = diff >= 0 ? AppColors.capsuleGreen : Colors.redAccent;
    final icon = diff >= 0 ? Icons.arrow_upward : Icons.arrow_downward;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: displayColor.withOpacity(0.5)),
        boxShadow: [BoxShadow(color: displayColor.withOpacity(0.2), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: displayColor, size: 12),
              const SizedBox(width: 4),
              Text(diff.abs().toStringAsFixed(1), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold, fontSize: isTotal ? 16 : 12)),
              const SizedBox(width: 2),
              Text('kg', style: TextStyle(color: displayColor, fontSize: 10)),
            ],
          ),
          if (isTotal)
             Text('DELTA TOTAL', style: TextStyle(fontSize: 8, color: displayColor, letterSpacing: 1)),
        ],
      )
    );
  }
}

class _InitialWeightEmptyNode extends StatelessWidget {
  const _InitialWeightEmptyNode();
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
         const Text('INICIAR REGISTRO', style: TextStyle(color: AppColors.primary, fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
         const SizedBox(height: 16),
         Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor, 
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 2, style: BorderStyle.none),
          ),
          child: CustomPaint(
            painter: _DashedCirclePainter(color: Theme.of(context).dividerColor),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add, color: AppColors.primary, size: 32),
                  const SizedBox(height: 4),
                  const Text('PESO INICIAL', style: TextStyle(color: Colors.grey, fontSize: 8, letterSpacing: 1)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InitialWeightCircle extends StatelessWidget {
  final double weight;
  final DateTime date;
  const _InitialWeightCircle({required this.weight, required this.date});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('${date.day} ${['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'][date.month - 1]} ${date.year}', style: TextStyle(color: Colors.grey[600], fontSize: 10)),
        const SizedBox(height: 4),
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor, 
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).dividerColor, width: 2, style: BorderStyle.none),
          ),
          child: CustomPaint(
            painter: _DashedCirclePainter(color: Theme.of(context).dividerColor),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('INICIAL', style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(weight.toStringAsFixed(1), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 24, fontWeight: FontWeight.bold)),
                  const Text('kg', style: TextStyle(color: Colors.grey, fontSize: 10)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CurrentWeightCircle extends StatelessWidget {
    final double weight;
  final DateTime date;
  const _CurrentWeightCircle({required this.weight, required this.date});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('${date.day} ${['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'][date.month - 1]} ${date.year}', style: TextStyle(color: Colors.grey[600], fontSize: 10)),
        const SizedBox(height: 4),
        Container(
          width: 130, height: 130,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            shape: BoxShape.circle,
            boxShadow: [
               BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 30),
            ]
          ),
          child: Stack(
            children: [
               Positioned.fill(
                 child: Container(
                   decoration: BoxDecoration(
                     shape: BoxShape.circle,
                     border: Border.all(color: AppColors.primary, width: 3),
                   ),
                 ),
               ),
               Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('ACTUAL', style: TextStyle(color: AppColors.primary, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(weight.toStringAsFixed(1), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 36, fontWeight: FontWeight.bold)),
                    Text('kg', style: TextStyle(color: AppColors.primary.withOpacity(0.8), fontSize: 12)),
                  ],
                ),
               ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineNode extends StatelessWidget {
  final Widget child;
  final bool isFirst;
  final bool isLast;
  final bool showLineAfter;

  const _TimelineNode({
    required this.child,
    this.isFirst = false,
    this.isLast = false,
    this.showLineAfter = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Line Logic
        Positioned(
          top: 0, bottom: 0, left: 0, right: 0,
          child: Center(
            child: Container(
              width: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                     if (isFirst) Colors.transparent else AppColors.primary.withOpacity(0.5),
                     AppColors.primary,
                     if (isLast) Colors.transparent else AppColors.primary,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
        ),

        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _AddWeightButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _AddWeightButton({this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor, 
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 10)]
        ),
        child: const Icon(Icons.add, color: AppColors.primary),
      ),
    );
  }
}

class _StatusText extends StatelessWidget {
  const _StatusText();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: const TextStyle(fontSize: 10, letterSpacing: 2.0, fontFamily: 'Roboto'),
          children: [
             TextSpan(text: 'ESTADO DE MASA: ', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
            const TextSpan(text: 'OPTIMIZADO', style: TextStyle(color: AppColors.capsuleGreen, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  _DashedCirclePainter({this.color = Colors.white24});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
      
    var path = Path()
      ..addOval(Rect.fromLTWH(0, 0, size.width, size.height));

    final dashPath = Path();
    final dashWidth = 5.0;
    final dashSpace = 5.0;
    double distance = 0.0;
    for (final pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }
    canvas.drawPath(dashPath, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WeightLogChart extends StatefulWidget {
  final List<WeightEntry> entries;
  const _WeightLogChart({required this.entries});

  @override
  State<_WeightLogChart> createState() => _WeightLogChartState();
}


class _WeightLogChartState extends State<_WeightLogChart> {
  // 0 = Weekly, 1 = Last 30 Days, 2 = Annual
  int _viewMode = 0;

  @override
  Widget build(BuildContext context) {
    // PREPARE DATA
    List<FlSpot> spots = [];
    Map<int, String> xLabels = {};
    int todayIndex = -1; // Only for weekly
    
    // For % calculation
    double startVal = 0;
    double endVal = 0;
    bool hasData = false;

    if (_viewMode == 0) {
      // --- WEEKLY LOGIC (Mon-Sun) ---
      final now = DateTime.now();
      final currentMonday = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeek = DateTime(currentMonday.year, currentMonday.month, currentMonday.day);
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      
      todayIndex = now.weekday - 1; // 0=Mon, 6=Sun

      Map<int, double> weeklyData = {};
      for (var entry in widget.entries) {
        if (entry.date.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) && 
            entry.date.isBefore(endOfWeek)) {
          int index = entry.date.weekday - 1;
          weeklyData[index] = entry.weight;
        }
      }

      weeklyData.forEach((index, weight) {
        spots.add(FlSpot(index.toDouble(), weight));
      });
      spots.sort((a, b) => a.x.compareTo(b.x));
      
      // X Labels are fixed Mon..Sun
      xLabels = {
        0: 'LUN', 1: 'MAR', 2: 'MIÉ', 3: 'JUE', 4: 'VIE', 5: 'SÁB', 6: 'DOM'
      };

    } else if (_viewMode == 1) {
       // --- LAST 30 RECORDED DAYS LOGIC ---
       // User requirement: "Show the last 30 days IN WHICH records exist".
       // If fewer than 30, show what is available.
       
       // 1. Group by Day (yyyy-MM-dd) to avoid duplicates and get daily latest
       Map<String, WeightEntry> dailyEntries = {};
       
       for (var entry in widget.entries) {
          final key = DateFormat('yyyy-MM-dd').format(entry.date);
          // Keep latest per day
          if (!dailyEntries.containsKey(key) || entry.date.isAfter(dailyEntries[key]!.date)) {
            dailyEntries[key] = entry;
          }
       }
       
       // 2. Sort keys chronologically
       final sortedKeys = dailyEntries.keys.toList()..sort();
       
       // 3. Take last 30
       final startIdx = sortedKeys.length > 30 ? sortedKeys.length - 30 : 0;
       final last30Keys = sortedKeys.sublist(startIdx);
       
       // 4. Create Spots
       for (int i = 0; i < last30Keys.length; i++) {
         final key = last30Keys[i];
         final entry = dailyEntries[key]!;
         spots.add(FlSpot(i.toDouble(), entry.weight));
         
         // Labels: Show maybe 4-5 labels sparsely?
         if (i == 0 || i == last30Keys.length - 1 || i == (last30Keys.length / 2).round()) {
           xLabels[i] = DateFormat('d MMM').format(entry.date).toUpperCase();
         }
       }
    }

    if (spots.isNotEmpty) {
      hasData = true;
      startVal = spots.first.y;
      endVal = spots.last.y;
    }

    double delta = endVal - startVal;
    // ... rest of chart build
    // I need to provide the REST of the build method which was truncated.
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                 const Text("ESTADÍSTICAS", style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                 const SizedBox(height: 4),
                 if (hasData)
                   Row(children: [
                     Icon(delta >= 0 ? Icons.arrow_upward : Icons.arrow_downward, color: delta >=0 ? AppColors.capsuleGreen : Colors.red, size: 16),
                     const SizedBox(width: 4),
                     Text("${delta.abs().toStringAsFixed(1)} kg", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                   ])
                 else
                   const Text("--", style: TextStyle(color: Colors.white)),
               ]),
               
               // View Toggle
               DropdownButton<int>(
                 value: _viewMode,
                 dropdownColor: AppColors.surfaceDark,
                 underline: const SizedBox(),
                 icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                 style: const TextStyle(fontSize: 12, color: Colors.white),
                 onChanged: (v) {
                   if (v != null) setState(() => _viewMode = v);
                 },
                 items: const [
                   DropdownMenuItem(value: 0, child: Text("ESTA SEMANA")),
                   DropdownMenuItem(value: 1, child: Text("HISTORIAL 30D")),
                 ],
               )
             ]
           ),
           const SizedBox(height: 24),
           
           Container(
             height: 200,
             margin: const EdgeInsets.only(right: 16),
             child: hasData 
             ? LineChart(
                 LineChartData(
                   gridData: FlGridData(
                     show: true, 
                     drawVerticalLine: false, 
                     getDrawingHorizontalLine: (v) => FlLine(color: Colors.white.withOpacity(0.05), strokeWidth: 1),
                   ),
                   titlesData: FlTitlesData(
                     leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                     rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30, getTitlesWidget: _rightTitles)),
                     topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                     bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, m) => _bottomTitles(v, m, xLabels))),
                   ),
                   borderData: FlBorderData(show: false),
                   lineBarsData: [
                     LineChartBarData(
                       spots: spots,
                       isCurved: true,
                       color: AppColors.primary,
                       barWidth: 3,
                       isStrokeCapRound: true,
                       dotData: FlDotData(show: true, getDotPainter: (spot, percent, barData, index) {
                         return FlDotCirclePainter(radius: 4, color: AppColors.primary, strokeWidth: 2, strokeColor: Colors.white);
                       }),
                       belowBarData: BarAreaData(show: true, color: AppColors.primary.withOpacity(0.1)),
                     ),
                   ],
                 ),
               )
             : const Center(child: Text("Sin datos suficientes", style: TextStyle(color: Colors.grey))),
           ),
        ],
      ),
    );
  }

  Widget _rightTitles(double value, TitleMeta meta) {
    return Text(value.toInt().toString(), style: TextStyle(color: Colors.grey[600], fontSize: 10));
  }

  Widget _bottomTitles(double value, TitleMeta meta, Map<int, String> labels) {
    if (labels.containsKey(value.toInt())) {
      return Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Text(labels[value.toInt()]!, style: TextStyle(color: Colors.grey[600], fontSize: 10, fontWeight: FontWeight.bold)),
      );
    }
    return const SizedBox();
  }
}
