import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/zolnit_survey.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:fl_clash/views/zolnit/motion.dart';
import 'package:fl_clash/views/zolnit/survey.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

class _SurveyAnalytics extends ChangeNotifier implements ZolnitPosthog {
  int? generation = 1;
  int acknowledgements = 0;
  final submissions = <(String, String?)>[];
  final firstResponse = Completer<bool>();

  @override
  int? captureGeneration({bool diagnostic = false}) => generation;

  @override
  Future<bool> acknowledgeSurvey(ZolnitSurveyOffer offer) async {
    acknowledgements++;
    return true;
  }

  @override
  Future<bool> recordSurvey(
    ZolnitSurveyOffer offer,
    String event,
    String id, {
    String? answer,
  }) async {
    if (event != 'survey sent') return true;
    submissions.add((id, answer));
    return submissions.length == 1 ? firstResponse.future : true;
  }

  void revoke() {
    generation = null;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _SurveyAnalytics analytics;
  final survey = ZolnitSurvey.parse(
    jsonEncode({
      'surveys': [
        {
          'id': '01a223b6-ae9c-0000-82f9-1064b6205c3b',
          'type': 'popover',
          'start_date': '2025-01-01T00:00:00Z',
          'questions': [
            {
              'id': '8a08853e-5e58-4ea0-aecf-599834b56e13',
              'type': 'single_choice',
              'question': 'What should improve?',
              'choices': ['Speed', 'Stability'],
            },
          ],
        },
      ],
    }),
    'usage-7d',
    DateTime.utc(2026),
  )!;

  Future<void> open(WidgetTester tester) async {
    analytics = _SurveyAnalytics();
    addTearDown(analytics.dispose);
    await tester.pumpWidget(
      TestApp(
        includeNavigatorKey: false,
        locale: const Locale('en'),
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => showZolnitDialog<void>(
              context,
              (_) => ZolnitSurveyDialog(
                analytics: analytics,
                offer: (survey: survey, lease: 'synthetic', generation: 1),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('survey retries the selected response without duplicate sends', (
    tester,
  ) async {
    await open(tester);
    final submit = find.widgetWithText(FilledButton, 'Submit');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.text('Speed'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(analytics.acknowledgements, 1);
    expect(analytics.submissions, hasLength(1));
    analytics.firstResponse.complete(false);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(analytics.submissions, [
      analytics.submissions.first,
      analytics.submissions.first,
    ]);
    expect(analytics.submissions.first.$2, 'Speed');
    expect(find.text('Thank you for your feedback.'), findsOneWidget);
  });

  testWidgets('revoking analytics closes the survey without submitting it', (
    tester,
  ) async {
    await open(tester);
    analytics.revoke();
    await tester.pumpAndSettle();
    expect(find.byType(ZolnitSurveyDialog), findsNothing);
    expect(analytics.submissions, isEmpty);
  });
}
