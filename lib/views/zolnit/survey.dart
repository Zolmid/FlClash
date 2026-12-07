import 'dart:async';

import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/common/posthog_sdk.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

class ZolnitSurveyDialog extends StatefulWidget {
  const ZolnitSurveyDialog({
    super.key,
    required this.analytics,
    required this.offer,
  });

  final ZolnitPosthog analytics;
  final ZolnitSurveyOffer offer;

  @override
  State<ZolnitSurveyDialog> createState() => _ZolnitSurveyDialogState();
}

class _ZolnitSurveyDialogState extends State<ZolnitSurveyDialog> {
  final _submissionId = newPosthogUuid();
  final _shownId = newPosthogUuid();
  Future<bool>? _acknowledgement;
  String? _answer;
  bool _pending = false;
  bool _completed = false;
  bool _failed = false;
  bool get _current =>
      widget.analytics.captureGeneration() == widget.offer.generation;

  @override
  void initState() {
    super.initState();
    widget.analytics.addListener(_onConsent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _current) unawaited(_acknowledge());
    });
  }

  void _onConsent() {
    if (mounted && !_current && ModalRoute.of(context)?.isCurrent == true) {
      zolnitCloseDialog<void>(context);
    }
  }

  Future<bool> _acknowledge() => _acknowledgement ??= _recordShown();

  Future<bool> _recordShown() async {
    if (!await widget.analytics.acknowledgeSurvey(widget.offer)) {
      _acknowledgement = null;
      return false;
    }
    unawaited(
      widget.analytics.recordSurvey(widget.offer, 'survey shown', _shownId),
    );
    return true;
  }

  Future<void> _submit() async {
    final answer = _answer;
    if (_pending || _completed || !_current || answer == null) return;
    setState(() {
      _pending = true;
      _failed = false;
    });
    final shown = await _acknowledge();
    final sent =
        shown &&
        mounted &&
        _current &&
        await widget.analytics.recordSurvey(
          widget.offer,
          'survey sent',
          _submissionId,
          answer: answer,
        );
    if (!mounted || !_current) return;
    setState(() {
      _pending = false;
      _failed = !sent;
      _completed = sent;
    });
  }

  @override
  void dispose() {
    widget.analytics.removeListener(_onConsent);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final survey = widget.offer.survey;
    return PopScope(
      canPop: !_pending,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_completed && !_failed && _current) {
          unawaited(
            widget.analytics.recordSurvey(
              widget.offer,
              'survey dismissed',
              newPosthogUuid(),
            ),
          );
        }
      },
      child: AlertDialog(
        title: Text(text.zolnitSurveyFeedback),
        scrollable: true,
        content: _completed
            ? Text(text.zolnitSurveyThanks)
            : RadioGroup<String>(
                groupValue: _answer,
                onChanged: (answer) {
                  if (!_pending && !_failed) setState(() => _answer = answer);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(survey.question),
                    for (final choice in survey.choices)
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        enabled: !_pending && !_failed,
                        title: Text(choice),
                        value: choice,
                      ),
                    if (_failed) Text(text.zolnitFailure),
                  ],
                ),
              ),
        actions: [
          TextButton(
            onPressed: _pending ? null : () => zolnitCloseDialog<void>(context),
            child: Text(_completed ? text.close : text.cancel),
          ),
          if (!_completed)
            FilledButton(
              onPressed: _pending || _answer == null ? null : _submit,
              child: Text(_failed ? text.retry : text.submit),
            ),
        ],
      ),
    );
  }
}
