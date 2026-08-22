import 'dart:io';
import 'dart:convert';

void main() {
  final file = File('exercises-dataset/data/exercises.json');
  final jsonString = file.readAsStringSync();
  final data = jsonDecode(jsonString) as List<dynamic>;
  final first = data.first as Map<String, dynamic>;
  print('Name: \${first['name']}');
  print('Keys: \${first.keys}');
  if (first.containsKey('instructions')) {
      print('Instructions: \${first['instructions']}');
  }
}
