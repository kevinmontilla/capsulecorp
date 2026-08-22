import 'dart:io';
import 'dart:convert';

void main() {
  final file = File('exercises-dataset/data/exercises.json');
  final jsonString = file.readAsStringSync();
  final data = jsonDecode(jsonString) as List<dynamic>;
  
  final cleanData = data.map((e) {
    final map = e as Map<String, dynamic>;
    final id = map["id"] ?? "";
    
    String getName() {
        if (map["name"] is Map) return map["name"]["es"] ?? map["name"]["en"] ?? "Desconocido";
        return map["name"]?.toString() ?? "Desconocido";
    }
    
    String getLocalized(String key) {
        if (map[key] is Map) return map[key]["es"] ?? map[key]["en"] ?? "";
        return map[key]?.toString() ?? "";
    }

    String getInstructions() {
        if (map["instruction_steps"] is Map && map["instruction_steps"]["es"] is List) {
            return (map["instruction_steps"]["es"] as List).join('\\n');
        }
        if (map["instructions"] is Map) {
            return map["instructions"]["es"]?.toString() ?? map["instructions"]["en"]?.toString() ?? "";
        }
        return map["instructions"]?.toString() ?? "";
    }
    
    return {
      "id": id,
      "name": getName(),
      "bodyPart": getLocalized("bodyPart") == "" ? (map["body_part"]?.toString() ?? "") : getLocalized("bodyPart"),
      "equipment": getLocalized("equipment") == "" ? (map["equipment"]?.toString() ?? "") : getLocalized("equipment"),
      "target": getLocalized("target") == "" ? (map["target"]?.toString() ?? "") : getLocalized("target"),
      "gifUrl": "https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/master/" + (map["gif_url"]?.toString() ?? ""),
      "instructions": getInstructions(),
    };
  }).toList();
  
  final outputFile = File('assets/data/exercises_es.json');
  outputFile.createSync(recursive: true);
  outputFile.writeAsStringSync(jsonEncode(cleanData));
  
  print('Processed \${cleanData.length} exercises.');
  print('First item: \${cleanData.first}');
}
