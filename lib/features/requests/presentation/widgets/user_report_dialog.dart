import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../chat/data/services/chat_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_field.dart';

/// Report dialog (evolution T7): pick a reason + optional details, stored
/// in the `reports` collection for review. Returns true when submitted.
class UserReportDialog extends StatefulWidget {
  const UserReportDialog({
    super.key,
    required this.reportedId,
    this.reportedName,
    this.conversationId,
    this.requestId,
  });

  final String reportedId;
  final String? reportedName;
  final String? conversationId;

  /// When set the report targets a request (Post Details) instead of a
  /// user conversation; stored on the reports doc for moderation.
  final String? requestId;

  static Future<bool?> show(
    BuildContext context, {
    required String reportedId,
    String? reportedName,
    String? conversationId,
    String? requestId,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => UserReportDialog(
        reportedId: reportedId,
        reportedName: reportedName,
        conversationId: conversationId,
        requestId: requestId,
      ),
    );
  }

  @override
  State<UserReportDialog> createState() => _UserReportDialogState();
}

class _UserReportDialogState extends State<UserReportDialog> {
  static const List<String> _reasons = <String>[
    'spam',
    'harassment',
    'inappropriate',
    'impersonation',
    'other',
  ];

  String _reason = 'spam';
  bool _sending = false;
  final TextEditingController _details = TextEditingController();

  String _reasonLabel(BuildContext context, String key) => switch (key) {
        'spam' => t(context, 'Spam'),
        'harassment' => t(context, 'Harassment'),
        'inappropriate' => t(context, 'Inappropriate content'),
        'impersonation' => t(context, 'Impersonation'),
        _ => t(context, 'Something else'),
      };

  Future<void> _submit() async {
    if (_sending) return;
    setState(() => _sending = true);
    final bool ok = await ChatService.reportUser(
      reportedId: widget.reportedId,
      reportedName: widget.reportedName,
      conversationId: widget.conversationId,
      reason: _reason,
      details: _details.text.trim().isEmpty ? null : _details.text.trim(),
      requestId: widget.requestId,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context, 'Could not send the report. Try again.')),
      ));
    }
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      ),
      title: Text(
        t(context,
            widget.requestId != null ? 'Report this request' : 'Report user'),
        style: tt.titleMedium?.copyWith(
          color: c.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (String? v) {
                if (v != null) setState(() => _reason = v);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final String r in _reasons)
                    RadioListTile<String>(
                      value: r,
                      title: Text(
                        _reasonLabel(context, r),
                        style: tt.bodyMedium?.copyWith(color: c.ink),
                      ),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: c.crimson,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            BlTextField(
              controller: _details,
              label: t(context, 'Details (optional)'),
              maxLines: 3,
              // Bound the free-text so a report can't balloon a doc.
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(2000),
              ],
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          child: Text(t(context, 'Cancel')),
        ),
        BlButton(
          label: _sending ? t(context, 'Sending…') : t(context, 'Send report'),
          onPressed: _sending ? null : _submit,
        ),
      ],
    );
  }
}
