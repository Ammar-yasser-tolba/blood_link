import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/widgets/bl/bl_button.dart';

/// Pre-donation readiness quiz (evolution T3).
///
/// Shown before "I can donate" pledges. Six yes/no-style questions; any
/// risk answer marks the result failed — the caller then blocks the
/// pledge with a respectful localized explanation pointing to a doctor.
/// A passed result is stored on the pledge document for the owner.
class DonationQuizDialog extends StatefulWidget {
  const DonationQuizDialog({super.key, this.age});

  /// Pre-answered from the profile when known (question 1).
  final int? age;

  /// Shows the quiz. Returns the answers map ({questionKey: optionKey})
  /// when the user submits, or null when dismissed.
  static Future<Map<String, String>?> show(
    BuildContext context, {
    int? age,
  }) {
    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DonationQuizDialog(age: age),
    );
  }

  /// True when every answered question is on the safe side.
  static bool isPassed(Map<String, String> answers) {
    for (final q in _DonationQuizDialogState._questions) {
      final String? a = answers[q.key];
      if (a == null) return false;
      if (_DonationQuizDialogState._riskOptions[q.key]
              ?.contains(a) ??
          false) {
        return false;
      }
    }
    return true;
  }

  @override
  State<DonationQuizDialog> createState() => _DonationQuizDialogState();
}

class _DonationQuizDialogState extends State<DonationQuizDialog> {
  /// questionKey -> chosen optionKey. optionKeys starting with 'risk'
  /// are the disqualifying answers.
  static const List<({String key, String question, List<String> options})>
      _questions = <
          ({String key, String question, List<String> options})>[
    (
      key: 'age18',
      question: 'Are you 18 years old or older?',
      options: <String>['yes', 'no'],
    ),
    (
      key: 'weight',
      question: 'Is your weight at least 50 kg?',
      options: <String>['yes', 'no'],
    ),
    (
      key: 'recentIllness',
      question:
          'Have you been ill or had a fever in the last two weeks?',
      options: <String>['no', 'yes'],
    ),
    (
      key: 'medication',
      question: 'Are you taking any medication right now?',
      options: <String>['no', 'yes'],
    ),
    (
      key: 'donated90',
      question: 'Did you donate blood in the last 90 days?',
      options: <String>['no', 'yes'],
    ),
    (
      key: 'pregnancy',
      question: 'Are you pregnant or breastfeeding?',
      options: <String>['no', 'yes', 'na'],
    ),
  ];

  /// Options that count as a risk answer per question.
  static const Map<String, Set<String>> _riskOptions =
      <String, Set<String>>{
    'age18': <String>{'no'},
    'weight': <String>{'no'},
    'recentIllness': <String>{'yes'},
    'medication': <String>{'yes'},
    'donated90': <String>{'yes'},
    'pregnancy': <String>{'yes'},
  };

  final Map<String, String> _answers = <String, String>{};

  @override
  void initState() {
    super.initState();
    // Age is known from the profile — pre-answer it when possible.
    final int? age = widget.age;
    if (age != null) {
      _answers['age18'] = age >= 18 ? 'yes' : 'no';
    }
  }

  bool get _complete =>
      _questions.every((q) => _answers.containsKey(q.key));

  /// True when every answered question is on the safe side.
  bool get passed => DonationQuizDialog.isPassed(_answers);

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                t(context, 'Before you donate'),
                style: tt.titleMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t(context,
                    'Answer a few quick questions to confirm you can donate safely.'),
                style: tt.bodySmall?.copyWith(color: c.hint),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final q in _questions) ...<Widget>[
                        Text(
                          t(context, q.question),
                          style: tt.bodyMedium?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final String opt in q.options)
                              _QuizOption(
                                label: _optionLabel(context, q.key, opt),
                                selected: _answers[q.key] == opt,
                                onTap: () => setState(
                                    () => _answers[q.key] = opt),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              BlButton(
                label: t(context, 'Continue'),
                expanded: true,
                height: 48,
                onPressed: _complete
                    ? () => Navigator.of(context).pop(_answers)
                    : null,
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t(context, 'Cancel')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _optionLabel(BuildContext context, String q, String opt) {
    switch ('$q:$opt') {
      case 'age18:yes':
        return t(context, 'Yes');
      case 'age18:no':
        return t(context, 'No');
      case 'weight:yes':
        return t(context, 'Yes');
      case 'weight:no':
        return t(context, 'No, under 50 kg');
      case 'recentIllness:no':
        return t(context, 'No');
      case 'recentIllness:yes':
        return t(context, 'Yes');
      case 'medication:no':
        return t(context, 'No');
      case 'medication:yes':
        return t(context, 'Yes');
      case 'donated90:no':
        return t(context, 'No');
      case 'donated90:yes':
        return t(context, 'Yes');
      case 'pregnancy:no':
        return t(context, 'No');
      case 'pregnancy:yes':
        return t(context, 'Yes');
      case 'pregnancy:na':
        return t(context, 'Not applicable');
      default:
        return opt;
    }
  }
}

class _QuizOption extends StatelessWidget {
  const _QuizOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.field,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? c.crimson : c.fieldBorder,
            ),
          ),
          child: Text(
            label,
            style: tt.labelMedium?.copyWith(
              color: selected ? c.crimson : c.inkMuted,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
