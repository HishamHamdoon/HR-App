import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Hands a file to the platform: the share sheet on Android/iOS (from which the user can
/// open it in a viewer, save or send it), and a download in a browser that cannot share
/// files. Nothing is written to app storage, so no storage permission is needed.
Future<void> shareFile(
  Uint8List bytes, {
  required String name,
  required String mimeType,
  String? subject,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType, name: name)],
      fileNameOverrides: [name],
      subject: subject,
      downloadFallbackEnabled: true,
    ),
  );
}

/// Shares plain text (e.g. a payslip summary) through the platform share sheet.
Future<void> shareText(String text, {String? subject}) async {
  await SharePlus.instance.share(ShareParams(text: text, subject: subject));
}
