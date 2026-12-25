import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:async';
import '../../core/config/theme/app_colors.dart';
import '../../core/config/theme/ship_palette.dart';
import '../../core/services/exercise_catalog.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../../data/repository/workout_repository.dart';
import '../widgets/briefcase_lid.dart';
import '../widgets/hoi_poi_capsule_card.dart';
import '../widgets/ship_kit.dart';

/// Maletín de cápsulas Hoi-Poi: el catálogo de ejercicios.
class CatalogView extends StatefulWidget {
  final bool isSelectionMode;
  final Function(Map<String, dynamic>)? onSelect;

  const CatalogView({super.key, this.isSelectionMode = false, this.onSelect});

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  final Set<String> _taken = {};

  // Como en un chat: los GIF se mueven solo con la lista quieta.
  final ValueNotifier<bool> _still = ValueNotifier(false);
  Timer? _stillTimer;

  void _wakeGifs() {
    _stillTimer?.cancel();
    _stillTimer = Timer(const Duration(milliseconds: 350), () => _still.value = true);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollEndNotification) {
      _wakeGifs();
    } else if (n is ScrollStartNotification || n is ScrollUpdateNotification) {
      _stillTimer?.cancel();
      _still.value = false;
    }
    return false;
  }

  List<Map<String, dynamic>> _allExercises = [];
  List<Map<String, dynamic>> _filteredExercises = [];
  String _selectedCategory = 'TODOS';
  bool _isLoading = true;
  StreamSubscription<String>? _syncSub;
  List<String> _favorites = [];

  List<String> _recent = [];

  final List<String> _categories = [
    'TODOS',
    'RECIENTES',
    'FAVORITOS',
    'PECHO',
    'ESPALDA',
    'PIERNAS',
    'HOMBROS',
    'BRAZOS',
    'ABDOMEN',
    'CARDIO',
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
    _searchDebounce?.cancel();
    _stillTimer?.cancel();
    _still.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _syncSub?.cancel();
    super.dispose();
  }

  static String _labelOf(String c) => c[0] + c.substring(1).toLowerCase();

  void _reloadFavorites() {
    final favStr = StorageService().getString('favorite_exercises');
    if (favStr != null) {
      setState(() {
        _favorites = List<String>.from(jsonDecode(favStr));
        if (_selectedCategory == 'FAVORITOS') {
          _filter();
        }
      });
    }
  }

  Future<void> _loadExercises() async {
    final favStr = StorageService().getString('favorite_exercises');
    if (favStr != null) _favorites = List<String>.from(jsonDecode(favStr));
    _recent = WorkoutRepository().recentExerciseIds();
    if (_recent.isEmpty) _categories.remove('RECIENTES');
    try {
      _allExercises = await ExerciseCatalog.load();
    } catch (e) {
      debugPrint("Error loading exercises: $e");
    }
    if (!mounted) return;
    _isLoading = false;
    _filter();
  }

  void _toggleFavorite(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      if (!_favorites.remove(id)) _favorites.add(id);
      // La lista no se reordena aquí: perderías el sitio por el que ibas.
      if (_selectedCategory == 'FAVORITOS') {
        _filteredExercises =
            _filteredExercises.where((e) => _favorites.contains(e['id'].toString())).toList();
      }
    });
    StorageService().setString('favorite_exercises', jsonEncode(_favorites));
  }

  void _onSearch(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 180), () {
      if (mounted) _filter();
    });
  }

  void _filter() {
    final text = ExerciseCatalog.normalize(_searchController.text);
    final query = ExerciseCatalog.parseQuery(text);
    final favorites = _favorites.toSet();
    final results = _allExercises.where((e) {
      if (_selectedCategory == 'RECIENTES') {
        if (!_recent.contains(e['id'].toString())) return false;
      } else if (_selectedCategory == 'FAVORITOS') {
        if (!favorites.contains(e['id'].toString())) return false;
      } else if (_selectedCategory != 'TODOS' && e['muscleGroup'] != _selectedCategory) {
        return false;
      }
      return ExerciseCatalog.matches(e, query);
    }).toList();

    // Coincidencia exacta, luego favoritos, luego alfabético.
    int rank(Map<String, dynamic> e) => text.isNotEmpty && ExerciseCatalog.normalize(ExerciseCatalog.titleOf(e)) == text
        ? 0
        : (favorites.contains(e['id'].toString()) ? 1 : 2);
    results.sort((a, b) {
      if (_selectedCategory == 'RECIENTES') {
        return _recent.indexOf(a['id'].toString()) - _recent.indexOf(b['id'].toString());
      }
      final r = rank(a) - rank(b);
      return r != 0
          ? r
          : ExerciseCatalog.normalize(ExerciseCatalog.titleOf(a))
              .compareTo(ExerciseCatalog.normalize(ExerciseCatalog.titleOf(b)));
    });

    _still.value = false;
    setState(() => _filteredExercises = results);
    _wakeGifs();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final picking = widget.onSelect != null;
    return Scaffold(
      backgroundColor: ship.wall,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ShipBackdrop(
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, 12, picking ? 12 : 100),
                      child: Briefcase(
                        // En mitad de un entrenamiento no se hace esperar.
                        animate: !picking,
                        ready: !_isLoading,
                        lid: _controls(ship),
                        base: HullPanel(
                          radius: 26,
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(17),
                            child: ColoredBox(color: ship.deckLow, child: _foam()),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls(ShipPalette ship) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text('Maletín Hoi-Poi',
                      style: TextStyle(
                          color: ship.ink, fontSize: 21, fontWeight: FontWeight.w900)),
                ),
                Text(
                    _filteredExercises.length == 1
                        ? '1 cápsula'
                        : '${_filteredExercises.length} cápsulas',
                    style: TextStyle(color: ship.inkSoft, fontSize: 14)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              style: TextStyle(color: ship.ink, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Buscar ejercicio, músculo o material',
                hintStyle: TextStyle(color: ship.inkSoft, fontSize: 15),
                prefixIcon: Icon(Icons.search, color: ship.inkSoft, size: 22),
                suffixIcon: ValueListenableBuilder(
                  valueListenable: _searchController,
                  builder: (_, value, __) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          icon: Icon(Icons.close, color: ship.inkSoft, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _filter();
                          },
                        ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
              itemCount: _categories.length,
              itemBuilder: (context, i) {
                final cat = _categories[i];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _CategoryKey(
                    label: _labelOf(cat),
                    // El punto dice qué color de tapa buscar.
                    color: const {'TODOS', 'RECIENTES', 'FAVORITOS'}.contains(cat)
                        ? null
                        : muscleColor(cat),
                    selected: _selectedCategory == cat,
                    onTap: () {
                      setState(() => _selectedCategory = cat);
                      _filter();
                    },
                  ),
                );
              },
            ),
          ),
        ],
      );

  Widget _foam() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.actionOrange));
    }
    if (_filteredExercises.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Compartimento vacío',
                  style: TextStyle(
                      color: ShipPalette.deckInk, fontSize: 17, fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('Prueba con otra palabra u otro grupo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ShipPalette.deckSoft, fontSize: 14.5)),
            ],
          ),
        ),
      );
    }
    return RawScrollbar(
      controller: _scrollController,
      thumbColor: const Color(0x66A3B0C3),
      radius: const Radius.circular(2),
      thickness: 3,
      padding: const EdgeInsets.symmetric(vertical: 10),
      interactive: true,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 14),
          itemCount: _filteredExercises.length,
          // Altura fija: saltar al final no construye lo de en medio.
          itemExtent: HoiPoiCapsuleCard.extent,
          cacheExtent: 250,
          addAutomaticKeepAlives: false,
          physics: const BouncingScrollPhysics(),
          itemBuilder: (context, index) {
            final ex = _filteredExercises[index];
            final id = ex['id'].toString();
            return HoiPoiCapsuleCard(
              key: ValueKey(id),
              exerciseData: ex,
              isFavorite: _favorites.contains(id),
              onFavoriteToggle: () => _toggleFavorite(id),
              taken: _taken.contains(id),
              onSelect: widget.onSelect == null
                  ? null
                  : () {
                      setState(() => _taken.add(id));
                      widget.onSelect!(ex);
                    },
              playing: _still,
            );
          },
        ),
      ),
    );
  }
}

/// Tecla de filtro. La elegida se enciende en naranja.
class _CategoryKey extends StatelessWidget {
  final String label;
  final Color? color;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryKey(
      {required this.label, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: shipKey(ship, active: selected, radius: 12),
          child: Row(
            children: [
              if (color != null) ...[
                ShipLed(color: selected ? ShipPalette.plateInk : color!),
                const SizedBox(width: 8),
              ],
              Text(label,
                  style: TextStyle(
                      color: selected ? ShipPalette.plateInk : ship.ink,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
