import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

typedef SaveKmsImage = Future<bool> Function(Uint8List png);

final saveKmsImageProvider = Provider<SaveKmsImage>(
  (ref) => (png) async {
    // Keep identifying details out of filenames.
    final name = 'KMS-${DateTime.now().microsecondsSinceEpoch}.png';
    // On Android path_provider exposes the app-specific Downloads folder.
    final directory = await getDownloadsDirectory();
    if (directory == null) throw const FileSystemException();
    await directory.create(recursive: true);
    await File(path.join(directory.path, name)).writeAsBytes(png, flush: true);
    return true;
  },
);
