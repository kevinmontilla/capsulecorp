import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../widgets/exercise_card.dart';
import 'dart:async';

class CatalogView extends StatefulWidget {
  final bool isSelectionMode;
  final Function(Map<String, dynamic>)? onSelect;

  const CatalogView({super.key, this.isSelectionMode = false, this.onSelect});

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  List<dynamic> _allExercises = [];
  List<dynamic> _filteredExercises = [];
  String _searchQuery = '';
  String _selectedMuscle = 'Todos';
  bool _isLoading = true;
  StreamSubscription<String>? _syncSub;

  List<String> _favorites = [];

  final List<String> _muscleGroups = [
    'Todos', 'Favoritos', 'Pecho', 'Espalda', 'Espalda Alta', 'Espalda Baja', 'Piernas', 
    'Cuádriceps', 'Isquiotibiales', 'Glúteos', 'Pantorrillas', 
    'Hombros', 'Bíceps', 'Tríceps', 'Abdomen', 'Cardio'
  ];

  @override
  void initState() {
    super.initState();
    _loadExercises();
    _syncSub = SyncService().onSyncUpdate.listen((key) {
      if (key == 'favorite_exercises' && mounted) {
        _reloadFavorites();
      }
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  void _reloadFavorites() {
    final favStr = StorageService().getString('favorite_exercises');
    if (favStr != null) {
      setState(() {
        _favorites = List<String>.from(jsonDecode(favStr));
        if (_selectedMuscle == 'Favoritos') {
          _filter();
        }
      });
    }
  }

  Future<void> _loadExercises() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/data/exercises_es.json');
      final decoded = jsonDecode(jsonStr) as List<dynamic>;
      
      final favStr = StorageService().getString('favorite_exercises');
      if (favStr != null) {
        _favorites = List<String>.from(jsonDecode(favStr));
      }

      final Map<String, String> reverseTargetMap = {};
      final Map<String, List<String>> targetMap = {
         'Pecho': ['pectorals', 'pecho', 'pectorales'],
         'Espalda': ['espalda', 'espalda alta', 'espalda baja', 'dorsales', 'spine', 'back', 'upper back', 'lower back'],
         'Piernas': ['cuÃ¡driceps', 'cuadriceps', 'quads', 'isquiotibiales', 'hamstrings', 'glÃºteos', 'gluteos', 'glutes', 'pantorrillas', 'calves', 'aductores', 'adductors', 'piernas', 'legs'],
         'Hombros': ['hombros', 'deltoides', 'delts', 'shoulders'],
         'Brazos': ['bÃ­ceps', 'biceps', 'trÃ­ceps', 'triceps', 'brazos', 'arms', 'forearms', 'antebrazos'],
         'Abdomen': ['abdomen', 'abdominales', 'abs', 'core'],
         'Cardio': ['cardio', 'cardiovascular']
      };
      
      targetMap.forEach((key, values) {
        for (var v in values) {
          reverseTargetMap[v.toLowerCase()] = key;
        }
      });

      for (var ex in decoded) {
        final target = (ex['target'] ?? '').toString().toLowerCase();
        ex['muscleGroup'] = reverseTargetMap[target] ?? 'Mixto';
      }

      setState(() {
        _allExercises = decoded;
        _isLoading = false;
      });
      _filter();
    } catch (e) {
      print("Error loading exercises: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite(String id) async {
    final isFav = _favorites.contains(id);
    final actionText = isFav ? 'quitar de' : 'añadir a';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark 
            ? const Color(0xFF1E1E1E) 
            : Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmación'),
        content: Text('¿Seguro que deseas $actionText favoritos?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCELAR', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6D00), // AppColors.primary equivalent
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('CONFIRMAR'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      if (isFav) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
    });
    StorageService().setString('favorite_exercises', jsonEncode(_favorites));
    _filter();
  }

  void _filter() {
    List<dynamic> results = _allExercises;

    if (_selectedMuscle == 'Favoritos') {
      results = results.where((e) => _favorites.contains(e['id'].toString())).toList();
    } else if (_selectedMuscle != 'Todos') {
       // Since Bíceps/Tríceps are part of Brazos in muscleGroup but have their own filters in the UI
       if (_selectedMuscle == 'BÃ­ceps') {
         results = results.where((e) => (e['target'] ?? '').toString().toLowerCase().contains('biceps') || (e['target'] ?? '').toString().toLowerCase().contains('bÃ­ceps')).toList();
       } else if (_selectedMuscle == 'TrÃ­ceps') {
         results = results.where((e) => (e['target'] ?? '').toString().toLowerCase().contains('triceps') || (e['target'] ?? '').toString().toLowerCase().contains('trÃ­ceps')).toList();
       } else {
         results = results.where((e) {
           return e['muscleGroup'] == _selectedMuscle;
         }).toList();
       }
    }

    if (_searchQuery.isNotEmpty) {
      results = results.where((e) {
        final name = (e['name'] ?? '').toString().toLowerCase();
        return name.contains(_searchQuery);
      }).toList();
    }
    
    results.sort((a, b) {
      if (_searchQuery.isNotEmpty) {
        final aName = (a['name'] ?? '').toString().toLowerCase();
        final bName = (b['name'] ?? '').toString().toLowerCase();
        final aExact = aName == _searchQuery;
        final bExact = bName == _searchQuery;
        
        if (aExact && !bExact) return -1;
        if (!aExact && bExact) return 1;
      }

      final aFav = _favorites.contains(a['id'].toString());
      final bFav = _favorites.contains(b['id'].toString());
      if (aFav && !bFav) return -1;
      if (!aFav && bFav) return 1;
      
      final aNameStr = (a['name'] ?? '').toString().toLowerCase();
      final bNameStr = (b['name'] ?? '').toString().toLowerCase();
      return aNameStr.compareTo(bNameStr);
    });

    setState(() {
      _filteredExercises = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          const SizedBox(height: 16),
          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Buscar ejercicio...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: Icon(Icons.search, color: AppColors.primary),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.grey[200],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    ),
                    onChanged: (val) {
                      _searchQuery = val.toLowerCase();
                      _filter();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.grey[200],
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedMuscle,
                      dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      icon: const Icon(Icons.filter_list, color: AppColors.primary),
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                      items: _muscleGroups.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                      onChanged: (val) {
                        setState(() { _selectedMuscle = val!; });
                        _filter();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // List
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _filteredExercises.isEmpty
                ? const Center(child: Text("No se encontraron ejercicios."))
                : ListView.builder(
                    padding: EdgeInsets.only(left: 16, right: 16, top: 8, bottom: widget.onSelect != null ? 24 : 96),
                    itemCount: _filteredExercises.length,
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: false,
                    itemBuilder: (context, index) {
                      final ex = _filteredExercises[index];
                      final id = ex['id'].toString();
                      return ExerciseCard(
                        exerciseData: ex,
                        isFavorite: _favorites.contains(id),
                        onFavoriteToggle: () => _toggleFavorite(id),
                        onSelect: widget.onSelect != null ? () => widget.onSelect!(ex) : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
