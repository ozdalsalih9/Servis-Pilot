import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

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
  try {
    final tempDir = await getTemporaryDirectory();
    final safeName = fileName.trim().isEmpty ? 'attachment.bin' : fileName;
    final targetFile =
        File('${tempDir.path}${Platform.pathSeparator}$safeName');
    await targetFile.writeAsBytes(bytes, flush: true);

    final result = await OpenFilex.open(targetFile.path);
    if (result.type == ResultType.done) {
      return const LocalFileOpenResult(
        success: true,
        message: 'Dosya acildi.',
      );
    }

    return LocalFileOpenResult(
      success: false,
      message: result.message.isEmpty ? 'Dosya acilamadi.' : result.message,
    );
  } catch (_) {
    return const LocalFileOpenResult(
      success: false,
      message: 'Dosya acilirken hata olustu.',
    );
  }
}
