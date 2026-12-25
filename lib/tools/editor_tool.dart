import '../models/models.dart';

class EditorTool {
  const EditorTool({
    required this.name,
    required this.description,
    required this.parameters,
    required this.run,
  });

  final String name;
  final String description;
  final Map<String, Object> parameters;
  final Timeline Function(Timeline timeline, Map<String, dynamic> arguments)
  run;

  Map<String, Object> toJson() => {
    'type': 'function',
    'name': name,
    'description': description,
    'parameters': parameters,
  };
}
