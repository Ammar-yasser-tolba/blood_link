import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/app_prefs.dart';
import '../services/blood_data_service.dart';
import '../services/blood_data_provider.dart';
import '../services/notification_service.dart';
import '../widgets/bl/bl_button.dart';
import '../widgets/bl/bl_card.dart';
import '../widgets/bl/bl_chips.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../widgets/blood_drop.dart';
import '../screens/chat_screen.dart';
import '../screens/create_request.dart';
import '../screens/settings/widgets/confirmation_dialog.dart';
import '../screens/tag_detail_screen.dart';
import '../core/utils/phone_launcher.dart';

/// Post Details — a single blood request (flow screen 16).
///
/// Shows the request title, blood group, hospital, date and city, a short
/// description, tappable #tag chips that open the matching tag-results
/// screen, the contact person (opens a chat with the requester), and the
/// contact phone number (opens the `tel:` dialer). Owners get an
/// Edit / Close- Reopen / Delete manage row; everyone else gets
/// "I can donate".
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
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Post Details')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  _RequestHeader(item: item),
                  if (_isOwner(item) && !item.isOpen) ...<Widget>[
                    const SizedBox(height: 10),
                    _OwnerStatusChip(item: item),
                  ],
                  if (item.description != null &&
                      item.description!.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    _SectionTitle(t(context, 'Description')),
                    const SizedBox(height: 8),
                    Text(
                      item.description!,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: context.bl.inkMuted),
                    ),
                  ],
                  if (item.tags.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    _SectionTitle(t(context, 'Tags')),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final String tag in item.tags)
                          BlTagChip(
                            label: tag,
                            onTap: () => AppNavigator.push(
                              context,
                              TagDetailScreen(tag: tag),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  _SectionTitle(t(context, 'Contact')),
                  const SizedBox(height: 4),
                  BlCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: Column(
                      children: <Widget>[
                        BlListRow(
                          title: item.contactName ??
                              t(context, 'Contact person'),
                          leading: Icon(Icons.person_outline,
                              size: 20, color: context.bl.hint),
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
                          showChevron: false,
                        ),
                        BlListRow(
                          title: item.phone ??
                              t(context, 'No phone number'),
                          leading: Icon(Icons.phone_outlined,
                              size: 20, color: context.bl.hint),
                          onTap: item.phone == null
                              ? null
                              : () =>
                                  launchPhoneDialer(context, item.phone!),
                          showChevron: false,
                        ),
                      ],
                    ),
                  ),
                  if (_isOwner(item)) ...<Widget>[
                    const SizedBox(height: 20),
                    // Owner management row: Edit + Close/Reopen + Delete.
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: BlButton(
                            label: t(context, 'Edit'),
                            variant: BlButtonVariant.secondary,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CreateRequestScreen(
                                      request: item),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BlButton(
                            label: item.isOpen
                                ? t(context, 'Close')
                                : t(context, 'Reopen'),
                            variant: BlButtonVariant.secondary,
                            onPressed: () => _closeOrReopen(item),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BlButton(
                            label: t(context, 'Delete'),
                            variant: BlButtonVariant.secondary,
                            onPressed: () => _deleteRequest(item),
                          ),
                        ),
                      ],
                    ),
                  ] else if (_canChatWithOwner(item)) ...<Widget>[
                    const SizedBox(height: 20),
                    BlButton(
                      label: t(context, 'I can donate'),
                      onPressed: () => _onICanDonate(item),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(
            color: context.bl.ink,
            fontWeight: FontWeight.w800,
          ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _RequestHeader extends StatelessWidget {
  const _RequestHeader({required this.item});

  final BloodRequestModel item;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String? neededByLabel =
        item.dateLabel(Localizations.localeOf(context).languageCode);
    final String? amountLabel = _amountLabel(context, item.amount);

    Widget meta(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 15, color: c.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: tt.bodySmall?.copyWith(color: c.inkMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );

    return BlCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          BloodDrop(
            width: 44,
            height: 56,
            color: c.crimson,
            label: item.bloodType,
            labelStyle: tt.labelMedium?.copyWith(
              color: c.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        item.title,
                        style: tt.titleMedium?.copyWith(
                          color: c.ink,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.isUrgent) ...<Widget>[
                      const SizedBox(width: 8),
                      const BlBadge(kind: BlBadgeKind.urgent),
                    ],
                  ],
                ),
                if (item.hospitalName != null)
                  meta(Icons.local_hospital_outlined, item.hospitalName!),
                if (amountLabel != null)
                  meta(Icons.water_drop_outlined, amountLabel),
                if (neededByLabel != null)
                  meta(Icons.calendar_month_outlined, neededByLabel),
                if (item.city != null)
                  meta(Icons.location_on_outlined, item.city!),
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

/// Small status chip shown to the owner on a non-open request.
class _OwnerStatusChip extends StatelessWidget {
  const _OwnerStatusChip({required this.item});

  final BloodRequestModel item;

  @override
  Widget build(BuildContext context) {
    final BlStatus status = item.status == 'fulfilled'
        ? BlStatus.fulfilled
        : item.status == 'closed'
            ? BlStatus.closed
            : item.isExpired
                ? BlStatus.expired
                : BlStatus.open;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: BlStatusChip(status: status),
    );
  }
}
