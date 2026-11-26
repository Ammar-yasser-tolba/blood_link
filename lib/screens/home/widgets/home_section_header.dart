import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../l10n/app_strings.dart';

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(t(context, title), style: AppTextStyles.sectionTitle),
      ),
    );
  }
}
