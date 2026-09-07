import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:async';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../widgets/hoi_poi_capsule_card.dart';
import '../widgets/spaceship_workbench_background.dart';

/// Bulma's Capsule Corp Briefcase (Maletín Táctico de Cápsulas Hoi-Poi).
/// Diegetically integrated into the Capsule Corp Spaceship Laboratory:
/// - Resting physically on an aerospace titanium & polymer laboratory workbench with panel lines & cyan LED rails.
/// - Authentic Capsule Corp design language: ultra-smooth rounded continuous curves (no harsh military angles).
/// - High-tech pearlescent polymer chassis with claymorphic 3D volume and realistic directional lighting.
/// - Ergonomic arched carry handle with chrome cylindrical pivots.
/// - Integrated Capsule Corp embossed badge with glowing digital capacity readout.
/// - Tactile claymorphic search scanner and category selector pills.
/// - High-density EVA foam tray holding the 3D Phong-shaded Hoi-Poi capsules.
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

      // Muscle classification dictionary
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
      debugPrint("Error loading exercises: $e");
      setState(() => _isLoading = false);
    }
  }

  void _toggleFavorite(String id) {
    final isFav = _favorites.contains(id);
    HapticFeedback.lightImpact();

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
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // ===================================================================
          // 1. SCENIC BACKGROUND: CAPSULE CORP SPACESHIP WORKBENCH
          // ===================================================================
          const Positioned.fill(
            child: SpaceshipWorkbenchBackground(),
          ),

          // ===================================================================
          // 2. DIEGETIC FOREGROUND: HOI-POI BRIEFCASE ON THE WORKBENCH
          // ===================================================================
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 12),
                // 2.1 Top Ergonomic Carry Handle (Toriyama Curved Aesthetic)
                const _BriefcaseCarryHandle(),

                // 2.2 Main Capsule Corp Briefcase Tactical Chassis
                Expanded(
                  child: Container(
                    margin: EdgeInsets.only(
                      left: 14,
                      right: 14,
                      top: 0,
                      bottom: widget.onSelect != null ? 12 : 94,
                    ),
                    decoration: BoxDecoration(
                      // Premium Capsule Corp Pearlescent Polymer Chassis with 3D Volumetric Depth
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFFFFFF), // Specular light highlight on top curved rim
                          Color(0xFFF1F5F9), // Pearl white upper shell
                          Color(0xFFE2E8F0), // Toriyama high-tech polymer tone
                          Color(0xFFCBD5E1), // Mid curve shading
                          Color(0xFF94A3B8), // Lower rim ambient occlusion
                        ],
                        stops: [0.0, 0.08, 0.45, 0.85, 1.0],
                      ),
                      borderRadius: BorderRadius.circular(36), // Authentic smooth Capsule Corp curves
                      boxShadow: [
                        // Deep contact shadow on the spaceship workbench
                        BoxShadow(
                          color: Colors.black.withOpacity(0.70),
                          blurRadius: 28,
                          offset: const Offset(0, 16),
                        ),
                        // Ambient cyan glow reflection from laboratory guide rail
                        BoxShadow(
                          color: const Color(0xFF00E5FF).withOpacity(0.15),
                          blurRadius: 18,
                          spreadRadius: -2,
                        ),
                        // Top specular edge highlight
                        BoxShadow(
                          color: Colors.white.withOpacity(0.9),
                          blurRadius: 2,
                          offset: const Offset(0, -1),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(36),
                      child: Stack(
                        children: [
                          // Molded 3D Chamfer Bevel Ring
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(36),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.92),
                                  width: 2.2,
                                ),
                              ),
                            ),
                          ),

                          // Inner Rubber Weather-Gasket & Molded EVA Foam Bed
                          Padding(
                            padding: const EdgeInsets.all(7.5),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF080D17),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: const Color(0xFF1E293B),
                                  width: 1.6,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.50),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  // ===========================================
                                  // 1. CAPSULE CORP EMBOSSED NAMEPLATE
                                  // ===========================================
                                  _BriefcaseHeader(
                                    totalCapsules: _filteredExercises.length,
                                  ),

                                  // ===========================================
                                  // 2. TACTICAL INDEXING CONSOLE (Search & Filters)
                                  // ===========================================
                                  Container(
                                    color: const Color(0xFF0A0F18),
                                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // 2.1 Claymorphic Search Scanner Input
                                        Container(
                                          height: 44,
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFFFFFFFF),
                                                Color(0xFFF8FAFC),
                                                Color(0xFFE2E8F0),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(22),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.35),
                                                blurRadius: 6,
                                                offset: const Offset(0, 3),
                                              ),
                                              BoxShadow(
                                                color: Colors.white.withOpacity(0.8),
                                                blurRadius: 2,
                                                offset: const Offset(0, -1),
                                              ),
                                            ],
                                            border: Border.all(
                                              color: const Color(0xFFCBD5E1),
                                              width: 1.0,
                                            ),
                                          ),
                                          child: TextField(
                                            style: const TextStyle(
                                              color: Color(0xFF0F172A),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'Escanear cápsula, músculo o equipo...',
                                              hintStyle: const TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              prefixIcon: const Icon(
                                                Icons.search,
                                                color: Color(0xFF0284C7),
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

                                        // 2.2 Horizontal Tactile Category Filter Selector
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
                                                              colors: [
                                                                Color(0xFF38BDF8),
                                                                Color(0xFF0284C7),
                                                              ],
                                                            )
                                                          : const LinearGradient(
                                                              begin: Alignment.topCenter,
                                                              end: Alignment.bottomCenter,
                                                              colors: [
                                                                Color(0xFF1E293B),
                                                                Color(0xFF0F172A),
                                                              ],
                                                            ),
                                                      borderRadius: BorderRadius.circular(16),
                                                      border: Border.all(
                                                        color: isSelected
                                                            ? Colors.white.withOpacity(0.9)
                                                            : const Color(0xFF334155),
                                                        width: isSelected ? 1.4 : 0.9,
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: isSelected
                                                              ? const Color(0xFF0284C7).withOpacity(0.5)
                                                              : Colors.black.withOpacity(0.25),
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

                                  // ===========================================
                                  // 3. MOLDED HIGH-DENSITY PROTECTIVE FOAM BED
                                  // ===========================================
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        // Matte dark charcoal EVA foam tray bed
                                        color: const Color(0xFF0C1320),
                                        borderRadius: const BorderRadius.only(
                                          bottomLeft: Radius.circular(22),
                                          bottomRight: Radius.circular(22),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.40),
                                            blurRadius: 6,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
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
                                                  thumbColor: const Color(0xFF00E5FF).withOpacity(0.4),
                                                  radius: const Radius.circular(4),
                                                  thickness: 3.5,
                                                  padding: const EdgeInsets.only(right: 2, top: 8, bottom: 8),
                                                  interactive: true,
                                                  child: ListView.builder(
                                                    controller: _scrollController,
                                                    padding: const EdgeInsets.only(
                                                      left: 8,
                                                      right: 8,
                                                      top: 8,
                                                      bottom: 110,
                                                    ),
                                                    itemCount: displayedCount,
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

                          // ===================================================
                          // DUAL ROUNDED CLAYMORPHIC LATERAL LATCHES
                          // ===================================================
                          const Positioned(
                            top: 90,
                            left: 0,
                            child: _SideToggleLatch(isLeft: true),
                          ),
                          const Positioned(
                            top: 90,
                            right: 0,
                            child: _SideToggleLatch(isLeft: false),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Claymorphic 3D Briefcase Carry Handle (Asa Ergonómica Orgánica Capsule Corp)
class _BriefcaseCarryHandle extends StatelessWidget {
  const _BriefcaseCarryHandle();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 174,
      height: 32,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // 1. Arched Ergonomic Handle Shell (Smooth continuous Toriyama curve)
          Container(
            width: 162,
            height: 30,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFFFF), // Specular rim
                  Color(0xFFF1F5F9), // Pearl white
                  Color(0xFFCBD5E1), // Satin alloy
                  Color(0xFF64748B), // Underside shadow
                ],
                stops: [0.0, 0.25, 0.70, 1.0],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.50),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.8),
                  blurRadius: 2,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
            child: Container(
              // Inner opening: transparent so the spaceship background shows through
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
                border: Border.all(
                  color: const Color(0xFF94A3B8).withOpacity(0.5),
                  width: 1.2,
                ),
              ),
            ),
          ),

          // 2. Central Ribbed Ergonomic Grip (Soft Touch Silicone/Polymer)
          Positioned(
            top: 0,
            child: Container(
              width: 78,
              height: 11,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF475569),
                    Color(0xFF1E293B),
                    Color(0xFF0F172A),
                  ],
                ),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.40),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                  BoxShadow(
                    color: Colors.white.withOpacity(0.3),
                    blurRadius: 1,
                    offset: const Offset(0, -1),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  7,
                  (i) => Container(
                    width: 2.0,
                    height: 7.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFF64748B),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Left & Right Cylindrical Hinge Mounts (Polished Chrome / Alloy)
          const Positioned(
            left: 8,
            bottom: 0,
            child: _HandleHingeAnchor(),
          ),
          const Positioned(
            right: 8,
            bottom: 0,
            child: _HandleHingeAnchor(),
          ),
        ],
      ),
    );
  }
}

class _HandleHingeAnchor extends StatelessWidget {
  const _HandleHingeAnchor();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 12,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFCBD5E1), Color(0xFF475569)],
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.40),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF94A3B8), width: 1.0),
          ),
        ),
      ),
    );
  }
}

/// Tactile Rounded Claymorphic Side Clasp
class _SideToggleLatch extends StatelessWidget {
  final bool isLeft;

  const _SideToggleLatch({required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 44,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFE2E8F0),
            Color(0xFF94A3B8),
            Color(0xFF475569),
          ],
        ),
        borderRadius: BorderRadius.only(
          topRight: isLeft ? const Radius.circular(8) : Radius.zero,
          bottomRight: isLeft ? const Radius.circular(8) : Radius.zero,
          topLeft: !isLeft ? const Radius.circular(8) : Radius.zero,
          bottomLeft: !isLeft ? const Radius.circular(8) : Radius.zero,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 6,
            offset: Offset(isLeft ? 2 : -2, 3),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 4.5,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.capsuleCorpBlue,
            borderRadius: BorderRadius.circular(2.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.capsuleCorpBlue.withOpacity(0.6),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Engraved Specification Nameplate with Capsule Corp Insignia
class _BriefcaseHeader extends StatelessWidget {
  final int totalCapsules;

  const _BriefcaseHeader({required this.totalCapsules});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF1F5F9),
            Color(0xFFE2E8F0),
            Color(0xFFCBD5E1),
          ],
          stops: [0.0, 0.25, 0.70, 1.0],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: const Border(
          bottom: BorderSide(color: Color(0xFF334155), width: 1.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          // 3D Capsule Corp Metallic Insignia
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: AppColors.capsuleCorpBlue, width: 2.8),
              boxShadow: [
                BoxShadow(
                  color: AppColors.capsuleCorpBlue.withOpacity(0.4),
                  blurRadius: 8,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.capsuleCorpBlue, width: 3.0),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Technical Specification Markings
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
                const SizedBox(height: 2),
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
                    // Digital Capacity Readout
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.0),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFF0284C7)],
                        ),
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00E5FF).withOpacity(0.4),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        "$totalCapsules CÁPSULAS",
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
    );
  }
}
