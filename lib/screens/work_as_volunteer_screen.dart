import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../services/content_service.dart';
import '../services/volunteer_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/volunteer_hero_card.dart';
import '../widgets/volunteer_tile.dart';
import 'volunteer_form_screen.dart';
import '../l10n/app_strings.dart';

/// Work as volunteer — full UI from docs/specs/37_work_as_volunteer.md.
///
/// Thin screen: no validation, no backend, no state management. The back
/// callback and the Join Now callback are attached in Phase 2 / the later
/// backend task respectively.
class WorkAsVolunteerScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const WorkAsVolunteerScreen({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthTopBar(
                title: t(context, 'Work as volunteer'),
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: false,
                onBack: onBack,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 36),
                    // Flow: Join Now -> volunteer sign-up form.
                    VolunteerHeroCard(
                      onJoin: () => AppNavigator.push(
                        context,
                        const VolunteerFormScreen(),
                      ),
                    ),

                    const SizedBox(height: 54),
                    Text(
                      t(context, 'They are all working as our volunteers. '
                          'They work\nhard to make It a success.'),
                      style: AppTextStyles.body.copyWith(
                        color: Colors.black,
                        height: 1.15,
                      ),
                    ),

                    const SizedBox(height: 22),
                    // Live volunteers from Firestore only — no demo fallback.
                    StreamBuilder<List<Volunteer>>(
                      stream: VolunteerService.volunteersStream(),
                      builder: (BuildContext context,
                          AsyncSnapshot<List<Volunteer>> snap) {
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
                                  style: AppTextStyles.body.copyWith(
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: () => AppNavigator.push(
                                    context,
                                    const VolunteerFormScreen(),
                                  ),
                                  child: Text(
                                    t(context, 'Join our volunteer team'),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return Column(
                          children: <Widget>[
                            for (int i = 0;
                                i < volunteers.length;
                                i++) ...[
                              if (i > 0) const SizedBox(height: 17),
                              VolunteerTile(
                                name: volunteers[i].name,
                                role: t(context, volunteers[i].role),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppDimens.xl),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
