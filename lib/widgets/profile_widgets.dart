import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/theme/bl_colors.dart';
import 'auth_widgets.dart';

/// Pale circular avatar with the red person outline from the profile design.
class ProfileAvatar extends StatelessWidget {
  final double size;

  /// Optional content replacing the default person outline, e.g. a blood icon
  /// used by the Basic Information step.
  final Widget? child;

  const ProfileAvatar({
    super.key,
    this.size = AppSizes.profileAvatarSize,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = BlColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.avatarFallback,
        shape: BoxShape.circle,
      ),
      child:
          child ??
          CustomPaint(
            size: Size.square(size * 0.348),
            painter: _PersonOutlinePainter(color: c.crimson),
          ),
    );
  }
}

/// Draws the open-shoulder person outline used in the avatar.
class _PersonOutlinePainter extends CustomPainter {
  final Color color;

  const _PersonOutlinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head.
    canvas.drawCircle(const Offset(12, 6.2), 5, paint);

    // Shoulders: a semicircle with open ends, as in the reference image.
    final shoulders = Path()
      ..addArc(
        Rect.fromCircle(center: const Offset(12, 22.4), radius: 9),
        math.pi,
        math.pi,
      );
    canvas.drawPath(shoulders, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PersonOutlinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Header used by the profile setup steps: title with an optional trailing
/// action, a subtitle and a hairline divider underneath.
class ProfileSetupHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const ProfileSetupHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePadding,
            AppSizes.profileHeaderTopPadding,
            AppSizes.pagePadding,
            AppSizes.profileHeaderBottomPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(title, style: AppTextStyles.screenTitle),
                  ),
                  if (actionLabel != null)
                    InkWell(
                      onTap: onAction,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 8,
                          top: 2,
                          bottom: 2,
                        ),
                        child: Text(
                          actionLabel!,
                          style: AppTextStyles.link,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(subtitle, style: AppTextStyles.body),
            ],
          ),
        ),
        Container(height: 1, color: AppColors.divider),
      ],
    );
  }
}

/// Shared page skeleton for the profile setup steps.
///
/// Both steps use the same top bar, header, avatar, section title and scrollable
/// form; only the fields and the bottom action differ.
class ProfileStepScaffold extends StatelessWidget {
  final String headerTitle;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String sectionTitle;
  final Widget? avatarChild;
  final List<Widget> formChildren;
  final Widget actionButton;

  /// Keeps [actionButton] pinned to the bottom of the safe area while the form
  /// scrolls above it. The default (`false`) keeps the button at the end of the
  /// scrolling content used by the first two profile steps.
  final bool pinActionToBottom;

  const ProfileStepScaffold({
    super.key,
    required this.headerTitle,
    required this.subtitle,
    required this.sectionTitle,
    required this.formChildren,
    required this.actionButton,
    this.actionLabel,
    this.onAction,
    this.avatarChild,
    this.pinActionToBottom = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Column(
            children: [
              const AuthTopBar(
                dividerHeight: 1,
                dividerColor: AppColors.divider,
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileSetupHeader(
                        title: headerTitle,
                        subtitle: subtitle,
                        actionLabel: actionLabel,
                        onAction: onAction,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.pagePadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(
                              height: AppSizes.profileAvatarTopGap,
                            ),
                            Center(child: ProfileAvatar(child: avatarChild)),
                            const SizedBox(
                              height: AppSizes.profileAvatarTitleGap,
                            ),
                            Text(
                              sectionTitle,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.sectionTitle,
                            ),
                            const SizedBox(
                              height: AppSizes.profileTitleFormGap,
                            ),
                            ...formChildren,
                            if (!pinActionToBottom) ...[
                              const SizedBox(
                                height: AppSizes.profileNextButtonGap,
                              ),
                              actionButton,
                            ],
                            const SizedBox(
                              height: AppSizes.profileBottomPadding,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (pinActionToBottom)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    0,
                    AppSizes.pagePadding,
                    AppSizes.profileBottomPadding,
                  ),
                  child: actionButton,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label + fixed-height multi-line text box, used by "About yourself".
class LabeledTextArea extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final double height;
  final double borderRadius;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  /// Optional style overrides; defaults keep the Basic Information design.
  final TextStyle? labelStyle;
  final TextStyle? hintStyle;
  final TextStyle? valueStyle;
  final Color? borderColor;
  final double? labelGap;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  const LabeledTextArea({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.height = AppSizes.profileAboutFieldHeight,
    this.borderRadius = AppSizes.profileFieldRadius,
    this.errorText,
    this.onChanged,
    this.labelStyle,
    this.hintStyle,
    this.valueStyle,
    this.borderColor,
    this.labelGap,
    this.textInputAction,
    this.autofillHints,
  });

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(borderRadius),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final normalBorder = borderColor ?? AppColors.fieldBorder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: labelStyle ?? AppTextStyles.fieldLabel),
        SizedBox(height: labelGap ?? AppSizes.profileLabelGap),
        SizedBox(
          height: height,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            expands: true,
            maxLines: null,
            minLines: null,
            textAlignVertical: TextAlignVertical.top,
            keyboardType: TextInputType.multiline,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            style: valueStyle ?? AppTextStyles.fieldValue,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: hintStyle ?? AppTextStyles.fieldHint,
              contentPadding: const EdgeInsets.all(14),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: _border(normalBorder),
              focusedBorder: _border(AppColors.primary),
              errorBorder: _border(AppColors.error),
              focusedErrorBorder: _border(AppColors.error),
              border: _border(normalBorder),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: AppTextStyles.errorText,
          ),
        ],
      ],
    );
  }
}

/// Label + bordered dropdown menu. The collapsed field follows the profile
/// design: 44px tall, 8px corners and a small filled triangle on the right.
class LabeledDropdownField<T extends Object> extends StatelessWidget {
  final String label;
  final String hint;
  final T? value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T> onChanged;
  final double height;
  final double borderRadius;

  /// Optional style/size overrides; defaults keep the profile design.
  final TextStyle? labelStyle;
  final TextStyle? hintStyle;
  final TextStyle? valueStyle;
  final Color? borderColor;
  final double? labelGap;
  final double? chevronSize;
  final Color? chevronColor;

  /// Extra padding around the collapsed field so its tap area can reach 48 px
  /// without changing the visible field height.
  final EdgeInsetsGeometry tapPadding;

  const LabeledDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.height = AppSizes.profileDropdownHeight,
    this.borderRadius = AppSizes.profileFieldRadius,
    this.labelStyle,
    this.hintStyle,
    this.valueStyle,
    this.borderColor,
    this.labelGap,
    this.chevronSize,
    this.chevronColor,
    this.tapPadding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: labelStyle ?? AppTextStyles.fieldLabel),
        SizedBox(height: labelGap ?? AppSizes.profileLabelGap),
        PopupMenuButton<T>(
          tooltip: '',
          enabled: items.isNotEmpty,
          initialValue: value,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 4),
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          onSelected: onChanged,
          itemBuilder: (context) {
            return [
              for (final item in items)
                PopupMenuItem<T>(
                  value: item,
                  height: 44,
                  child: Text(itemLabel(item), style: AppTextStyles.fieldValue),
                ),
            ];
          },
          child: Padding(
            padding: tapPadding,
            child: Container(
              width: double.infinity,
              height: height,
              padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(borderRadius),
                border: Border.all(color: borderColor ?? AppColors.fieldBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasValue ? itemLabel(value!) : hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hasValue
                          ? (valueStyle ?? AppTextStyles.fieldValue)
                          : (hintStyle ?? AppTextStyles.fieldHint),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: chevronSize ?? 24,
                    color: chevronColor ?? AppColors.iconMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tappable dashed upload area: a centered icon and label inside a rounded
/// rectangle. Used by the profile-photo step and reusable for other uploads.
class DashedUploadBox extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double height;
  final double borderRadius;
  final Color borderColor;
  final Color iconColor;
  final double iconSize;
  final double iconLabelGap;
  final double dashLength;
  final double dashGap;

  const DashedUploadBox({
    super.key,
    required this.label,
    this.icon = Icons.image_outlined,
    this.onTap,
    this.height = AppSizes.profileUploadBoxHeight,
    this.borderRadius = AppSizes.profileUploadBoxRadius,
    this.borderColor = AppColors.uploadBorder,
    this.iconColor = AppColors.profilePlaceholder,
    this.iconSize = AppSizes.profileUploadIconSize,
    this.iconLabelGap = AppSizes.profileUploadIconLabelGap,
    this.dashLength = AppSizes.profileUploadDashLength,
    this.dashGap = AppSizes.profileUploadDashGap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedRoundedBorderPainter(
            color: borderColor,
            borderRadius: borderRadius,
            dashLength: dashLength,
            gapLength: dashGap,
          ),
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: iconSize, color: iconColor),
                  SizedBox(height: iconLabelGap),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws a dashed rounded-rectangle outline that follows the corner curves.
class _DashedRoundedBorderPainter extends CustomPainter {
  final Color color;
  final double borderRadius;
  final double dashLength;
  final double gapLength;

  const _DashedRoundedBorderPainter({
    required this.color,
    required this.borderRadius,
    required this.dashLength,
    required this.gapLength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Inset by half the stroke so the outline is not clipped at the edges.
    final rect = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)));

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}
