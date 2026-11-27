import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import 'tag_detail_screen.dart';

/// Post Details — a single blood request (flow screens 16).
///
/// Shows the request title, blood group, hospital, date and city, a short
/// description, tappable #tag chips that open the matching tag-results
/// screen, and the contact mobile number (phone dialer is outside the app,
/// so the tap stays a placeholder for now).
class PostDetailsScreen extends StatelessWidget {
  const PostDetailsScreen({super.key, this.request});

  /// The request to display. Falls back to a sample entry so the screen can
  /// be opened without data until the backend provides real records.
  final BloodRequestModel? request;

  static const BloodRequestModel _fallback = BloodRequestModel(
    title: 'Emergency B+ Blood Needed',
    hospitalName: 'Hospital Name',
    date: '12 Feb 2022',
    city: 'Dhaka',
    contactName: 'Mohamed Ali',
    phone: '+20 100 000 0000',
    bloodType: 'B+',
    description:
        'Patient needs B+ blood urgently for surgery. Any donor in the area '
        'is appreciated. Please contact the hospital or the requester '
        'directly for details.',
    tags: <String>['#Baby', '#Oldman', '#Urgents'],
  );

  BloodRequestModel get _request => request ?? _fallback;

  @override
  Widget build(BuildContext context) {
    final BloodRequestModel item = _request;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthTopBar(title: 'Post Details'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    _RequestHeader(item: item),
                    const SizedBox(height: 20),
                    if (item.description != null) ...[
                      const Text('Description', style: AppTextStyles.sectionTitle),
                      const SizedBox(height: 8),
                      Text(item.description!, style: AppTextStyles.bodyMutedDark),
                      const SizedBox(height: 20),
                    ],
                    if (item.tags.isNotEmpty) ...[
                      const Text('Tags', style: AppTextStyles.sectionTitle),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final tag in item.tags)
                            _TagChip(
                              label: tag,
                              onTap: () => AppNavigator.push(
                                context,
                                TagDetailScreen(tag: tag),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    const Text('Contact', style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 10),
                    _ContactRow(
                      icon: Icons.person_outline,
                      text: item.contactName ?? 'Contact person',
                    ),
                    const SizedBox(height: 8),
                    _ContactRow(
                      icon: Icons.phone_outlined,
                      text: item.phone ?? 'No phone number',
                      onTap: item.phone == null ? null : () {},
                    ),
                    const SizedBox(height: AppDimens.xl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestHeader extends StatelessWidget {
  const _RequestHeader({required this.item});

  final BloodRequestModel item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.formBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BloodGroupDrop(
            bloodGroup: item.bloodType,
            width: 56,
            height: 56,
            filled: true,
            textColor: Colors.white,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: AppTextStyles.listTitle),
                const SizedBox(height: 10),
                if (item.hospitalName != null)
                  _MetaRow(icon: Icons.local_hospital_outlined, text: item.hospitalName!),
                if (item.date != null) ...[
                  const SizedBox(height: 6),
                  _MetaRow(icon: Icons.calendar_month_outlined, text: item.date!),
                ],
                if (item.city != null) ...[
                  const SizedBox(height: 6),
                  _MetaRow(icon: Icons.location_on_outlined, text: item.city!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: AppTextStyles.listSubtitle),
        ),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.searchTagBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(label, style: AppTextStyles.searchTagLabel),
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: AppTextStyles.body)),
            if (onTap != null)
              const Icon(Icons.chevron_right, size: 18, color: AppColors.iconMuted),
          ],
        ),
      ),
    );
  }
}
