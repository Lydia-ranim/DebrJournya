import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a file to the phone's share sheet (WhatsApp, e-mail, Files…).
abstract interface class FileSharer {
  Future<void> sharePdf(Uint8List bytes, String fileName);
}

class SystemFileSharer implements FileSharer {
  const SystemFileSharer();

  @override
  Future<void> sharePdf(Uint8List bytes, String fileName) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName),
        ],
        fileNameOverrides: [fileName],
      ),
    );
  }
}

final fileSharerProvider = Provider<FileSharer>(
  (ref) => const SystemFileSharer(),
);
