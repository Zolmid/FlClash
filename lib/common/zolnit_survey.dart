import 'dart:convert';

const _surveyIds = {
  'renewal-cancelled': '01a223b0-691c-0000-dade-6453ffe3c25e',
  'access-expired': '01a223b5-b9e1-0000-9240-9ffceeb687bb',
  'trial-expired': '01a223b5-b9e1-0000-9240-9ffceeb687bb',
  'usage-7d': '01a223b6-ae9c-0000-82f9-1064b6205c3b',
};

class ZolnitSurvey {
  const ZolnitSurvey._({
    required this.id,
    required this.moment,
    required this.questionId,
    required this.question,
    required this.choices,
    required this.iteration,
  });

  final String id;
  final String moment;
  final String questionId;
  final String question;
  final List<String> choices;
  final int? iteration;

  static ZolnitSurvey? parse(String body, String moment, DateTime now) {
    final id = _surveyIds[moment];
    if (id == null) return null;
    final payload = jsonDecode(body);
    if (payload case {'surveys': final List surveys}) {
      final matching = surveys.where(
        (survey) => survey is Map && survey['id'] == id,
      );
      if (matching.length != 1) return null;
      final survey = matching.single;
      if (survey case {
        'type': 'popover',
        'start_date': final String start,
        'questions': [
          {
            'id': final String questionId,
            'type': 'single_choice',
            'question': final String question,
            'choices': final List choices,
          },
        ],
      }) {
        final from = DateTime.tryParse(start);
        final end = survey['end_date'];
        final until = end is String ? DateTime.tryParse(end) : null;
        if (from == null ||
            from.isAfter(now) ||
            (end != null && (until == null || !until.isAfter(now))) ||
            !RegExp(
              r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
            ).hasMatch(questionId) ||
            question.trim().isEmpty ||
            question.length > 320 ||
            choices.length < 2 ||
            choices.length > 8 ||
            choices.any(
              (choice) =>
                  choice is! String ||
                  choice.trim().isEmpty ||
                  choice.length > 100,
            ) ||
            choices.toSet().length != choices.length) {
          return null;
        }
        final iteration = survey['current_iteration'];
        return ZolnitSurvey._(
          id: id,
          moment: moment,
          questionId: questionId,
          question: question,
          choices: List.unmodifiable(choices.cast<String>()),
          iteration: iteration is int && iteration > 0 ? iteration : null,
        );
      }
    }
    return null;
  }
}
