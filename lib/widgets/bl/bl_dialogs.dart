import 'package:flutter/material.dart';

import '../../core/theme/bl_colors.dart';
import '../../l10n/app_strings.dart';

/// Themed confirmation dialog: title, message, cancel + confirm actions.
/// Returns true when confirmed, false/null otherwise.
Future<bool> showBlConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => BlConfirmDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ),
  );
  return result ?? false;
}

class BlConfirmDialog extends StatelessWidget {
  const BlConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.destructive = false,
  });

  final String title;
  final String message;
  final String? confirmLabel;
  final String? cancelLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(title, style: tt.titleMedium?.copyWith(color: c.ink)),
      content: Text(message, style: tt.bodyMedium?.copyWith(color: c.inkMuted)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            cancelLabel ?? t(context, 'Cancel'),
            style: TextStyle(color: c.inkMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            confirmLabel ?? t(context, 'Confirm'),
            style: TextStyle(
              color: destructive ? c.danger : c.crimson,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Single-field input dialog (rename, reason, etc.). Returns the entered
/// text, or null when cancelled.
Future<String?> showBlInputDialog(
  BuildContext context, {
  required String title,
  String? hint,
  String? initialValue,
  String? confirmLabel,
  bool obscureText = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _BlInputDialog(
      title: title,
      hint: hint,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
      obscureText: obscureText,
    ),
  );
}

class _BlInputDialog extends StatefulWidget {
  const _BlInputDialog({
    required this.title,
    this.hint,
    this.initialValue,
    this.confirmLabel,
    this.obscureText = false,
  });

  final String title;
  final String? hint;
  final String? initialValue;
  final String? confirmLabel;
  final bool obscureText;

  @override
  State<_BlInputDialog> createState() => _BlInputDialogState();
}

class _BlInputDialogState extends State<_BlInputDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(widget.title, style: tt.titleMedium?.copyWith(color: c.ink)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: widget.obscureText,
        style: tt.bodyMedium?.copyWith(color: c.ink),
        cursorColor: c.crimson,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            t(context, 'Cancel'),
            style: TextStyle(color: c.inkMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(
            widget.confirmLabel ?? t(context, 'Confirm'),
            style: TextStyle(color: c.crimson, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Themed informational alert (single OK action).
Future<void> showBlAlertDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        title,
        style: Theme.of(dialogContext)
            .textTheme
            .titleMedium
            ?.copyWith(color: context.bl.ink),
      ),
      content: Text(
        message,
        style: Theme.of(dialogContext)
            .textTheme
            .bodyMedium
            ?.copyWith(color: context.bl.inkMuted),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            confirmLabel ?? t(dialogContext, 'OK'),
            style: TextStyle(color: context.bl.crimson),
          ),
        ),
      ],
    ),
  );
}
