import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/app_prefs.dart';
import '../services/blood_data_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import 'chat_screen.dart';
import 'tag_detail_screen.dart';
import '../l10n/app_strings.dart';
import 'package:url_launcher/url_launcher.dart';

/// Post Details — a single blood request (flow screens 16).
///
/// Shows the request title, blood group, hospital, date and city, a short
/// description, tappable #tag chips that open the matching tag-results
/// screen, the contact person (opens a chat with the requester), and the
/// contact phone number (opens the `tel:` dialer).
class PostDetailsScreen extends StatefulWidget {
  const PostDetailsScreen({super.key, this.request});

  /// The request to display. Falls back to a sample entry so the screen can
  /// be opened without data until the backend provides real records.
  final BloodRequestModel? request;

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  @override
  void initState() {
    super.initState();
    // Stage 3.5: remember this request for Home "Recently Viewed".
    final String? id = widget.request?.id;
    if (id != null && id.isNotEmpty) {
      AppPrefs.addRecentlyViewedId(id);
    }
  }

  BloodRequestModel get _request =>
      widget.request ?? BloodDataService.fallbackRequest;

  bool _canChatWithOwner(BloodRequestModel item) {
    final String? ownerId = item.ownerId;
    if (ownerId == null || ownerId.isEmpty) return false;
    return ownerId != FirebaseAuth.instance.currentUser?.uid;
  }

  /// "I can donate": notifies the request owner, then opens the chat.
  /// Hidden on the owner's own request (ownerId == current uid).
  Future<void> _onICanDonate(BloodRequestModel item) async {
    final String? ownerId = item.ownerId;
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    if (ownerId == null || ownerId.isEmpty || myUid == null) return;
    final String myName = context.read<UserProvider>().user.name;
    final String displayName =
        myName.trim().isEmpty ? 'Someone' : myName.trim();
    unawaited(NotificationService.notify(
      userId: ownerId,
      type: 'donate-offer',
      title: 'Donation offer',
      body: '$displayName can donate for your request "${item.title}".',
      senderId: myUid,
      senderName: displayName,
      requestId: item.id,
    ));
    if (!mounted) return;
    AppNavigator.push(
      context,
      ChatScreen(
        otherUserId: ownerId,
        otherName: item.contactName ?? item.ownerName ?? 'User',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BloodRequestModel item = _request;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTopBar(title: t(context, 'Post Details')),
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
                      Text(t(context, 'Description'), style: AppTextStyles.sectionTitle),
                      const SizedBox(height: 8),
                      Text(item.description!, style: AppTextStyles.bodyMutedDark),
                      const SizedBox(height: 20),
                    ],
                    if (item.tags.isNotEmpty) ...[
                      Text(t(context, 'Tags'), style: AppTextStyles.sectionTitle),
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
                    Text(t(context, 'Contact'), style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 10),
                    _ContactRow(
                      icon: Icons.person_outline,
                      text: item.contactName ?? t(context, 'Contact person'),
                      // Chat Now with the request's owner (skipped on own posts).
                      onTap: _canChatWithOwner(item)
                          ? () => AppNavigator.push(
                                context,
                                ChatScreen(
                                  otherUserId: item.ownerId,
                                  otherName: item.contactName ??
                                      item.ownerName ??
                                      'User',
                                ),
                              )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    _ContactRow(
                      icon: Icons.phone_outlined,
                      text: item.phone ?? t(context, 'No phone number'),
                      onTap: item.phone == null
                          ? null
                          : () => launchUrl(
                                Uri(scheme: 'tel', path: item.phone),
                              ),
                    ),
                    if (_canChatWithOwner(item)) ...[
                      const SizedBox(height: 20),
                      AppPrimaryButton(
                        label: t(context, 'I can donate'),
                        enabled: true,
                        onPressed: () => _onICanDonate(item),
                      ),
                    ],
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
