import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';

class ExerciseCard extends StatelessWidget {
  final Map<String, dynamic> exerciseData;
  final VoidCallback? onSelect;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;

  const ExerciseCard({
    super.key, 
    required this.exerciseData, 
    this.onSelect,
    this.isFavorite = false,
    this.onFavoriteToggle,
  });

  String _translateBodyPart(String val) {
    switch (val.toLowerCase()) {
      case 'back': return 'Espalda';
      case 'cardio': return 'Cardio';
      case 'chest': return 'Pecho';
      case 'lower arms': return 'Antebrazos';
      case 'lower legs': return 'Pantorrillas';
      case 'neck': return 'Cuello';
      case 'shoulders': return 'Hombros';
      case 'upper arms': return 'Brazos';
      case 'upper legs': return 'Piernas';
      case 'waist': return 'Cintura';
      default: return val;
    }
  }

  String _translateTarget(String val) {
    switch (val.toLowerCase()) {
      case 'abductors': return 'Abductores';
      case 'abs': return 'Abdomen';
      case 'adductors': return 'Aductores';
      case 'biceps': return 'Bíceps';
      case 'calves': return 'Gemelos';
      case 'cardiovascular system': return 'Cardio';
      case 'delts': return 'Deltoides';
      case 'forearms': return 'Antebrazos';
      case 'glutes': return 'Glúteos';
      case 'hamstrings': return 'Isquiotibiales';
      case 'lats': return 'Dorsales';
      case 'levator scapulae': return 'Elevador de escápula';
      case 'pectorals': return 'Pectorales';
      case 'quads': return 'Cuádriceps';
      case 'serratus anterior': return 'Serrato anterior';
      case 'spine': return 'Columna';
      case 'traps': return 'Trapecios';
      case 'triceps': return 'Tríceps';
      case 'upper back': return 'Espalda Alta';
      default: return val;
    }
  }

  String _translateEquipment(String val) {
    switch (val.toLowerCase()) {
      case 'body weight': return 'Peso Corporal';
      case 'cable': return 'Polea';
      case 'barbell': return 'Barra';
      case 'dumbbell': return 'Mancuerna';
      case 'kettlebell': return 'Pesa Rusa';
      case 'machine': return 'Máquina';
      case 'medicine ball': return 'Balón Medicinal';
      case 'resistance band': return 'Banda de Resistencia';
      case 'smith machine': return 'Máquina Smith';
      default: return val;
    }
  }

  void _showExerciseDetails(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.only(left: 20, right: 20, top: 24, bottom: 80),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Theme(
          data: Theme.of(context).copyWith(
            scrollbarTheme: ScrollbarThemeData(
              thumbColor: WidgetStateProperty.all(AppColors.primary.withOpacity(0.8)),
              thickness: WidgetStateProperty.all(6),
              radius: const Radius.circular(8),
            ),
          ),
          child: Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Image
              if (exerciseData['gifUrl'] != null)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Container(
                    width: double.infinity,
                    color: Colors.white,
                    child: Image.network(
                      exerciseData['gifUrl'],
                      fit: BoxFit.fitWidth,
                      cacheWidth: 800,
                      errorBuilder: (c, e, s) => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Icon(Icons.broken_image, color: Colors.grey, size: 50),
                        ),
                      ),
                    ),
                  ),
                ),
              
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            exerciseData['name'].toString().toUpperCase(),
                            style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color, fontSize: 18),
                          ),
                        ),
                        if (onFavoriteToggle != null)
                          IconButton(
                            icon: Icon(isFavorite ? Icons.star : Icons.star_border, color: isFavorite ? Colors.amber : Colors.grey, size: 28),
                            onPressed: () {
                               Navigator.pop(ctx);
                               onFavoriteToggle!();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Tag(text: _translateTarget(exerciseData['target'] ?? 'General'), color: AppColors.primary),
                        _Tag(text: _translateBodyPart(exerciseData['bodyPart'] ?? 'Músculo'), color: Colors.purpleAccent),
                        _Tag(text: _translateEquipment(exerciseData['equipment'] ?? 'Libre'), color: AppColors.capsuleGreen),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text("INSTRUCCIONES:", style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 1)),
                    const SizedBox(height: 8),
                    Text(
                      exerciseData['instructions'] is List
                        ? (exerciseData['instructions'] as List).join('\n\n')
                        : (exerciseData['instructions']?.isNotEmpty == true 
                            ? exerciseData['instructions'].toString().replaceAll(r'\n', '\n\n')
                            : "No hay instrucciones en español disponibles."),
                      style: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey[800], height: 1.5, fontSize: 14),
                    ),
                    if (onSelect != null) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: isDark ? Colors.white : Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            onSelect!();
                          },
                          icon: const Icon(Icons.check_circle),
                          label: const Text("SELECCIONAR ESTE EJERCICIO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                      )
                    ]
                  ],
                ),
              ),
            ],
          ),
        ),
       ),
      ),
     ),
    ),
   );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Card(
      color: isDark ? const Color(0xFF1E1E1E) : Theme.of(context).cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isFavorite 
            ? BorderSide(color: AppColors.primary.withOpacity(0.5), width: 1)
            : const BorderSide(color: Colors.transparent),
      ),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.2),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showExerciseDetails(context, isDark),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Thumbnail
              if (exerciseData['gifUrl'] != null)
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white,
                    border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    exerciseData['gifUrl'],
                    fit: BoxFit.cover,
                    cacheWidth: 120,
                    cacheHeight: 120,
                    errorBuilder: (c, e, s) => const Icon(Icons.image_not_supported, color: Colors.grey),
                  ),
                ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            exerciseData['name'].toString().toUpperCase(),
                            style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Tag(text: _translateTarget(exerciseData['target'] ?? 'General'), color: AppColors.primary),
                        _Tag(text: _translateEquipment(exerciseData['equipment'] ?? 'Libre'), color: AppColors.capsuleGreen),
                      ],
                    ),
                  ],
                ),
              ),
              if (onFavoriteToggle != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(isFavorite ? Icons.star : Icons.star_border, color: isFavorite ? Colors.amber : Colors.grey, size: 24),
                  onPressed: onFavoriteToggle,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;

  const _Tag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
