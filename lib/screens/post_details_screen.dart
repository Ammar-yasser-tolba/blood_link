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
import '../services/blood_data_provider.dart';
import '../services/notification_service.dart';
import '../widgets/app_primary_button.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_donor_widgets.dart';
import 'chat_screen.dart';
import 'create_request.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'tag_detail_screen.dart';
import '../l10n/app_strings.dart';
import '../core/utils/phone_launcher.dart';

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

  /// Resolves the LIVE request from the provider so status changes
  /// (close/reopen/delete by the owner) reflect immediately.
  BloodRequestModel _resolveRequest(BuildContext context) {
    final BloodRequestModel base =
        widget.request ?? BloodDataService.fallbackRequest;
    final String? id = base.id;
    if (id != null && id.isNotEmpty) {
      final BloodRequestModel? live =
          context.read<BloodDataProvider>().requestById(id);
      if (live != null) return live;
    }
    return base;
  }

  bool _canChatWithOwner(BloodRequestModel item) {
    // Expired requests are hidden publicly — no new donation chats.
    if (item.isExpired) return false;
    final String? ownerId = item.ownerId;
    if (ownerId == null || ownerId.isEmpty) return false;
    return ownerId != FirebaseAuth.instance.currentUser?.uid;
  }

  bool _isOwner(BloodRequestModel item) {
    final String? ownerId = item.ownerId;
    return ownerId != null &&
        ownerId.isNotEmpty &&
        ownerId == FirebaseAuth.instance.currentUser?.uid;
  }

  /// Owner lifecycle actions: Close/Reopen + Delete, each confirmed through
  /// the shared confirmation dialog.
  Future<void> _confirmAndRun({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<bool> Function() action,
    bool popOnSuccess = false,
  }) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => SettingsConfirmationDialog(
        title: t(dialogContext, title),
        message: t(dialogContext, message),
        leftLabel: t(dialogContext, 'Cancel'),
        rightLabel: t(dialogContext, confirmLabel),
        onLeft: () => Navigator.of(dialogContext).pop(false),
        onRight: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (ok != true || !mounted) return;
    final bool done = await action();
    if (!mounted) return;
    if (!done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Something went wrong. Try again.'))),
      );
      return;
    }
    if (popOnSuccess) {
      Navigator.of(context).maybePop();
    }
  }

  void _closeOrReopen(BloodRequestModel item) {
    final bool closing = item.isOpen;
    _confirmAndRun(
      title: closing ? 'Close request' : 'Reopen request',
      message: closing
          ? 'Close this request? It will be hidden from other users.'
          : 'Reopen this request? It will be visible to everyone again.',
      confirmLabel: closing ? 'Close' : 'Reopen',
      action: () => context.read<BloodDataProvider>().setRequestStatus(
            item.id ?? '',
            closing ? 'closed' : 'open',
          ),
    );
  }

  void _deleteRequest(BloodRequestModel item) {
    _confirmAndRun(
      title: 'Delete request',
      message: 'Delete this request permanently? This cannot be undone.',
      confirmLabel: 'Delete',
      popOnSuccess: true,
      action: () => context.read<BloodDataProvider>().deleteRequest(item),
    );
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
    // Watch the provider so owner status changes rebuild this screen.
    context.watch<BloodDataProvider>();
    final BloodRequestModel item = _resolveRequest(context);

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
                    if (_isOwner(item) && !item.isOpen) ...[
                      const SizedBox(height: 10),
                      _StatusChip(label: t(context, 'Closed')),
                    ],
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
                          : () => launchPhoneDialer(context, item.phone!),
                    ),
                    if (_isOwner(item)) ...[
                      const SizedBox(height: 20),
                      // Owner management row: Edit + Close/Reopen + Delete.
                      Row(
                        children: [
                          Expanded(
                            child: _ManageButton(
                              label: t(context, 'Edit'),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        CreateRequestScreen(request: item),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ManageButton(
                              label: item.isOpen
                                  ? t(context, 'Close')
                                  : t(context, 'Reopen'),
                              onTap: () => _closeOrReopen(item),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ManageButton(
                              label: t(context, 'Delete'),
                              danger: true,
                              onTap: () => _deleteRequest(item),
                            ),
                          ),
                        ],
                      ),
                    ] else if (_canChatWithOwner(item)) ...[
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
    final String? neededByLabel =
        item.dateLabel(Localizations.localeOf(context).languageCode);
    final String? amountLabel = _amountLabel(context, item.amount);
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
                Row(
                  children: [
                    Expanded(
                      child: Text(item.title, style: AppTextStyles.listTitle),
                    ),
                    if (item.isUrgent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          t(context, 'Urgent').toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                if (item.hospitalName != null)
                  _MetaRow(icon: Icons.local_hospital_outlined, text: item.hospitalName!),
                if (amountLabel != null) ...[
                  const SizedBox(height: 6),
                  _MetaRow(icon: Icons.water_drop_outlined, text: amountLabel),
                ],
                if (neededByLabel != null) ...[
                  const SizedBox(height: 6),
                  _MetaRow(
                    icon: Icons.calendar_month_outlined,
                    text: neededByLabel,
                  ),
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

String? _amountLabel(BuildContext context, String? amount) {
  final String value = amount?.trim() ?? '';
  if (value.isEmpty) return null;
  final int? n = int.tryParse(value);
  final String unit = n == 1 ? t(context, 'unit') : t(context, 'units');
  return '$value $unit';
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

/// Small "Closed"/status chip shown to the owner on a non-open request.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFF4747)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFF4747),
          ),
        ),
      ),
    );
  }
}

/// Small outlined manage button for the request owner. [danger] renders the
/// red accent used for destructive actions.
class _ManageButton extends StatelessWidget {
  const _ManageButton({
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? const Color(0xFFFF4747) : AppColors.primary;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
