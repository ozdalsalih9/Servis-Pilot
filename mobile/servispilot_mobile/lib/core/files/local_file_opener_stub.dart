class LocalFileOpenResult {
  const LocalFileOpenResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}

Future<LocalFileOpenResult> openLocalFile({
  required List<int> bytes,
  required String fileName,
}) async {
  return const LocalFileOpenResult(
    success: false,
    message: 'Bu platformda dosya onizleme henuz desteklenmiyor.',
  );
}
