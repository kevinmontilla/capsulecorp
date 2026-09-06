import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../widgets/hoi_poi_capsule_card.dart';
import 'dart:async';

/// Bulma's Capsule Corp Briefcase (Maletín de Cápsulas Hoi-Poi).
/// Diegetically designed with tactile claymorphism and high-density EVA foam:
/// - Brushed titanium/aluminum outer frame with corner bumpers and chrome latches
/// - Claymorphic search bar with instant clear
/// - Horizontal tactile pill filter bar for rapid 1-tap category switching
/// - High-performance paginated infinite scroll (fixes GIF decoding memory lag)
/// - Molded protective foam bed with deep debossed capsule slots
class CatalogView extends StatefulWidget {
  final bool isSelectionMode;
  final Function(Map<String, dynamic>)? onSelect;

  const CatalogView({super.key, this.isSelectionMode = false, this.onSelect});

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  final ScrollController _scrollController = ScrollController();
  List<dynamic> _allExercises = [];
  List<dynamic> _filteredExercises = [];
  String _searchQuery = '';
  String _selectedCategory = 'TODOS';
  bool _isLoading = true;
  StreamSubscription<String>? _syncSub;
  List<String> _favorites = [];

  // Performance pagination limit to prevent lag
  int _displayLimit = 30;

  final List<String> _categories = [
    'TODOS',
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
    _scrollController.addListener(_onScroll);

    _syncSub = SyncService().onSyncUpdate.listen((key) {
      if (key == 'favorite_exercises' && mounted) {
        _reloadFavorites();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _syncSub?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      if (_displayLimit < _filteredExercises.length) {
        setState(() {
          _displayLimit = (_displayLimit + 25).clamp(0, _filteredExercises.length);
        });
      }
    }
  }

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

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .trim();
  }

  Future<void> _loadExercises() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/data/exercises_es.json');
      final decoded = jsonDecode(jsonStr) as List<dynamic>;

      final favStr = StorageService().getString('favorite_exercises');
      if (favStr != null) {
        _favorites = List<String>.from(jsonDecode(favStr));
      }

      // Robust muscle classification dictionary
      for (var ex in decoded) {
        final target = _normalize((ex['target'] ?? '').toString());
        final bodyPart = _normalize((ex['bodyPart'] ?? '').toString());
        final name = _normalize((ex['name'] ?? '').toString());

        if (target.contains('pecho') || target.contains('pectoral') || target.contains('chest')) {
          ex['muscleGroup'] = 'PECHO';
        } else if (target.contains('espalda') || target.contains('dorsal') || target.contains('back') || target.contains('trapec')) {
          ex['muscleGroup'] = 'ESPALDA';
        } else if (target.contains('cuadric') || target.contains('isquio') || target.contains('glute') || target.contains('pantorr') || target.contains('pierna') || target.contains('calf') || target.contains('calves') || target.contains('quad') || target.contains('hamstring') || target.contains('adductor')) {
          ex['muscleGroup'] = 'PIERNAS';
        } else if (target.contains('hombro') || target.contains('deltoid') || target.contains('delt') || target.contains('shoulder')) {
          ex['muscleGroup'] = 'HOMBROS';
        } else if (target.contains('bicep') || target.contains('tricep') || target.contains('brazo') || target.contains('antebrazo') || target.contains('arm') || target.contains('forearm')) {
          ex['muscleGroup'] = 'BRAZOS';
        } else if (target.contains('abdom') || target.contains('core') || target.contains('oblicu') || target.contains('abs')) {
          ex['muscleGroup'] = 'ABDOMEN';
        } else if (target.contains('cardio') || bodyPart.contains('cardio') || name.contains('run') || name.contains('bike')) {
          ex['muscleGroup'] = 'CARDIO';
        } else {
          ex['muscleGroup'] = 'MIXTO';
        }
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
        backgroundColor: const Color(0xFF131F33),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.capsuleCorpBlue, width: 1.5),
        ),
        title: const Text(
          'SINCRONIZACIÓN DE CÁPSULA',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 14,
            letterSpacing: 1.2,
          ),
        ),
        content: Text(
          '¿Deseas $actionText tus favoritos esta cápsula Hoi-Poi?',
          style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCELAR', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('CONFIRMAR', style: TextStyle(fontWeight: FontWeight.w900)),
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

    // 1. Muscle Category Filter
    if (_selectedCategory == 'FAVORITOS') {
      results = results.where((e) => _favorites.contains(e['id'].toString())).toList();
    } else if (_selectedCategory != 'TODOS') {
      results = results.where((e) => e['muscleGroup'] == _selectedCategory).toList();
    }

    // 2. Normalized Search Filter across name, target, equipment, and instructions
    if (_searchQuery.isNotEmpty) {
      final q = _normalize(_searchQuery);
      results = results.where((e) {
        final name = _normalize(e['name']?.toString() ?? '');
        final target = _normalize(e['target']?.toString() ?? '');
        final equipment = _normalize(e['equipment']?.toString() ?? '');
        return name.contains(q) || target.contains(q) || equipment.contains(q);
      }).toList();
    }

    // 3. Sorting (Favorites first, then search exact match, then alphabetical)
    results.sort((a, b) {
      if (_searchQuery.isNotEmpty) {
        final aName = _normalize(a['name']?.toString() ?? '');
        final bName = _normalize(b['name']?.toString() ?? '');
        final q = _normalize(_searchQuery);
        final aExact = aName == q;
        final bExact = bName == q;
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
      _displayLimit = 30; // Reset pagination window for new search/filter
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedCount = (_filteredExercises.length < _displayLimit)
        ? _filteredExercises.length
        : _displayLimit;

    return Scaffold(
      backgroundColor: const Color(0xFF070B12),
      body: SafeArea(
        bottom: false,
        child: Container(
          // ===================================================================
          // OUTER BRIEFCASE CHASSIS (Maletín de Aluminio Cepillado de Bulma)
          // ===================================================================
          margin: EdgeInsets.only(
            left: 10,
            right: 10,
            top: 4,
            bottom: widget.onSelect != null ? 12 : 104,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF0A0F18),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: const Color(0xFF94A3B8),
              width: 3.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: const Color(0xFF64748B).withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            children: [
              // ===============================================================
              // 1. BRIEFCASE TOP LID WITH CHROME LATCHES & ENGRAVED PLATE
              // ===============================================================
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFE2E8F0),
                      Color(0xFFCBD5E1),
                      Color(0xFF94A3B8),
                    ],
                    stops: [0.0, 0.25, 0.70, 1.0],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  border: const Border(
                    bottom: BorderSide(color: Color(0xFF334155), width: 2.0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dual Chrome Latches and Center Grip Handle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const _BriefcaseChromeLatch(),
                        Container(
                          width: 80,
                          height: 7,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF334155), Color(0xFF1E293B)],
                            ),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.white70, width: 0.8),
                          ),
                        ),
                        const _BriefcaseChromeLatch(),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Identification Plate
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: AppColors.capsuleCorpBlue, width: 2.8),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.capsuleCorpBlue.withOpacity(0.3),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.capsuleCorpBlue, width: 2.8),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                "MALETÍN HOI-POI // CAPSULE CORP.",
                                style: TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              Row(
                                children: [
                                  const Text(
                                    "ESTUCHE TÁCTICO // MODEL CC-09",
                                    style: TextStyle(
                                      color: Color(0xFF334155),
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const Spacer(),
                                  // Digital Capacity Tag
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0284C7),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      "${_filteredExercises.length} CÁPSULAS",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ===============================================================
              // 2. CLAYMORPHIC SEARCH BAR & CATEGORY PILLS (Adaptada y Fluida)
              // ===============================================================
              Container(
                color: const Color(0xFF090E16),
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 2.1 Claymorphic Search Input with Clear Button
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white, width: 2.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TextField(
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Buscar cápsula, músculo o equipo...',
                          hintStyle: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.capsuleCorpBlue,
                            size: 20,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.cancel, color: Color(0xFF64748B), size: 18),
                                  onPressed: () {
                                    setState(() => _searchQuery = '');
                                    _filter();
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onChanged: (val) {
                          _searchQuery = val;
                          _filter();
                        },
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 2.2 Horizontal Tactile Category Filter Pills (1-Tap Switch)
                    SizedBox(
                      height: 32,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _categories.length,
                        itemBuilder: (context, idx) {
                          final cat = _categories[idx];
                          final isSelected = _selectedCategory == cat;

                          return Padding(
                            padding: const EdgeInsets.only(right: 6.0),
                            child: GestureDetector(
                              onTap: () {
                                setState(() => _selectedCategory = cat);
                                _filter();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                                        )
                                      : const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                                        ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isSelected ? Colors.white : const Color(0xFF334155),
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isSelected
                                          ? const Color(0xFF0284C7).withOpacity(0.4)
                                          : Colors.black.withOpacity(0.2),
                                      blurRadius: isSelected ? 6 : 2,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    cat == 'FAVORITOS' ? '★ FAVORITOS' : cat,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                                      fontSize: 10,
                                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // ===============================================================
              // 3. MOLDED HIGH-DENSITY PROTECTIVE FOAM BED (Cápsulas)
              // ===============================================================
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF080D14),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                  ),
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)))
                      : _filteredExercises.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inventory_2_outlined,
                                    size: 52,
                                    color: Colors.white.withOpacity(0.25),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    "COMPARTIMENTO VACÍO",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.4,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    "No se encontraron cápsulas con estos criterios.",
                                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                                  ),
                                ],
                              ),
                            )
                          : RawScrollbar(
                              controller: _scrollController,
                              thumbColor: const Color(0xFF00E5FF).withOpacity(0.35),
                              radius: const Radius.circular(4),
                              thickness: 3.5,
                              padding: const EdgeInsets.only(right: 2, top: 8, bottom: 8),
                              interactive: true,
                              child: ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.only(
                                  left: 8,
                                  right: 8,
                                  top: 6,
                                  bottom: 16,
                                ),
                                itemCount: displayedCount,
                                // Performance optimizations:
                                cacheExtent: 250,
                                addAutomaticKeepAlives: false,
                                addRepaintBoundaries: true,
                                physics: const BouncingScrollPhysics(),
                                itemBuilder: (context, index) {
                                  final ex = _filteredExercises[index];
                                  final id = ex['id'].toString();
                                  return HoiPoiCapsuleCard(
                                    exerciseData: ex,
                                    isFavorite: _favorites.contains(id),
                                    onFavoriteToggle: () => _toggleFavorite(id),
                                    onSelect: widget.onSelect != null ? () => widget.onSelect!(ex) : null,
                                    slotIndex: index + 1,
                                  );
                                },
                              ),
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Heavy duty spring latch for Bulma's Briefcase
class _BriefcaseChromeLatch extends StatelessWidget {
  const _BriefcaseChromeLatch();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 14,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFCBD5E1),
            Color(0xFF64748B),
          ],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 16,
          height: 3.5,
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
    );
  }
}
