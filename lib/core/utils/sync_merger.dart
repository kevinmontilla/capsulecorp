import 'dart:convert';

/// Une datos locales y de la nube sin perder ninguno de los dos lados.
class SyncMerger {
  /// Unión por `id`. Si ambos lados tienen el mismo elemento gana el local,
  /// que es el que aún puede estar pendiente de subir.
  static List<Map<String, dynamic>> byId(
      List<Map<String, dynamic>> local, List<Map<String, dynamic>> cloud) {
    final out = <String, Map<String, dynamic>>{
      for (final c in cloud) c['id'].toString(): c,
    };
    for (final l in local) {
      out[l['id'].toString()] = l;
    }
    return out.values.toList();
  }

  /// Como [byId], pero además une el historial (`logs`) de cada ejercicio.
  static List<Map<String, dynamic>> exercises(
      List<Map<String, dynamic>> local, List<Map<String, dynamic>> cloud) {
    final cloudById = {for (final c in cloud) c['id'].toString(): c};
    return byId(local, cloud).map((ex) {
      final other = cloudById[ex['id'].toString()];
      if (other == null || identical(other, ex)) return ex;
      final logs = <String, Map<String, dynamic>>{};
      for (final log in [...?(other['logs'] as List?), ...?(ex['logs'] as List?)]) {
        final m = Map<String, dynamic>.from(log as Map);
        logs['${m['date']}|${m['type']}'] = m;
      }
      final sorted = logs.values.toList()
        ..sort((a, b) => a['date'].toString().compareTo(b['date'].toString()));
      return {...ex, 'logs': sorted};
    }).toList();
  }

  /// El libro de recompensas solo crece, así que fusionar es unir entradas.
  static String ledger(String? local, String? cloud) {
    Map<String, dynamic> parse(String? s) {
      if (s == null || s.isEmpty) return {};
      try {
        return Map<String, dynamic>.from(jsonDecode(s) as Map);
      } catch (_) {
        return {};
      }
    }

    // Orden estable: dos dispositivos con lo mismo producen el mismo texto.
    final merged = {...parse(local), ...parse(cloud)};
    final keys = merged.keys.toList()..sort();
    return jsonEncode({for (final k in keys) k: merged[k]});
  }

  static List<Map<String, dynamic>> decodeList(String? json) {
    if (json == null) return [];
    try {
      return (jsonDecode(json) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
