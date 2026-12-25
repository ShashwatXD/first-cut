class TokenUsage {
  const TokenUsage({this.input = 0, this.output = 0});

  TokenUsage.fromJson(Map<String, dynamic> json)
    : input = json['total_input_tokens'] as int? ?? 0,
      output =
          (json['total_output_tokens'] as int? ?? 0) +
          (json['total_thought_tokens'] as int? ?? 0);

  final int input;
  final int output;

  int get total => input + output;

  TokenUsage operator +(TokenUsage other) =>
      TokenUsage(input: input + other.input, output: output + other.output);
}
