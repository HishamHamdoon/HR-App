import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/api/api_client.dart';
import 'package:hr_app/core/api/api_envelope.dart';
import 'package:hr_app/core/auth/auth_controller.dart';
import 'package:hr_app/features/leave/leave_details_screen.dart';
import 'package:hr_app/features/leave/leave_models.dart';
import 'package:hr_app/features/leave/leave_providers.dart';
import 'package:hr_app/l10n/app_localizations.dart';

import 'support/fakes.dart';

/// Shape of `GET /api/Leaves/14` from the running API (ViewLeaveDto).
Map<String, dynamic> _leaveJson({
  String? filePath,
  String status = 'PENDING',
}) => {
  'id': 14,
  'startDate': '2027-02-01T00:00:00',
  'endDate': '2027-02-02T00:00:00',
  'status': status,
  'createdAt': '2027-01-01T11:25:53.1233401',
  'updatedAt': null,
  'isModified': false,
  'employeeName': 'IT department Employee 1',
  'managerName': 'Hytham Adam',
  'leaveName': 'sick leave',
  'note': 'mobile test',
  'isHalfDay': false,
  'decidedAt': status == 'PENDING' ? null : '2027-01-02T09:00:00',
  'decisionNote': status == 'REJECTED' ? 'Overlaps a release' : null,
  'filePath': filePath,
};

Widget _app(LeaveRequest leave) => ProviderScope(
  overrides: [leaveDetailsProvider(14).overrideWith((ref) async => leave)],
  child: const MaterialApp(
    localizationsDelegates: [
      AppL10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppL10n.supportedLocales,
    home: LeaveDetailsScreen(leaveId: 14),
  ),
);

/// Serves a fixed file body with the given status and content type.
class _FileAdapter implements HttpClientAdapter {
  _FileAdapter(this.status, {this.contentType = 'application/pdf'});

  final int status;
  final String contentType;
  String? lastPath;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastPath = options.path;
    return ResponseBody.fromBytes(
      [0x25, 0x50, 0x44, 0x46],
      status,
      headers: {
        Headers.contentTypeHeader: [contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _client(_FileAdapter adapter) {
  final store = MemoryTokenStore();
  final dio = Dio(BaseOptions(validateStatus: (_) => true))
    ..httpClientAdapter = adapter;
  return ApiClient(tokenStore: store, auth: AuthController(store), dio: dio);
}

void main() {
  group('LeaveRequest details fields', () {
    test('decodes the fields the details screen shows', () {
      final l = LeaveRequest.fromJson(
        _leaveJson(filePath: '/uploads/leaves/14-1f9f.pdf', status: 'approved'),
      );
      expect(l.status, 'APPROVED');
      expect(l.employeeName, 'IT department Employee 1');
      expect(l.createdAt, DateTime(2027, 1, 1, 11, 25, 53, 123, 340));
      expect(l.decidedAt, DateTime(2027, 1, 2, 9));
      expect(l.hasAttachment, isTrue);
      expect(l.attachmentFileName, '14-1f9f.pdf');
    });

    test('attachment name falls back when the path is unusual', () {
      expect(
        LeaveRequest.fromJson(
          _leaveJson(filePath: r'uploads\leaves\7-a.png'),
        ).attachmentFileName,
        '7-a.png',
      );
      expect(
        LeaveRequest.fromJson(
          _leaveJson(filePath: '/uploads/leaves/'),
        ).attachmentFileName,
        'attachment-14',
      );
      expect(LeaveRequest.fromJson(_leaveJson()).hasAttachment, isFalse);
    });
  });

  group('LeaveDetailsScreen', () {
    testWidgets('shows the request with its attachment action', (tester) async {
      await tester.pumpWidget(
        _app(
          LeaveRequest.fromJson(
            _leaveJson(filePath: '/uploads/leaves/14-x.pdf'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Leave details'), findsOneWidget);
      expect(find.text('sick leave'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Feb 1, 2027 – Feb 2, 2027'), findsOneWidget);
      expect(find.text('2 day(s)'), findsOneWidget);
      expect(find.text('Hytham Adam'), findsOneWidget);
      expect(find.text('mobile test'), findsOneWidget);
      expect(find.text('View attachment'), findsOneWidget);
      // No decision yet.
      expect(find.text('Decision note'), findsNothing);
    });

    testWidgets('shows the decision and says when there is no attachment', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(LeaveRequest.fromJson(_leaveJson(status: 'REJECTED'))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rejected'), findsOneWidget);
      expect(find.text('Overlaps a release'), findsOneWidget);
      expect(find.text('No attachment.'), findsOneWidget);
      expect(find.text('View attachment'), findsNothing);
    });

    testWidgets('error state offers retry', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leaveDetailsProvider(14).overrideWith(
              (ref) async => throw const ApiException(
                'You are not authorized to view this leave.',
                statusCode: 403,
              ),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppL10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppL10n.supportedLocales,
            home: LeaveDetailsScreen(leaveId: 14),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('You are not authorized to view this leave.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('ApiClient.download', () {
    test('returns the bytes and bare content type', () async {
      final adapter = _FileAdapter(
        200,
        contentType: 'application/pdf; charset=x',
      );
      final file = await _client(adapter).download('/api/Leaves/14/attachment');
      expect(adapter.lastPath, '/api/Leaves/14/attachment');
      expect(file.bytes, Uint8List.fromList([0x25, 0x50, 0x44, 0x46]));
      expect(file.contentType, 'application/pdf');
      expect(file.isImage, isFalse);
    });

    test(
      'keeps the HTTP status on failure so 403 and 404 can be told apart',
      () async {
        await expectLater(
          _client(_FileAdapter(403)).download('/x'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 403),
          ),
        );
        await expectLater(
          _client(_FileAdapter(404)).download('/x'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 404),
          ),
        );
      },
    );
  });
}
