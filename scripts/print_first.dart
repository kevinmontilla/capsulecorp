import 'dart:io';
import 'dart:convert';

void main() {
  final file = File('exercises-dataset/data/exercises.json');
  final jsonString = file.readAsStringSync();
  final data = jsonDecode(jsonString) as List<dynamic>;
  print(jsonEncode(data.first));
}
