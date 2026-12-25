import 'dart:convert';

class CheckItem {
  final String id;
  final String label;

  /// Último día completado (yyyy-MM-dd). Así se reinicia solo cada día.
  final String? doneOn;
  const CheckItem({required this.id, required this.label, this.doneOn});

  CheckItem copyWith({String? label, String? Function()? doneOn}) => CheckItem(
        id: id,
        label: label ?? this.label,
        doneOn: doneOn == null ? this.doneOn : doneOn(),
      );
}

class ChecklistCodec {
  static const storageKey = 'gravity_checklist_v1';

  static const defaults = [
    CheckItem(id: 'agua', label: 'Beber 2 litros de agua'),
    CheckItem(id: 'proteina', label: 'Llegar a mi proteína diaria'),
    CheckItem(id: 'movilidad', label: '10 minutos de movilidad'),
    CheckItem(id: 'sueno', label: 'Dormir 8 horas'),
  ];

  static List<CheckItem> decode(String? raw) {
    if (raw == null) return [...defaults];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => CheckItem(
                id: e['id'].toString(),
                label: (e['label'] ?? e['title'] ?? '').toString(),
                doneOn: e['doneOn'] as String?,
              ))
          .where((e) => e.label.isNotEmpty)
          .toList();
    } catch (_) {
      return [...defaults];
    }
  }

  static String encode(List<CheckItem> items) => jsonEncode([
        for (final i in items) {'id': i.id, 'label': i.label, 'doneOn': i.doneOn}
      ]);
}
