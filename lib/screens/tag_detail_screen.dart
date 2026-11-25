import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_flow.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/tag_detail_card.dart';

/// Tag detail screen rebuilt from docs/specs/39_tag.md.
class TagDetailScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const TagDetailScreen({super.key, this.onBack});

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
                title: '#01dman',
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: false,
                onBack: onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 36),
                    InkWell(
                      onTap: () => AppFlow.goNext(
                        context,
                        currentIndex: AppFlow.tagDetailIndex,
                      ),
                      child: const TagDetailCard(
                        title: 'Emergency Blood Need for oldman',
                        hospital: 'Hospital Name',
                        date: '@ 12Feb2022',
                      ),
                    ),
                    const SizedBox(height: AppDimens.tagDetailCardGap),
                    InkWell(
                      onTap: () => AppFlow.goNext(
                        context,
                        currentIndex: AppFlow.tagDetailIndex,
                      ),
                      child: const TagDetailCard(
                        title: 'Blood Needed for oldman (B*)',
                        hospital: 'Hospital Name',
                        date: '@ 12Feb2022',
                      ),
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
