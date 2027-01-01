import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/api/api_client.dart';
import 'package:hr_app/core/auth/auth_controller.dart';
import 'package:hr_app/features/leave/leave_models.dart';
import 'package:hr_app/features/leave/leave_repository.dart';

import 'support/fakes.dart';

/// Captures the multipart form the repository sends.
class _CaptureAdapter implements HttpClientAdapter {
  FormData? form;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    form = options.data as FormData?;
    return ResponseBody.fromString(
      '{"isSuccess":true,"result":{"id":14},"message":"Leave created successfully"}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('uploads picked bytes when there is no file path (web)', () async {
    final adapter = _CaptureAdapter();
    final store = MemoryTokenStore();
    final api = ApiClient(
      tokenStore: store,
      auth: AuthController(store),
      dio: Dio(BaseOptions(validateStatus: (_) => true))
        ..httpClientAdapter = adapter,
    );

    await LeaveRepository(api).createLeave(
      employeeId: 9,
      leaveTypeId: 1,
      startDate: DateTime(2027, 2, 1),
      endDate: DateTime(2027, 2, 1),
      isHalfDay: false,
      note: 'sick',
      attachmentBytes: const [0x25, 0x50, 0x44, 0x46],
      attachmentName: 'note.pdf',
    );

    final form = adapter.form!;
    expect(Map.fromEntries(form.fields), containsPair('LeavesTypeId', '1'));
    final file = form.files.single;
    expect(file.key, 'Attachment');
    expect(file.value.filename, 'note.pdf');
    expect(file.value.length, 4);
  });

  test('attachment limits mirror the API\'s AttachmentRules', () {
    expect(maxAttachmentBytes, 5 * 1024 * 1024);
    expect(allowedAttachmentExtensions, [
      'pdf',
      'jpg',
      'jpeg',
      'png',
      'doc',
      'docx',
    ]);
  });
}
