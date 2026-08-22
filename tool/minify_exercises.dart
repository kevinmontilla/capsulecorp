import 'dart:convert';
import 'dart:io';

void main() async {
  final inputPath = r'C:\Users\admin\AppData\Local\Temp\exercises-dataset\data\exercises.json';
  final outputPath = 'lib/data/datasets/exercises_es.json';
  
  final file = File(inputPath);
  if (!await file.exists()) {
    print("Input not found");
    return;
  }
  
  final content = await file.readAsString();
  final List<dynamic> jsonList = jsonDecode(content);
  
  final List<Map<String, dynamic>> outputList = [];
  
  for (var item in jsonList) {
     // Translate simple target names
     String target = item['target'] ?? '';
     String esTarget = target;
     if (target == 'abs') esTarget = 'Abdomen';
     if (target == 'lats') esTarget = 'Espalda';
     if (target == 'upper back') esTarget = 'Espalda Alta';
     if (target == 'lower back') esTarget = 'Espalda Baja';
     if (target == 'biceps') esTarget = 'Bíceps';
     if (target == 'triceps') esTarget = 'Tríceps';
     if (target == 'chest') esTarget = 'Pecho';
     if (target == 'glutes') esTarget = 'Glúteos';
     if (target == 'hamstrings') esTarget = 'Isquiotibiales';
     if (target == 'quads') esTarget = 'Cuádriceps';
     if (target == 'calves') esTarget = 'Pantorrillas';
     if (target == 'shoulders') esTarget = 'Hombros';
     if (target == 'cardiovascular system') esTarget = 'Cardio';

     String esInst = '';
     if (item['instructions'] != null && item['instructions']['es'] != null) {
       esInst = item['instructions']['es'];
     }
     
     outputList.add({
       'id': item['id'],
       'name': item['name'], // Original name (will use this if not translated)
       'target': esTarget,
       'equipment': item['equipment'] ?? 'body weight',
       'instructions': esInst,
       'gifUrl': 'https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/${item['gif_url']}'
     });
  }
  
  final outputDir = Directory('lib/data/datasets');
  if (!await outputDir.exists()) {
    await outputDir.create(recursive: true);
  }
  
  await File(outputPath).writeAsString(jsonEncode(outputList));
  print("Processed ${outputList.length} exercises into $outputPath");
}
