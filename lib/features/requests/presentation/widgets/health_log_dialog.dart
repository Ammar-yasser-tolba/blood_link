import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/services/health_log_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_field.dart';

/// Optional post-donation health note (evolution T6): hemoglobin and/or
/// blood pressure the donor records after a fulfilled donation. All
/// fields are optional but at least one must be filled.
class HealthLogDialog extends StatefulWidget {
  const HealthLogDialog({super.key, required this.requestId, this.existing});

  final String requestId;
  final HealthLog? existing;

  static Future<bool?> show(BuildContext context,
      {required String requestId, HealthLog? existing}) {
    return showDialog<bool>(
      context: context,
      builder: (_) => HealthLogDialog(
        requestId: requestId,
        existing: existing,
      ),
    );
  }

  @override
  State<HealthLogDialog> createState() => _HealthLogDialogState();
}

class _HealthLogDialogState extends State<HealthLogDialog> {
  late final TextEditingController _hb = TextEditingController(
      text: widget.existing?.hemoglobin?.toString() ?? '');
  late final TextEditingController _sys = TextEditingController(
      text: widget.existing?.systolic?.toString() ?? '');
  late final TextEditingController _dia = TextEditingController(
      text: widget.existing?.diastolic?.toString() ?? '');
  bool _saving = false;
  String? _error;

  /// null = empty (field optional); a non-empty unparseable value must
  /// NOT silently become null — [_save] flags it as invalid instead.
  double? _num(TextEditingController c) {
    final String v = c.text.trim();
    if (v.isEmpty) return null;
    return double.tryParse(v.replaceAll(',', '.'));
  }

  bool _invalid(TextEditingController c) =>
      c.text.trim().isNotEmpty && _num(c) == null;

  Future<void> _save() async {
    if (_invalid(_hb) || _invalid(_sys) || _invalid(_dia)) {
      setState(() => _error = t(context, 'Enter a valid value'));
      return;
    }
    final double? hb = _num(_hb);
    final double? sysD = _num(_sys);
    final double? diaD = _num(_dia);
    if ((hb == null && sysD == null && diaD == null) ||
        (hb != null && (hb < 5 || hb > 25)) ||
        (sysD != null && (sysD < 50 || sysD > 260)) ||
        (diaD != null && (diaD < 30 || diaD > 160)) ||
        (sysD != null && diaD != null && diaD >= sysD)) {
      setState(() => _error = t(context, 'Enter a valid value'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final bool ok = await HealthLogService.log(
      requestId: widget.requestId,
      hemoglobin: hb,
      systolic: sysD?.round(),
      diastolic: diaD?.round(),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = t(context, 'Could not save. Try again.');
      });
    }
  }

  @override
  void dispose() {
    _hb.dispose();
    _sys.dispose();
    _dia.dispose();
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
        t(context, 'Log health values'),
        style: tt.titleMedium?.copyWith(
          color: c.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BlTextField(
            controller: _hb,
            label: t(context, 'Hemoglobin (g/dL)'),
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true),
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: BlTextField(
                  controller: _sys,
                  label: t(context, 'Systolic'),
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BlTextField(
                  controller: _dia,
                  label: t(context, 'Diastolic'),
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t(context, 'All fields optional — share only what you know.'),
            style: tt.bodySmall?.copyWith(color: c.hint),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: tt.bodySmall?.copyWith(color: c.crimson),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(t(context, 'Cancel')),
        ),
        BlButton(
          label: _saving ? t(context, 'Saving…') : t(context, 'Save'),
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
