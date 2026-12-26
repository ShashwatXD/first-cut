class ToolCall {
  const ToolCall({
    required this.id,
    required this.name,
    required this.arguments,
  });

  ToolCall.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      arguments = json['arguments'] as Map<String, dynamic>;

  final String id;
  final String name;
  final Map<String, dynamic> arguments;

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'arguments': arguments,
  };

  Map<String, Object> toResultJson(String result) => {
    'type': 'function_result',
    'name': name,
    'call_id': id,
    'result': [
      {'type': 'text', 'text': result},
    ],
  };
}

class ToolCallException implements Exception {
  const ToolCallException(this.reason);

  final String reason;

  @override
  String toString() => 'ToolCallException($reason)';
}
