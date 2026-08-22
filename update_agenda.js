const fs = require('fs');
let code = fs.readFileSync('lib/presentation/screens/agenda_view.dart', 'utf8');

// 1. Add imports
code = code.replace(
  import 'package:intl/intl.dart';,
  import 'package:intl/intl.dart';\nimport '../../models/exercise.dart';\nimport '../../data/repository/agenda_repository.dart';\nimport '../widgets/battle_report_dialog.dart';\nimport '../../core/services/sync_service.dart';\nimport 'dart:async' as dart_async;\nimport '../../data/repository/workout_repository.dart';
);

// 2. Add _syncSub and initState/dispose
code = code.replace(
  int _todayStatus = 0;,
  int _todayStatus = 0;\n  dart_async.StreamSubscription<String>? _syncSub;
);

code = code.replace(
    void initState() {\n    super.initState();\n    _loadRoutines();\n    _loadDailyStatus();\n  },
    void initState() {\n    super.initState();\n    _loadRoutines();\n    _loadDailyStatus();\n    _syncSub = SyncService().onSyncUpdate.listen((key) {\n      if (key == 'routines_v1' || key == StorageService.sessionKey || key.startsWith('day_status_')) {\n        _loadRoutines();\n        _loadDailyStatus();\n      }\n    });\n  }\n\n  @override\n  void dispose() {\n    _syncSub?.cancel();\n    super.dispose();\n  }
);

// 3. FAB padding
code = code.replace(
  loatingActionButton: _viewMode == 0 && !isRestDay ? FloatingActionButton(\n        onPressed: () => _showRoutineForm(context),\n        backgroundColor: AppColors.primary,\n        child: const Icon(Icons.add, color: Colors.white),\n      ) : null,,
  loatingActionButton: _viewMode == 0 && !isRestDay ? Padding(\n        padding: const EdgeInsets.only(bottom: 70.0),\n        child: FloatingActionButton(\n          onPressed: () => _showRoutineForm(context),\n          backgroundColor: AppColors.primary,\n          child: const Icon(Icons.add, color: Colors.white),\n        ),\n      ) : null,
);

// 4. Timeline View letters and green dots
code = code.replace(
  Text(dayNum.toString(), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: date.day == now.day ? FontWeight.bold : FontWeight.normal)),\n                      const SizedBox(height: 4),\n                      if (status > 0)\n                        Container(\n                          width: 8, height: 8, \n                          decoration: BoxDecoration(\n                            color: status == 1 ? AppColors.capsuleGreen : Colors.orange[900], \n                            shape: BoxShape.circle\n                          )\n                        ),
  Text(['L','M','M','J','V','S','D'][date.weekday-1], style: TextStyle(color: date.day == now.day ? AppColors.primary : Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),\n                      if (status == 1)\n                         Container(margin: const EdgeInsets.only(top:2), width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.capsuleGreen, shape: BoxShape.circle))\n                      else if (status == 2)\n                         Container(margin: const EdgeInsets.only(top:2), width: 4, height: 4, decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle))\n                      else\n                         const SizedBox(height: 6),\n                      Text(dayNum.toString(), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: date.day == now.day ? FontWeight.bold : FontWeight.normal)),
);

// 5. _RoutineForm exercises, styling, modal background
code = code.replace(
  ackgroundColor: Colors.black.withOpacity(0.9),,
  ackgroundColor: Theme.of(context).cardColor,\n      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
);

code = code.replace(
  List<int> _selectedDays = [];,
  List<int> _selectedDays = [];\n  List<RoutineExercise> _exercises = [];
);

code = code.replace(
  _selectedDays = List.from(widget.initialRoutine!.repeatDays);\n    },
  _selectedDays = List.from(widget.initialRoutine!.repeatDays);\n      _exercises = List.from(widget.initialRoutine!.exercises ?? []);\n    }
);

// Remove _getDaysSummary
code = code.replace(
    String _getDaysSummary() {\n    if (_selectedDays.isEmpty) return "Seleccionar días";\n    if (_selectedDays.length == 7) return "Todos los días";\n    _selectedDays.sort();\n    final days = _selectedDays.map((d) => ['L','M','X','J','V','S','D'][d-1]).join(", ");\n    return days;\n  }\n\n,
  `
);

code = code.replace(
  child: Column(\n         mainAxisSize: MainAxisSize.min,\n         crossAxisAlignment: CrossAxisAlignment.start,\n         children: [,
  child: SingleChildScrollView(\n         child: Column(\n           mainAxisSize: MainAxisSize.min,\n           crossAxisAlignment: CrossAxisAlignment.start,\n           children: [
);

// Replace TextFields with Outlined ones
code = code.replace(
  TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Título", labelStyle: TextStyle(color: Colors.grey))),,
  TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: "Título", labelStyle: const TextStyle(color: Colors.grey), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary))))
);

code = code.replace(
  TextField(controller: _muscleCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Grupo Muscular / Tipo", labelStyle: TextStyle(color: Colors.grey))),,
  TextField(controller: _muscleCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: "Grupo Muscular / Tipo", labelStyle: const TextStyle(color: Colors.grey), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary))))
);

code = code.replace(
  decoration: const InputDecoration(labelText: "Hora Inicio", labelStyle: TextStyle(color: Colors.grey)),,
  decoration: InputDecoration(labelText: "Hora Inicio", labelStyle: const TextStyle(color: Colors.grey), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)))),
);

code = code.replace(
  decoration: const InputDecoration(labelText: "Duración (min)", labelStyle: TextStyle(color: Colors.grey)),,
  decoration: InputDecoration(labelText: "Duración (min)", labelStyle: const TextStyle(color: Colors.grey), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)))),
);

// ChoiceChip formatting
code = code.replace(
  selectedColor: AppColors.primary,\n                 backgroundColor: Colors.black,\n                 labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey),,
  selectedColor: AppColors.primary,\n                 backgroundColor: Colors.transparent,\n                 shape: const CircleBorder(),\n                 side: BorderSide(color: isSelected ? AppColors.primary : Colors.grey.withOpacity(0.5)),\n                 showCheckmark: false,\n                 labelStyle: TextStyle(color: isSelected ? (Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white) : Colors.grey),
);

// Save Button
code = code.replace(
  width: double.infinity,\n             child: ElevatedButton(\n               style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),\n               onPressed: () {\n                 if (_titleCtrl.text.isEmpty || _selectedDays.isEmpty) return;\n                 widget.onSave(RoutineModel(\n                   id: widget.initialRoutine?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),\n                   title: _titleCtrl.text,\n                   description: _descCtrl.text,\n                   muscleGroup: _muscleCtrl.text,\n                   startTime: _time,\n                   durationMinutes: _duration,\n                   repeatDays: _selectedDays,\n                 ));\n               },\n               child: const Text("GUARDAR MISIÓN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),\n             ),\n           ),\n           const SizedBox(height: 32),\n         ],\n       ),\n     );\n  },
  width: double.infinity,\n             height: 56,\n             child: ElevatedButton(\n               style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),\n               onPressed: () {\n                 if (_selectedDays.isEmpty) return;\n                 final finalTitle = _titleCtrl.text.isEmpty ? 'Rutina de ' + _muscleCtrl.text : _titleCtrl.text;\n                 widget.onSave(RoutineModel(\n                   id: widget.initialRoutine?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),\n                   title: finalTitle,\n                   description: _descCtrl.text,\n                   muscleGroup: _muscleCtrl.text,\n                   startTime: _time,\n                   durationMinutes: _duration,\n                   repeatDays: _selectedDays,\n                   exercises: _exercises,\n                 ));\n               },\n               child: Text("GUARDAR MISIÓN", style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),\n             ),\n           ),\n           const SizedBox(height: 32),\n         ],\n       ),\n       ),\n     );\n  }
);

fs.writeFileSync('lib/presentation/screens/agenda_view.dart', code);
console.log('File updated successfully!');
