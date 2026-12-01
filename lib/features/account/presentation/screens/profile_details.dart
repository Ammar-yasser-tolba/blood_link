import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../../chat/data/services/chat_service.dart';
import '../../../auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_chips.dart';
import '../../../../core/widgets/bl/bl_dialogs.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../requests/presentation/widgets/user_report_dialog.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';
import '../widgets/user_avatar.dart';
import '../widgets/badge_chip.dart';
import '../../../donors/presentation/widgets/blood_drop.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../requests/presentation/screens/create_request.dart';
import 'donor_qr_card_screen.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import 'settings/widgets/confirmation_dialog.dart';
import '../../../../core/utils/phone_launcher.dart';

/// Public profile screen (flow 17) with two tabs: About and Create Ads
/// (the viewed person's / own requests — flow 18/55).
///
/// [subject] carries the tapped person's identity (a donor or requester).
/// When present the screen shows THEIR data — fetched from the `users`
/// collection by `ownerId` — instead of the logged-in user's profile.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key, this.subject});

  /// The person being viewed (donor card, search result, request contact…).
  final BloodRequestModel? subject;

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  int _selectedTab = 0;
  Map<String, dynamic>? _otherUser;
  bool _loadingOther = false;

  /// The viewed person's account uid — null for UNLINKED donor entries
  /// (donors docs without a usable ownerId, e.g. legacy/seeded entries).
  /// An unlinked profile is read-only: no chat, no favourite, and it
  /// must never fall back to the signed-in user's own data.
  String? get _otherUid {
    final String? id = widget.subject?.ownerId;
    return (id == null || id.isEmpty) ? null : id;
  }

  @override
  void initState() {
    super.initState();
    final String? ownerId = _otherUid;
    if (ownerId != null) {
      _loadingOther = true;
      UserService.getUser(ownerId).then((Map<String, dynamic>? data) {
        if (!mounted) return;
        setState(() {
          _otherUser = data;
          _loadingOther = false;
        });
      }).catchError((Object e) {
        debugPrint('profile_details getUser failed: $e');
        if (!mounted) return;
        setState(() => _loadingOther = false);
      });
    }
  }

  void _onTabChanged(int index) {
    if (index == _selectedTab) return;
    setState(() => _selectedTab = index);
  }

  /// The profile being displayed: the other user when a subject was tapped,
  /// otherwise the signed-in user.
  UserModel _displayUser(UserModel me) {
    final BloodRequestModel? s = widget.subject;
    if (s == null) return me;
    final Map<String, dynamic>? data = _otherUser;
    if (data == null) {
      // Embedded fallback while the user doc loads.
      return UserModel(
        name: s.ownerName ?? s.title,
        mobile: s.phone ?? '',
        bloodGroup: s.bloodType,
        city: s.city,
      );
    }
    // parseStoredDate handles String ISO, Timestamp AND epoch values —
    // a raw `is String` check silently dropped Timestamp DOBs.
    final DateTime? dob = parseStoredDate(data['dateOfBirth']);
    return UserModel(
      name: (data['name'] as String?) ?? s.ownerName ?? s.title,
      email: (data['email'] as String?) ?? '',
      mobile: (data['mobile'] as String?) ?? s.phone ?? '',
      bloodGroup: (data['bloodGroup'] as String?) ?? s.bloodType,
      country: data['country'] as String?,
      city: (data['city'] as String?) ?? s.city,
      dateOfBirth: dob,
      gender: data['gender'] as String?,
      about: data['about'] as String?,
      avatarUrl: data['avatarUrl'] as String?,
    );
  }

  String _otherName() =>
      widget.subject?.ownerName ?? widget.subject?.title ?? '';

  /// T9: overflow menu on another user's profile — report or block.
  /// Only for linked real accounts: never org_ owners, never unlinked
  /// donors, never your own profile.
  Future<void> _showUserMenu() async {
    final String? id = _otherUid;
    if (id == null || id.startsWith('org_')) return;
    final String? choice = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext sheetContext) {
        final BlColors c = sheetContext.bl;
        final TextTheme tt = Theme.of(sheetContext).textTheme;
        Widget tile(IconData icon, String label, String value) =>
            ListTile(
              leading: Icon(icon, color: c.inkMuted),
              title: Text(
                label,
                style: tt.bodyMedium?.copyWith(color: c.ink),
              ),
              onTap: () => Navigator.of(sheetContext).pop(value),
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              tile(Icons.flag_outlined, t(context, 'Report user'), 'report'),
              tile(Icons.block_outlined, t(context, 'Block user'), 'block'),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    if (choice == 'report') {
      final bool? sent = await UserReportDialog.show(
        context,
        reportedId: id,
        reportedName: _otherName(),
      );
      if (!mounted || sent != true) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context, 'Report submitted. Thank you.')),
      ));
    } else {
      final bool ok = await showBlConfirmDialog(
        context,
        title: t(context, 'Block user'),
        message: t(context,
            'Block this user? They will not be able to start a new conversation with you.'),
        confirmLabel: t(context, 'Block'),
        destructive: true,
      );
      if (!ok || !mounted) return;
      final bool done = await ChatService.blockUser(
        otherUserId: id,
        otherName: _otherName(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            done ? 'User blocked' : 'Something went wrong. Try again.')),
      ));
    }
  }

  /// T11: share the invite code through the system share sheet.
  void _shareInviteCode(BuildContext context, String code) {
    SharePlus.instance.share(
      ShareParams(
        text:
            '${t(context, 'Join me on Blood Link')} 🩸\n${t(context, 'My invite code')}: $code',
      ),
    );
  }

  /// Value shown in a detail row, with a safe empty-profile fallback.
  String _value(String? value) {
    final trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? t(context, 'Not set') : trimmed;
  }

  String _bloodLine(UserModel user) {
    final group = (user.bloodGroup ?? '').trim();
    return group.isEmpty
        ? t(context, 'Blood group not set')
        : '$group ${t(context, 'Blood')}';
  }

  String _age(UserModel user) {
    return user.dateOfBirth == null ? t(context, 'Not set') : '${user.age}';
  }

  String _about(UserModel user) {
    final about = (user.about ?? '').trim();
    return about.isEmpty ? t(context, 'No description yet.') : about;
  }

  Widget _detailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: c.hint),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: tt.bodyMedium?.copyWith(color: c.hint),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                style: tt.bodyMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutTab(BuildContext context, UserModel user) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 16),
        BlCard(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 4),
          child: Column(
            children: <Widget>[
              _detailRow(context,
                  icon: Icons.cake_outlined,
                  label: t(context, 'Age'),
                  value: _age(user)),
              _Divider(),
              _detailRow(context,
                  icon: Icons.wc_outlined,
                  label: t(context, 'Gender'),
                  value: _value(user.gender)),
              _Divider(),
              _detailRow(context,
                  icon: Icons.play_arrow_outlined,
                  label: t(context, 'City'),
                  value: _value(user.city)),
              _Divider(),
              _detailRow(context,
                  icon: Icons.public,
                  label: t(context, 'Country'),
                  value: _value(user.country)),
              _Divider(),
              _detailRow(context,
                  icon: Icons.phone_outlined,
                  label: t(context, 'Mobile'),
                  value: _value(user.mobile),
                  onTap: user.mobile.isNotEmpty
                      ? () => launchPhoneDialer(context, user.mobile)
                      : null),
              // Email is private account data: only shown on your OWN
              // profile, never on another user's.
              if (widget.subject == null) ...<Widget>[
                _Divider(),
                _detailRow(context,
                    icon: Icons.email_outlined,
                    label: t(context, 'Email'),
                    value: _value(user.email)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          t(context, 'About User'),
          style: tt.titleSmall?.copyWith(
            color: c.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _about(user),
          style: tt.bodyMedium?.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildCreateAdsTab(BuildContext context, UserModel user) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: widget.subject == null
          // Viewing YOURSELF: live own requests with Close/Delete actions.
          ? const _MyRequestsTab()
          : _otherUid != null
              ? _OtherUserRequests(ownerId: _otherUid!)
              : _SingleAdCard(user: user),
    );
  }

  /// Star shown only on ANOTHER linked user's profile (never on your own,
  /// never on an unlinked donor entry).
  bool get _canFavourite {
    final String? otherUid = _otherUid;
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    return widget.subject != null &&
        otherUid != null &&
        otherUid != myUid;
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final UserModel me = context.watch<UserProvider>().user;
    final UserModel user = _displayUser(me);
    final bool viewingOther = widget.subject != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(
              title: viewingOther ? _otherName() : t(context, 'Profile Details'),
              actions: _canFavourite
                  ? <Widget>[
                      IconButton(
                        icon: const Icon(Icons.more_vert),
                        tooltip: t(context, 'More options'),
                        onPressed: _showUserMenu,
                      ),
                    ]
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      UserAvatar(
                        size: 64,
                        avatarUrl: user.avatarUrl,
                        avatarPath: user.avatarPath,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _value(user.name),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: c.ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: <Widget>[
                                BloodDrop(
                                  width: 16,
                                  height: 20,
                                  color: c.crimson,
                                  label: (user.bloodGroup ?? '').isEmpty
                                      ? null
                                      : user.bloodGroup,
                                  labelStyle: TextStyle(
                                    color: c.onPrimary,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _bloodLine(user),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: c.hint),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Earned donor badges — own profile reads private
                  // donation records; other profiles read the public
                  // donors-doc counter.
                  DonorBadgesRow(
                    isSelf: !viewingOther,
                    ownerId: viewingOther ? _otherUid : null,
                  ),
                  // T2: aggregated requester rating on donor profiles.
                  if ((widget.subject?.ratingCount ?? 0) > 0 &&
                      widget.subject?.ratingAvg != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.star_rounded, size: 16, color: c.amber),
                        const SizedBox(width: 4),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '${widget.subject!.ratingAvg!.toStringAsFixed(1)} (${widget.subject!.ratingCount})',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: c.inkMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  // F16 referral stats (own profile only): shareable
                  // invite code + live invited count.
                  if (!viewingOther &&
                      (user.inviteCode?.isNotEmpty ?? false)) ...<Widget>[
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Icon(Icons.card_giftcard_outlined,
                            size: 16, color: c.hint),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${t(context, 'Invite code')}: ${user.inviteCode}  •  ${t(context, 'Invited')}: ${user.invitedCount}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: c.inkMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.copy_outlined,
                              size: 16, color: c.hint),
                          tooltip: t(context, 'Copy invite code'),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: user.inviteCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    t(context, 'Invite code copied')),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.share_outlined,
                              size: 18, color: c.hint),
                          tooltip: t(context, 'Share invite code'),
                          onPressed: () =>
                              _shareInviteCode(context, user.inviteCode!),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  // U7: direct entry to the donor QR card (self only).
                  if (!viewingOther) ...<Widget>[
                    BlButton(
                      label: t(context, 'My donor card'),
                      icon: Icons.qr_code_2_outlined,
                      variant: BlButtonVariant.secondary,
                      onPressed: () => AppNavigator.push(
                        context,
                        const DonorQrCardScreen(),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: BlButton(
                          label: t(context, 'Chat Now'),
                          // Own profile has nobody to chat with, and
                          // unlinked donors have no account — a null
                          // otherUserId would open a dead self-chat.
                          onPressed: !viewingOther || _otherUid == null
                              ? null
                              : () => AppNavigator.push(
                                        context,
                                        ChatScreen(
                                          otherUserId: viewingOther
                                              ? _otherUid
                                              : null,
                                          otherName: viewingOther
                                              ? _otherName()
                                              : user.name,
                                        ),
                                      ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BlButton(
                          label: t(context, 'Call'),
                          variant: BlButtonVariant.secondary,
                          onPressed: user.mobile.isNotEmpty
                              ? () => launchPhoneDialer(
                                  context, user.mobile)
                              : null,
                        ),
                      ),
                      if (_canFavourite) ...<Widget>[
                        const SizedBox(width: 10),
                        _FavouriteStar(
                          uid: widget.subject!.ownerId!,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ProfileTabs(
                    selectedIndex: _selectedTab,
                    onChanged: _onTabChanged,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loadingOther && viewingOther
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () async {
                        context.read<BloodDataProvider>().retry();
                        await Future<void>.delayed(
                          const Duration(milliseconds: 300),
                        );
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: <Widget>[
                          if (_selectedTab == 0)
                            _buildAboutTab(context, user)
                          else
                            _buildCreateAdsTab(context, user),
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

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: context.bl.divider);
  }
}

/// Segmented About / Create Ads tab bar.
class _ProfileTabs extends StatelessWidget {
  const _ProfileTabs({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    Widget tab(int index, String label) {
      final bool selected = selectedIndex == index;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(BlTheme.radiusChip),
          onTap: () => onChanged(index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.crimson : Colors.transparent,
              borderRadius: BorderRadius.circular(BlTheme.radiusChip),
            ),
            child: Text(
              label,
              style: tt.labelMedium?.copyWith(
                color: selected ? c.onPrimary : c.inkMuted,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(BlTheme.radiusChip),
        border: Border.all(color: c.fieldBorder),
      ),
      child: Row(
        children: <Widget>[
          tab(0, t(context, 'About')),
          tab(1, t(context, 'Create Ads')),
        ],
      ),
    );
  }
}

/// "Create Ads" tab on the user's OWN profile: every request they created,
/// live from Firestore (newest first — the provider stream is already
/// ordered), each with small Close/Reopen and Delete actions.
class _MyRequestsTab extends StatelessWidget {
  const _MyRequestsTab();

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<bool> Function() action,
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
    if (ok != true || !context.mounted) return;
    final bool done = await action();
    if (!context.mounted) return;
    if (!done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Something went wrong. Try again.'))),
      );
    }
  }

  void _toggleStatus(BuildContext context, BloodRequestModel r) {
    // Reopen is only valid from 'closed' — never from 'fulfilled'.
    if (!r.isOpen && r.status != 'closed') return;
    final bool closing = r.isOpen;
    _confirm(
      context,
      title: closing ? 'Close request' : 'Reopen request',
      message: closing
          ? 'Close this request? It will be hidden from other users.'
          : 'Reopen this request? It will be visible to everyone again.',
      confirmLabel: closing ? 'Close' : 'Reopen',
      action: () => context.read<BloodDataProvider>().setRequestStatus(
            r.id ?? '',
            closing ? 'closed' : 'open',
          ),
    );
  }

  void _delete(BuildContext context, BloodRequestModel r) {
    _confirm(
      context,
      title: 'Delete request',
      message: 'Delete this request permanently? This cannot be undone.',
      confirmLabel: 'Delete',
      action: () => context.read<BloodDataProvider>().deleteRequest(r),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<BloodRequestModel> mine = data.requests
        .where((BloodRequestModel r) => r.ownerId == myUid)
        .toList(growable: false);
    if (data.isLoading) {
      return const ListStatusView(
        loading: true,
        child: SizedBox(height: 120),
      );
    }
    if (data.hasError) {
      return ListStatusView(
        error: true,
        onRetry: data.retry,
        child: const SizedBox(height: 120),
      );
    }
    if (mine.isEmpty) {
      return Column(
        children: <Widget>[
          const SizedBox(height: 24),
          EmptyStateView(message: t(context, 'No requests yet')),
          const SizedBox(height: 16),
          Center(
            child: BlButton(
              label: t(context, 'Create Request'),
              onPressed: () => AppNavigator.push(
                context,
                const CreateRequestScreen(),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: <Widget>[
        const SizedBox(height: 16),
        for (final BloodRequestModel r in mine)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BlRequestCard(
                  request: r,
                  languageCode: languageCode,
                  onTap: () => AppNavigator.push(
                    context,
                    PostDetailsScreen(request: r),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    if (r.isExpired) ...<Widget>[
                      BlBadge(
                          kind: BlBadgeKind.neutral,
                          label: t(context, 'Expired')),
                      const SizedBox(width: 8),
                    ] else if (!r.isOpen)
                      BlStatusChip(
                        status: r.status == 'fulfilled'
                            ? BlStatus.fulfilled
                            : BlStatus.closed,
                      ),
                    const SizedBox(width: 8),
                    // Reopen only exists for 'closed' — fulfilled
                    // requests keep their final state.
                    if (r.isOpen || r.status == 'closed') ...<Widget>[
                      _MiniAction(
                        label: r.isOpen
                            ? t(context, 'Close request')
                            : t(context, 'Reopen'),
                        onTap: () => _toggleStatus(context, r),
                      ),
                      const SizedBox(width: 4),
                    ],
                    _MiniAction(
                      label: t(context, 'Delete request'),
                      color: c.danger,
                      onTap: () => _delete(context, r),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Small text action used on each "My Requests" row.
class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.label,
    required this.onTap,
    this.color,
  });

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color ?? c.crimson,
          ),
        ),
      ),
    );
  }
}

/// Fallback single ad card when the viewed person has no resolvable ownerId.
class _SingleAdCard extends StatelessWidget {
  const _SingleAdCard({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: BlRequestCard(
        request: BloodRequestModel(
          title: user.name,
          bloodType: user.bloodGroup ?? 'O+',
          city: user.city,
        ),
        languageCode: Localizations.localeOf(context).languageCode,
      ),
    );
  }
}

/// Lists the viewed person's own blood requests in the Create Ads tab.
class _OtherUserRequests extends StatelessWidget {
  const _OtherUserRequests({required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context) {
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final List<BloodRequestModel> mine = context
        .watch<BloodDataProvider>()
        .visibleRequests
        .where((BloodRequestModel r) => r.ownerId == ownerId)
        .toList(growable: false);
    if (mine.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Center(
          child: Text(
            t(context, 'No posts yet'),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.bl.hint),
          ),
        ),
      );
    }
    return Column(
      children: <Widget>[
        const SizedBox(height: 16),
        for (final BloodRequestModel r in mine)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BlRequestCard(
              request: r,
              languageCode: languageCode,
              onTap: () => AppNavigator.push(
                context,
                PostDetailsScreen(request: r),
              ),
            ),
          ),
      ],
    );
  }
}

/// Circular star toggle for favouriting the viewed user (donor).
class _FavouriteStar extends StatelessWidget {
  const _FavouriteStar({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool fav =
        context.watch<UserProvider>().isFavourite(uid);
    return Semantics(
      button: true,
      label: fav
          ? t(context, 'Remove from favourites')
          : t(context, 'Add to favourites'),
      child: Material(
        color: fav ? c.badgeUrgentBg : c.field,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => UserService.toggleFavouriteWithNotice(
            context.read<UserProvider>(),
            uid,
          ),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              fav ? Icons.star_rounded : Icons.star_border_rounded,
              size: 22,
              color: fav ? c.amber : c.hint,
            ),
          ),
        ),
      ),
    );
  }
}
