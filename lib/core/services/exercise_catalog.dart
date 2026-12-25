import 'dart:convert';
import 'package:flutter/services.dart';

/// Catálogo de ejercicios, leído una sola vez por arranque.
class ExerciseCatalog {
  static Future<List<Map<String, dynamic>>>? _loading;
  static final Map<String, Map<String, dynamic>> _byId = {};

  /// Texto normalizado por ejercicio, para no recalcularlo en cada tecla.
  static final Map<String, String> _haystack = {};

  static Future<List<Map<String, dynamic>>> load() => _loading ??= _load();

  static Map<String, dynamic>? byId(String id) => _byId[id];

  static Future<List<Map<String, dynamic>>> _load() async {
    try {
      final decoded = jsonDecode(
          await rootBundle.loadString('assets/data/exercises_es.json')) as List;
      final list = [for (final e in decoded) Map<String, dynamic>.from(e as Map)];
      final names = Map<String, dynamic>.from(
          jsonDecode(await rootBundle.loadString('assets/data/names_es.json')) as Map);
      for (final ex in list) {
        ex['muscleGroup'] = groupOf(ex);
        final id = ex['id'].toString();
        ex['nameEs'] = names[id];
        _byId[id] = ex;
        _haystack[id] = normalize(
            '${ex['name']} ${ex['nameEs'] ?? ''} ${ex['target']} ${ex['equipment']} ${ex['muscleGroup']} '
            '${label(ex['target'] ?? '')} ${label(ex['equipment'] ?? '')}');
      }
      return list;
    } catch (_) {
      _loading = null; // Permite reintentar.
      rethrow;
    }
  }

  /// Nombre para mostrar: en español cuando hay traducción.
  static String titleOf(Map<String, dynamic> ex) => (ex['nameEs'] ?? ex['name'] ?? '').toString();

  /// Nombre actual de un ejercicio guardado, aunque se apuntase en inglés.
  static String nameFor(String id, String saved) =>
      _byId[id] == null ? saved : titleOf(_byId[id]!);

  /// Miniatura fija: unos 7 KB frente a los 90 KB del GIF animado.
  static String? thumbnailOf(Map<String, dynamic> ex) {
    final gif = ex['gifUrl'] as String?;
    if (gif == null || !gif.contains('/videos/') || !gif.endsWith('.gif')) return null;
    return '${gif.substring(0, gif.length - 4).replaceFirst('/videos/', '/images/')}.jpg';
  }

  static const _labels = {
    'pectorals': 'Pectorales', 'delts': 'Hombros', 'forearms': 'Antebrazos',
    'spine': 'Lumbares', 'traps': 'Trapecios', 'adductors': 'Aductores',
    'abductors': 'Abductores', 'serratus anterior': 'Serrato',
    'levator scapulae': 'Cuello',
    'body weight': 'Sin material', 'dumbbell': 'Mancuerna', 'cable': 'Polea',
    'barbell': 'Barra', 'leverage machine': 'Máquina', 'band': 'Banda',
    'smith machine': 'Máquina Smith', 'kettlebell': 'Pesa rusa', 'weighted': 'Con lastre',
    'stability ball': 'Pelota', 'ez barbell': 'Barra Z', 'assisted': 'Asistido',
    'sled machine': 'Prensa', 'medicine ball': 'Balón medicinal', 'rope': 'Cuerda',
    'roller': 'Rodillo', 'resistance band': 'Banda', 'bosu ball': 'Bosu',
    'olympic barbell': 'Barra olímpica', 'wheel roller': 'Rueda abdominal',
    'upper body ergometer': 'Ergómetro', 'skierg machine': 'SkiErg', 'hammer': 'Maza',
    'stationary bike': 'Bicicleta', 'tire': 'Neumático', 'trap bar': 'Barra hexagonal',
    'elliptical machine': 'Elíptica', 'stepmill machine': 'Escaladora',
  };

  /// Músculo o material en español.
  static String label(Object value) => _labels['$value'.toLowerCase()] ?? '$value';

  static String normalize(String input) {
    const from = 'áéíóúüñ', to = 'aeiouun';
    var out = input.toLowerCase();
    for (int i = 0; i < from.length; i++) {
      out = out.replaceAll(from[i], to[i]);
    }
    return out.trim();
  }

  static const _groups = {
    'PECHO': ['pecho', 'pectoral', 'chest', 'serratus'],
    'ESPALDA': ['espalda', 'dorsal', 'back', 'trap', 'spine', 'levator'],
    'PIERNAS': [
      'cuadric', 'isquio', 'glute', 'pantorr', 'pierna', 'calf', 'calves',
      'quad', 'hamstring', 'adductor', 'abductor',
    ],
    'HOMBROS': ['hombro', 'delt', 'shoulder'],
    'BRAZOS': ['bicep', 'tricep', 'brazo', 'arm'],
    'ABDOMEN': ['abdom', 'core', 'oblicu', 'abs'],
    'CARDIO': ['cardio'],
  };

  static String groupOf(Map<String, dynamic> ex) {
    final target = normalize('${ex['target'] ?? ''}');
    for (final g in _groups.entries) {
      if (g.value.any(target.contains)) return g.key;
    }
    return 'MIXTO';
  }

  // Los nombres del catálogo están en inglés; así se encuentran en español.
  static const _phrases = {
    'peso muerto': 'deadlift',
    'peso corporal': 'body weight',
    'sin material': 'body weight',
    'muscle up': 'muscle up',
  };
  static const _aliases = {
    'sentadilla': ['squat'],
    'banca': ['bench'],
    'banco': ['bench'],
    'inclinado': ['incline'],
    'declinado': ['decline'],
    'dominada': ['pull up', 'chin up'],
    'flexion': ['push up'],
    'lagartija': ['push up'],
    'remo': ['row'],
    'zancada': ['lunge'],
    'estocada': ['lunge'],
    'plancha': ['plank'],
    'fondo': ['dip'],
    'elevacion': ['raise'],
    'apertura': ['fly'],
    'encogimiento': ['shrug'],
    'jalon': ['pulldown'],
    'puente': ['bridge'],
    'patada': ['kickback'],
    'mancuerna': ['dumbbell'],
    'barra': ['barbell'],
    'polea': ['cable'],
    'maquina': ['machine', 'leverage'],
    'pesa': ['kettlebell'],
    'banda': ['band'],
    'goma': ['band'],
    'correr': ['run'],
    'bicicleta': ['bike', 'bicycle'],
    'saltar': ['jump'],
    'salto': ['jump'],
    'comba': ['jump rope'],
    'estiramiento': ['stretch'],
    'lateral': ['lateral', 'side'],
    'frontal': ['front'],
    'pierna': ['leg'],
    'sentado': ['seated'],
    'antebrazo': ['forearm'],
    'hombro': ['shoulder'],
    'gemelo': ['pantorrilla', 'calf'],
  };
  static const _ignored = {'de', 'con', 'en', 'el', 'la', 'los', 'las', 'a', 'y'};

  /// Alternativas válidas por cada palabra buscada; deben cumplirse todas.
  static List<List<String>> parseQuery(String query) {
    var q = normalize(query);
    for (final p in _phrases.entries) {
      q = q.replaceAll(p.key, p.value.replaceAll(' ', '\u0000'));
    }
    return [
      for (final raw in q.split(RegExp(r'\s+')))
        if (raw.isNotEmpty && !_ignored.contains(raw))
          _alternatives(raw.replaceAll('\u0000', ' ')),
    ];
  }

  static List<String> _alternatives(String word) {
    final singular = word.length > 4 ? word.replaceFirst(RegExp(r'(es|s)$'), '') : word;
    return [
      word,
      for (final a in _aliases.entries)
        if (a.key == word ||
            a.key == singular ||
            '${singular}e' == a.key ||
            (word.length >= 4 && a.key.startsWith(word)))
          ...a.value,
    ];
  }

  static bool matches(Map<String, dynamic> ex, List<List<String>> query) {
    final text = _haystack[ex['id'].toString()] ?? '';
    return query.every((options) => options.any(text.contains));
  }
}
