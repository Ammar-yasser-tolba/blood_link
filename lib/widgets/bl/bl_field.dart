import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/bl_colors.dart';
import '../../core/theme/bl_theme.dart';
import '../../l10n/app_strings.dart';

/// Labelled text field from the design system: small caps-ish label above a
/// rounded field. Sizes to content; supports obscure text with an eye toggle,
/// read-only tap fields (date/city pickers) and error text.
class BlTextField extends StatefulWidget {
  const BlTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.readOnly = false,
    this.onTap,
    this.maxLines = 1,
    this.errorText,
    this.suffixIcon,
    this.prefixIcon,
    this.enabled = true,
    this.textInputAction,
    this.autofillHints,
    this.initialValue,
    this.maxLength,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool readOnly;
  final VoidCallback? onTap;
  final int? maxLines;
  final String? errorText;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final bool enabled;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  /// Initial text — applied once when the field is created.
  final String? initialValue;
  final int? maxLength;

  @override
  State<BlTextField> createState() => _BlTextFieldState();
}

class _BlTextFieldState extends State<BlTextField> {
  bool _passwordVisible = false;

  @override
  void initState() {
    super.initState();
    final String? initial = widget.initialValue;
    if (initial != null && initial.isNotEmpty) {
      widget.controller.text = initial;
    }
  }

  bool get _obscured => widget.obscureText && !_passwordVisible;

  Widget? get _suffix {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!widget.obscureText) return null;
    return IconButton(
      icon: Icon(
        _passwordVisible ? Icons.visibility_off : Icons.visibility,
        size: 20,
        color: context.bl.hint,
      ),
      tooltip: _passwordVisible
          ? t(context, 'Hide password')
          : t(context, 'Show password'),
      onPressed: () => setState(() => _passwordVisible = !_passwordVisible),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String? label = widget.label;

    final Widget field = TextField(
      controller: widget.controller,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
      obscureText: _obscured,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      buildCounter: widget.maxLength == null
          ? null
          : (context,
                  {required currentLength,
                  required isFocused,
                  required maxLength}) =>
              null,
      minLines: widget.maxLines == null ? null : 1,
      expands: widget.maxLines == null,
      textAlignVertical: widget.maxLines == null
          ? TextAlignVertical.top
          : TextAlignVertical.center,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      style: tt.bodyLarge?.copyWith(color: c.ink),
      cursorColor: c.crimson,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: tt.bodyMedium?.copyWith(color: c.hint),
        prefixIcon: widget.prefixIcon,
        suffixIcon: _suffix,
        // Validator messages are English keys — run through t() so the
        // Arabic map translates them; unknown strings pass through.
        errorText: widget.errorText == null
            ? null
            : t(context, widget.errorText!),
        errorMaxLines: 3,
        isDense: widget.maxLines != null,
        contentPadding: widget.maxLines == null
            ? const EdgeInsets.all(14)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // expands:true needs BOUNDED height; inside an unbounded parent
        // (e.g. a scroll view) fall back to a fixed-height field instead
        // of crashing with "BoxConstraints forces an infinite height".
        final bool bounded = constraints.maxHeight.isFinite;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (label != null) ...<Widget>[
              Text(
                label.toUpperCase(),
                style: tt.labelMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
            ],
            // maxLines == null uses expands:true, which requires a bounded
            // height. A plain Column child would receive unbounded height and
            // throw "infinite size"; Expanded forwards the bounded constraint
            // the BlTextField itself received (e.g. a fixed-height SizedBox).
            if (widget.maxLines == null)
              bounded
                  ? Expanded(child: field)
                  : SizedBox(height: 120, child: field)
            else
              field,
          ],
        );
      },
    );
  }
}

/// Rounded search field with a leading search icon. Tapping it calls
/// [onTap]; when [controller] is given it becomes editable and reports
/// changes via [onChanged] / [onSubmitted]. [trailing] adds an optional
/// end widget (e.g. a filter button).
class BlSearchBar extends StatelessWidget {
  const BlSearchBar({
    super.key,
    this.hint,
    this.onTap,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.trailing,
    this.readOnly = false,
  });

  final String? hint;
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  /// When true the field is display-only even with a controller.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String hintText = hint ?? t(context, 'Search');
    // Editable when the caller wires typing callbacks even without a
    // controller — a bare TextField keeps its own state. Display-only
    // (tap-to-open) bars pass only onTap.
    final bool editable = !readOnly &&
        (controller != null || onChanged != null || onSubmitted != null);

    final Widget field = Row(
      children: <Widget>[
        Icon(Icons.search_rounded, size: 22, color: c.hint),
        const SizedBox(width: 10),
        Expanded(
          child: !editable
              ? Text(
                  hintText,
                  style: tt.bodyMedium?.copyWith(color: c.hint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : TextField(
                  controller: controller,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  readOnly: readOnly,
                  onTap: onTap,
                  textInputAction: TextInputAction.search,
                  textAlignVertical: TextAlignVertical.center,
                  style: tt.bodyMedium?.copyWith(color: c.ink),
                  cursorColor: c.crimson,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: hintText,
                    hintStyle: tt.bodyMedium?.copyWith(color: c.hint),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );

    return Material(
      color: c.field,
      borderRadius: BorderRadius.circular(BlTheme.radiusField),
      child: InkWell(
        borderRadius: BorderRadius.circular(BlTheme.radiusField),
        onTap: editable ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BlTheme.radiusField),
            border: Border.all(color: c.fieldBorder),
          ),
          child: field,
        ),
      ),
    );
  }
}

/// Labelled dropdown built on [PopupMenuButton] — always opens and commits
/// through [onChanged]. Items render [itemLabel].
class BlDropdownField<T> extends StatelessWidget {
  const BlDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    this.value,
    this.onChanged,
    this.itemLabel,
    this.leading,
  });

  final String label;
  final String hint;
  final List<T> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String Function(T item)? itemLabel;

  /// Optional widget rendered before the value text (e.g. a blood drop).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool hasValue = value != null;
    String labelOf(T item) => itemLabel?.call(item) ?? item.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: tt.labelMedium?.copyWith(
            color: c.ink,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        PopupMenuButton<T>(
          tooltip: '',
          enabled: items.isNotEmpty,
          initialValue: value,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 4),
          color: c.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BlTheme.radiusField),
            side: BorderSide(color: c.fieldBorder),
          ),
          onSelected: (T item) => onChanged?.call(item),
          itemBuilder: (context) => <PopupMenuItem<T>>[
            for (final T item in items)
              PopupMenuItem<T>(
                value: item,
                child: Text(
                  labelOf(item),
                  style: tt.bodyMedium?.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: c.field,
              borderRadius: BorderRadius.circular(BlTheme.radiusField),
              border: Border.all(color: c.fieldBorder),
            ),
            child: Row(
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  leading!,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    hasValue ? labelOf(value as T) : hint,
                    style: hasValue
                        ? tt.bodyMedium?.copyWith(color: c.ink)
                        : tt.bodyMedium?.copyWith(color: c.hint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded,
                    size: 22, color: c.hint),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Labelled tappable field with a trailing icon (date pickers, city select).
class BlPickerField extends StatelessWidget {
  const BlPickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.value,
    this.onTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool hasValue = value != null && value!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: tt.labelMedium?.copyWith(
            color: c.ink,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: c.field,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BlTheme.radiusField),
            side: BorderSide(color: c.fieldBorder),
          ),
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      hasValue ? value! : hint,
                      style: hasValue
                          ? tt.bodyMedium?.copyWith(color: c.ink)
                          : tt.bodyMedium?.copyWith(color: c.hint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, size: 18, color: c.hint),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
