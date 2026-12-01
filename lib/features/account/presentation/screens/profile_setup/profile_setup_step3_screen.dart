import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/bl_colors.dart';
import '../../../../../core/theme/bl_theme.dart';
import '../../../../../l10n/app_strings.dart';
import '../../../../auth/presentation/models/user_model.dart';
import '../../../../../core/navigation/app_navigator.dart';
import '../../../../auth/presentation/providers/user_provider.dart';
import '../../../../auth/data/services/avatar_service.dart';
import '../../../../auth/data/services/user_service.dart';
import '../../../../../core/widgets/bl/bl_button.dart';
import '../../widgets/user_avatar.dart';
import '../../../../community/presentation/screens/home/home_screen.dart';
import 'widgets/profile_setup_page.dart';

class ProfileSetupStep3Screen extends StatefulWidget {
  const ProfileSetupStep3Screen({super.key, this.isEdit = false});

  /// True when opened from More's edit pencil: finishing pops back through
  /// the setup screens to the caller instead of resetting to Home.
  final bool isEdit;

  @override
  State<ProfileSetupStep3Screen> createState() =>
      _ProfileSetupStep3ScreenState();
}

class _ProfileSetupStep3ScreenState extends State<ProfileSetupStep3Screen> {
  bool _uploading = false;

  Future<void> _pickPhoto([ImageSource source = ImageSource.gallery]) async {
    if (_uploading) return;
    setState(() => _uploading = true);
    await AvatarService.pickAndUpload(
      context.read<UserProvider>(),
      source: source,
    );
    if (mounted) setState(() => _uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final UserModel user = context.watch<UserProvider>().user;

    return ProfileSetupPage(
      stepLabel: 'STEP 3 OF 3',
      tag: 'PHOTO',
      title: t(context, 'Upload your photo'),
      subtitle: t(
        context,
        'A clear face photo helps people trust the person on the other side.',
      ),
      showSkip: true,
      onBack: () => Navigator.of(context).maybePop(),
      onSkip: () => _goHome(context),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ----- Dashed photo area -----
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pickPhoto(),
              child: CustomPaint(
                painter: _DashedCirclePainter(
                  color: c.fieldBorder,
                  radius: 110,
                ),
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      if (_uploading)
                        const SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      else ...<Widget>[
                        UserAvatar(
                          size: 84,
                          avatarUrl: user.avatarUrl,
                          avatarPath: user.avatarPath,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user.hasCustomAvatar
                              ? t(context, 'Change photo')
                              : t(context, 'Add photo'),
                          style: tt.labelLarge?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t(context, 'Tap to upload'),
                          style: tt.bodySmall?.copyWith(color: c.hint),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // ----- Take photo / Gallery -----
          Row(
            children: <Widget>[
              Expanded(
                child: _PhotoSourceButton(
                  icon: Icons.photo_camera_outlined,
                  label: t(context, 'Take photo'),
                  onTap: () => _pickPhoto(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PhotoSourceButton(
                  icon: Icons.photo_library_outlined,
                  label: t(context, 'Gallery'),
                  onTap: () => _pickPhoto(ImageSource.gallery),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // ----- Tips row -----
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              _PhotoTip(
                icon: Icons.face_outlined,
                label: t(context, 'Face visible'),
              ),
              _PhotoTip(
                icon: Icons.wb_sunny_outlined,
                label: t(context, 'Good light'),
              ),
              _PhotoTip(
                icon: Icons.filter_none_rounded,
                label: t(context, 'No filters'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            t(
              context,
              'Your photo is optional. You can add or change it anytime from your profile.',
            ),
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: c.hint),
          ),
        ],
      ),
      footer: BlButton(
        label: widget.isEdit
            ? t(context, 'Done')
            : '${t(context, 'Home')} >',
        expanded: true,
        height: 56,
        // Edit mode must not force a photo upload — the button is the way
        // out of the flow.
        onPressed: (widget.isEdit || user.hasCustomAvatar)
            ? () => _goHome(context)
            : null,
      ),
    );
  }

  void _goHome(BuildContext context) {
    UserService.persistAll(context.read<UserProvider>());
    if (widget.isEdit) {
      // Edit mode can enter at ANY step (More screen pushes step 2/3
      // directly), so the number of setup screens on the stack varies.
      // Pop until the route beneath the setup chain instead of counting.
      final NavigatorState nav = Navigator.of(context);
      nav.popUntil(
        (Route<dynamic> route) =>
            route.settings.name == null ||
            !route.settings.name!.startsWith('ProfileSetupStep'),
      );
      return;
    }
    AppNavigator.resetTo(context, const HomeScreen());
  }
}

/// Secondary-style button for the photo source row.
class _PhotoSourceButton extends StatelessWidget {
  const _PhotoSourceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusField),
        side: BorderSide(color: c.fieldBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 20, color: c.crimson),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon + label tip shown under the photo area.
class _PhotoTip extends StatelessWidget {
  const _PhotoTip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 22, color: c.crimson),
        const SizedBox(height: 4),
        Text(
          label,
          style: tt.labelSmall?.copyWith(
            color: c.inkMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Dashed circle border used behind the photo upload area.
class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final double r = radius;
    final Offset center = size.center(Offset.zero);
    const double dashAngle = 0.35;
    const double gapAngle = 0.22;
    const double step = dashAngle + gapAngle;
    for (double a = 0; a < 6.2832; a += step) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        a,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
