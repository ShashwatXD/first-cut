enum ExportFailure {
  noSpace('no_space'),
  unsupported('unsupported'),
  failed('failed');

  const ExportFailure(this.code);

  final String code;

  static ExportFailure fromCode(String code) => values.firstWhere(
    (failure) => failure.code == code,
    orElse: () => failed,
  );
}

class ExportException implements Exception {
  const ExportException(this.failure);

  final ExportFailure failure;

  @override
  String toString() => 'ExportException(${failure.name})';
}
