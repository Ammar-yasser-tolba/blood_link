import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../data/services/content_service.dart';
import '../../data/services/volunteer_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/list_status_view.dart';
import 'volunteer_form_screen.dart';
import '../../../../l10n/app_strings.dart';

/// Work as volunteer — hero card plus the live volunteers list.
class WorkAsVolunteerScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const WorkAsVolunteerScreen({super.key, this.onBack});

  @override
  State<WorkAsVolunteerScreen> createState() =>
      _WorkAsVolunteerScreenState();
}

class _WorkAsVolunteerScreenState extends State<WorkAsVolunteerScreen> {
  /// Recreated on retry — a fresh stream resubscribes to Firestore.
  late Stream<List<Volunteer>> _volunteersStream =
      VolunteerService.volunteersStream();

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onBack = widget.onBack;
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: <Widget>[
            BlTopBar(
              title: t(context, 'Work as volunteer'),
              onBack: onBack,
            ),
            const SizedBox(height: 20),
            // Flow: Join Now -> volunteer sign-up form.
            _VolunteerHeroCard(
              onJoin: () => AppNavigator.push(
                context,
                const VolunteerFormScreen(),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              t(context, 'They are all working as our volunteers. '
                  'They work\nhard to make It a success.'),
              style: tt.bodyMedium?.copyWith(
                color: c.ink,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            // Live volunteers from Firestore only — no demo fallback.
            StreamBuilder<List<Volunteer>>(
              stream: _volunteersStream,
              builder: (BuildContext context,
                  AsyncSnapshot<List<Volunteer>> snap) {
                if (snap.hasError) {
                  return ListStatusView(
                    error: true,
                    onRetry: () => setState(() => _volunteersStream =
                        VolunteerService.volunteersStream()),
                    child: const SizedBox(height: 120),
                  );
                }
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                final List<Volunteer> volunteers = snap.data!;
                if (volunteers.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: <Widget>[
                        Text(
                          t(context, 'No volunteers yet.'),
                          style: tt.bodyMedium?.copyWith(color: c.hint),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => AppNavigator.push(
                            context,
                            const VolunteerFormScreen(),
                          ),
                          child: Text(
                            t(context, 'Join our volunteer team'),
                            style: tt.labelLarge?.copyWith(
                              color: c.crimson,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: <Widget>[
                    for (int i = 0; i < volunteers.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 12),
                      _VolunteerTile(
                        name: volunteers[i].name,
                        role: t(context, volunteers[i].role),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Red hero card on the Work as volunteer screen.
///
/// UI only: [onJoin] is supplied by the caller.
class _VolunteerHeroCard extends StatelessWidget {
  static const String illustrationAsset =
      'assets/images/photos/Smiling Blood Donation Team Against Globe_37.png';
  static const double _illustrationAspect = 1465 / 1074;

  final VoidCallback onJoin;

  const _VolunteerHeroCard({required this.onJoin});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Below ~300dp the 36% illustration collides with the text
        // column — hide it rather than overlap.
        final bool showImage = constraints.maxWidth >= 300;
        final imageWidth = constraints.maxWidth * 0.36;

        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.crimson,
            borderRadius: BorderRadius.circular(BlTheme.radiusCard),
          ),
          child: Stack(
            children: <Widget>[
              if (showImage)
                PositionedDirectional(
                  end: 19,
                  top: 24,
                child: SizedBox(
                  width: imageWidth,
                  child: AspectRatio(
                    aspectRatio: _illustrationAspect,
                    child: Image.asset(
                      illustrationAsset,
                      fit: BoxFit.contain,
                      semanticLabel:
                          'Smiling blood donation team against globe',
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.broken_image_outlined,
                        color: c.onPrimary,
                        size: 32,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 24, top: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.55,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            t(context, 'If you wish, you can join'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(
                              color: c.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            t(context, 'with us as volunteer'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(
                              color: c.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      button: true,
                      label: 'Join Now',
                      child: Material(
                        color: c.surface,
                        borderRadius:
                            BorderRadius.circular(BlTheme.radiusButton),
                        child: InkWell(
                          onTap: onJoin,
                          borderRadius:
                              BorderRadius.circular(BlTheme.radiusButton),
                          child: Container(
                            constraints:
                                const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            child: Text(
                              t(context, 'Join Now'),
                              style: tt.labelLarge?.copyWith(
                                color: c.oxblood,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One volunteer card: circular photo placeholder, name and role.
///
/// No volunteer photo assets exist in the project, so the design's photos are
/// represented by a neutral placeholder (see docs/specs/37_work_as_volunteer.md).
class _VolunteerTile extends StatelessWidget {
  final String name;
  final String role;

  const _VolunteerTile({
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        border: Border.all(color: c.fieldBorder, width: 1),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            label: '$name photo placeholder',
            child: CircleAvatar(
              radius: 24,
              backgroundColor: c.field,
              child: Icon(
                Icons.person_outline,
                size: 24,
                color: c.hint,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: c.hint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
