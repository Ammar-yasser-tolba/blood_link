import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/volunteer_hero_card.dart';
import '../widgets/volunteer_tile.dart';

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
                title: 'Work as volunteer',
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
                    VolunteerHeroCard(onJoin: () {}),

                    const SizedBox(height: 54),
                    Text(
                      'They are all working as our volunteers. They work\n'
                      'hard to make It a success.',
                      style: AppTextStyles.body.copyWith(
                        color: Colors.black,
                        height: 1.15,
                      ),
                    ),

                    const SizedBox(height: 22),
                    const VolunteerTile(
                      name: 'Guy Hawkins',
                      role: 'Acts asa blood collector',
                    ),
                    const SizedBox(height: 17),
                    const VolunteerTile(
                      name: 'Kristin Watson',
                      role: 'Acts asa social activity',
                    ),
                    const SizedBox(height: 17),
                    const VolunteerTile(
                      name: 'Albert Flores',
                      role: 'Acts asa news collector',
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
