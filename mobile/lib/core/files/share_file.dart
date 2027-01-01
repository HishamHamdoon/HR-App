import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// How [shareText] delivered the text.
enum ShareOutcome {
  /// Handed to the platform share sheet.
  shared,

  /// Sharing isn't available here (e.g. a desktop browser without the Web Share API), so
  /// the text was copied to the clipboard instead. Tell the user.
  copied,
}

/// Hands a file to the platform: the share sheet on Android/iOS (from which the user can
/// open it in a viewer, save or send it), and a download in a browser that cannot share
/// files. Nothing is written to app storage, so no storage permission is needed.
///
/// Throws if the platform can do neither; callers show a message.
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

/// Shares plain text (e.g. a payslip summary) through the platform share sheet, falling
/// back to the clipboard where there is none.
///
/// share_plus's own web fallback opens a `mailto:` link and throws when that can't launch,
/// which made the share button silently do nothing in a desktop browser.
Future<ShareOutcome> shareText(String text, {String? subject}) async {
  try {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject, mailToFallbackEnabled: false),
    );
    return ShareOutcome.shared;
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    return ShareOutcome.copied;
  }
}
