import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../data/services/content_service.dart';
import '../../data/services/volunteer_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/list_status_view.dart';
import '../widgets/volunteer_hero_card.dart';
import '../widgets/volunteer_tile.dart';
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
            VolunteerHeroCard(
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
                      VolunteerTile(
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
