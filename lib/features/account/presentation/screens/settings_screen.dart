import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../chat/presentation/screens/blocked_users_screen.dart';
import '../../../auth/presentation/screens/change_password_screen.dart';
import 'select_city_screen.dart';
import 'delete_account_screen.dart';
import '../../../community/presentation/screens/faq_screen.dart';
import 'language_screen.dart';
import 'logout_screen.dart';
import 'privacy_policy_screen.dart';
import 'theme_screen.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../auth/data/services/auth_service.dart';
import '../../../auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

/// Settings screen rebuilt from the design (42_Settings): sectioned rows
/// with pastel icon circles, live values for Language/Country/Theme and a
/// real notifications switch.
class SettingsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const SettingsScreen({super.key, this.onBack});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _notificationsEnabled;
  late bool _leaderboardOptIn;
  late bool _vibrateOnNotifications;

  /// T12: fresh email-verification state, reloaded on open so a user who
  /// just clicked the link sees Verified without restarting.
  bool? _emailVerified;
  bool _resendBusy = false;

  /// F22 per-type notification switches, keyed by AppPrefs category.
  /// Loaded from the user doc (cross-device source of truth).
  final Map<String, bool> _notifyPrefs = <String, bool>{
    for (final String c in AppPrefs.notificationCategories) c: true,
  };

  static const Map<String, String> _notifyFields = <String, String>{
    'requests': 'notifyRequests',
    'chat': 'notifyChat',
    'campaigns': 'notifyCampaigns',
    'announcements': 'notifyAnnouncements',
  };

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = AppPrefs.notificationsEnabled;
    _leaderboardOptIn = AppPrefs.leaderboardOptIn;
    _vibrateOnNotifications = AppPrefs.vibrateOnNotifications;
    _loadNotifyPrefs();
    _loadVerification();
  }

  Future<void> _loadVerification() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;
    final bool? verified = await AuthService.reloadEmailVerified();
    if (!mounted || verified == null) return;
    setState(() => _emailVerified = verified);
  }

  Future<void> _resendVerification() async {
    if (_emailVerified == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Email is already verified.'))),
      );
      return;
    }
    setState(() => _resendBusy = true);
    final String? error = await AuthService.sendVerificationEmail();
    if (!mounted) return;
    setState(() => _resendBusy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? t(context, 'Verification email resent.')
              : authErrorText(context, error),
        ),
      ),
    );
  }

  /// T16: name + phone emergency contact, saved on the user document and
  /// shown on the donor QR card and the SOS screen.
  Future<void> _editEmergencyContact() async {
    final UserModel user = context.read<UserProvider>().user;
    final TextEditingController nameCtrl =
        TextEditingController(text: user.emergencyContactName ?? '');
    final TextEditingController phoneCtrl =
        TextEditingController(text: user.emergencyPhone ?? '');
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t(dialogContext, 'Emergency contact')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: t(dialogContext, 'Contact name'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: t(dialogContext, 'Phone number'),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t(dialogContext, 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t(dialogContext, 'Save')),
          ),
        ],
      ),
    );
    final String contactName = nameCtrl.text.trim();
    final String contactPhone = phoneCtrl.text.trim();
    nameCtrl.dispose();
    phoneCtrl.dispose();
    if (saved != true || !mounted) return;
    final UserProvider users = context.read<UserProvider>();
    // updateFields is optimistic — snapshot the previous values so a
    // failed write can roll the provider back instead of showing a
    // contact that was never persisted.
    final String? prevName = users.user.emergencyContactName;
    final String? prevPhone = users.user.emergencyPhone;
    final bool ok = await UserService.updateFields(
      users,
      <String, Object?>{
        'emergencyContactName': contactName,
        'emergencyPhone': contactPhone,
      },
    );
    if (!mounted) return;
    if (!ok) {
      users.updateProfileFields(
        <String, Object?>{
          'emergencyContactName': prevName,
          'emergencyPhone': prevPhone,
        },
        clearFields: <String>{
          if (prevName == null) 'emergencyContactName',
          if (prevPhone == null) 'emergencyPhone',
        },
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(t(context, 'Could not save. Try again.'))),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(t(context, 'Emergency contact saved.'))),
    );
  }

  /// Categories the user has toggled this session — a late-arriving
  /// [_loadNotifyPrefs] snapshot must not overwrite a fresher local
  /// choice with stale Firestore data.
  final Set<String> _notifyDirty = <String>{};

  Future<void> _loadNotifyPrefs() async {
    final Map<String, dynamic>? data = await UserService.fetchOwnData();
    if (data == null || !mounted) return;
    setState(() {
      for (final MapEntry<String, String> e in _notifyFields.entries) {
        if (_notifyDirty.contains(e.key)) continue;
        _notifyPrefs[e.key] = data[e.value] != false;
      }
    });
  }

  /// Serializes writes per field and rolls back to the last value known
  /// to be persisted — rapid toggles used to interleave and a stale
  /// `!value` rollback could leave local state opposite Firestore.
  final Map<String, Future<void>> _persistChains =
      <String, Future<void>>{};
  final Map<String, int> _persistSeq = <String, int>{};
  final Map<String, Object?> _persistedGood = <String, Object?>{};

  Future<void> _persistToggle({
    required String key,
    required Map<String, Object?> fields,
    required Object? previous,
    required void Function(Object? value) rollback,
  }) {
    _persistedGood.putIfAbsent(key, () => previous);
    final int seq = (_persistSeq[key] = (_persistSeq[key] ?? 0) + 1);
    final Future<void> prev =
        _persistChains[key] ?? Future<void>.value();
    final Future<void> next = prev.then((_) async {
      bool ok = false;
      try {
        ok = await UserService.updateRaw(fields);
      } catch (_) {}
      if (ok) {
        _persistedGood[key] = fields.values.first;
        return;
      }
      if (!mounted) return;
      // A newer write for this field owns the rollback — skipping keeps
      // its optimistic value instead of clobbering it with stale state.
      if (_persistSeq[key] != seq) return;
      rollback(_persistedGood[key]);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context, 'Something went wrong. Try again.')),
      ));
    });
    _persistChains[key] = next;
    return next;
  }

  void _setNotifyPref(String category, bool value) {
    _notifyDirty.add(category);
    final String field = _notifyFields[category]!;
    final bool previous = _notifyPrefs[category] ?? true;
    setState(() => _notifyPrefs[category] = value);
    AppPrefs.setNotificationAllowed(category, value);
    unawaited(_persistToggle(
      key: field,
      fields: <String, Object?>{field: value},
      previous: previous,
      rollback: (Object? v) {
        final bool rv = v as bool;
        setState(() => _notifyPrefs[category] = rv);
        AppPrefs.setNotificationAllowed(category, rv);
      },
    ));
  }

  String _notifyLabel(BuildContext context, String category) =>
      switch (category) {
        'requests' => t(context, 'Blood requests & donations'),
        'chat' => t(context, 'Chat messages'),
        'campaigns' => t(context, 'Campaigns'),
        'announcements' => t(context, 'Announcements'),
        _ => category,
      };

  void _setLeaderboardOptIn(bool value) {
    final bool previous = _leaderboardOptIn;
    setState(() => _leaderboardOptIn = value);
    AppPrefs.setLeaderboardOptIn(value);
    unawaited(_persistToggle(
      key: 'leaderboardOptIn',
      fields: <String, Object?>{'leaderboardOptIn': value},
      previous: previous,
      rollback: (Object? v) {
        final bool rv = v as bool;
        setState(() => _leaderboardOptIn = rv);
        AppPrefs.setLeaderboardOptIn(rv);
      },
    ));
  }

  void _setNotifications(bool value) {
    final bool previous = _notificationsEnabled;
    setState(() => _notificationsEnabled = value);
    AppPrefs.setNotificationsEnabled(value);
    unawaited(_persistToggle(
      key: 'notificationsEnabled',
      fields: <String, Object?>{'notificationsEnabled': value},
      previous: previous,
      rollback: (Object? v) {
        final bool rv = v as bool;
        setState(() => _notificationsEnabled = rv);
        AppPrefs.setNotificationsEnabled(rv);
      },
    ));
  }

  void _setAssistantEnabled(bool value) {
    AppPrefs.setAssistantEnabled(value);
  }

  void _setAssistantAutoRead(bool value) {
    AppPrefs.setAssistantAutoRead(value);
  }

  void _setVibrateOnNotifications(bool value) {
    setState(() => _vibrateOnNotifications = value);
    AppPrefs.setVibrateOnNotifications(value);
  }

  String _hourLabel(int hour) =>
      '${hour.toString().padLeft(2, '0')}:00';

  Future<void> _pickDarkHour(bool isStart) async {
    final ThemeProvider tp = context.read<ThemeProvider>();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: isStart ? tp.autoDarkStart : tp.autoDarkEnd,
        minute: 0,
      ),
    );
    if (picked == null || !mounted) return;
    final int newStart =
        isStart ? picked.hour : tp.autoDarkStart;
    final int newEnd = isStart ? tp.autoDarkEnd : picked.hour;
    // Identical hours make the window empty (auto-dark would never
    // activate) — reject with a localized message instead.
    if (newStart == newEnd) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Start and end time must be different for auto dark mode.')),
      ));
      return;
    }
    tp.setAutoDarkHours(newStart, newEnd);
  }

  void _shareApp() {
    SharePlus.instance.share(
      ShareParams(text: 'Blood Link — find blood donors and requests near you.'),
    );
  }

  Future<void> _rateApp() async {
    int selected = AppPrefs.rating ?? 0;
    final int? rating = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(t(context, 'Rate Us')),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (int i = 1; i <= 5; i++)
                Semantics(
                  button: true,
                  label: '${t(context, 'Rate')} $i',
                  child: IconButton(
                    icon: Icon(
                      i <= selected ? Icons.star : Icons.star_border,
                      color: context.bl.amber,
                      size: 32,
                    ),
                    onPressed: () => setDialogState(() => selected = i),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t(context, 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(selected),
              child: Text(t(context, 'Save')),
            ),
          ],
        ),
      ),
    );
    if (rating != null && rating > 0) {
      await AppPrefs.setRating(rating);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Thanks for your rating!'))),
        );
      }
    }
  }

  String _languageLabel(BuildContext context) {
    return context.watch<LocaleProvider>().isArabic
        ? 'العربية'
        : 'English';
  }

  String _themeLabel(BuildContext context) {
    final ThemeMode mode = context.watch<ThemeProvider>().mode;
    return switch (mode) {
      ThemeMode.light => t(context, 'Light'),
      ThemeMode.dark => t(context, 'Dark'),
      ThemeMode.system => t(context, 'System'),
    };
  }

  String? _governorateLabel() {
    // Profile governorate wins — the device-local pref can be stale if
    // the governorate was changed on another device.
    final String user = context.watch<UserProvider>().user.city?.trim() ?? '';
    if (user.isNotEmpty) return user;
    final String pref = AppPrefs.city?.trim() ?? '';
    return pref.isEmpty ? null : pref;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: <Widget>[
            BlTopBar(
              title: t(context, 'Settings'),
              onBack: widget.onBack,
            ),
            _SectionLabel(t(context, 'Preferences').toUpperCase()),
            _SettingsRow(
              label: t(context, 'Language'),
              icon: Icons.language,
              value: _languageLabel(context),
              onTap: () => AppNavigator.push(
                context,
                const LanguageScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Theme'),
              icon: Icons.brightness_6_outlined,
              value: _themeLabel(context),
              // Theme picker: System / Light / Dark.
              onTap: () => AppNavigator.push(
                context,
                const ThemeScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Governorate'),
              icon: Icons.place_outlined,
              value: _governorateLabel(),
              // Egypt only: governorate picker (48).
              onTap: () => AppNavigator.push(
                context,
                const SelectCityScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Show me on the leaderboard'),
              icon: Icons.emoji_events_outlined,
              switchValue: _leaderboardOptIn,
              onSwitchChanged: _setLeaderboardOptIn,
            ),
            _SettingsRow(
              label: t(context, 'Notifications'),
              icon: Icons.notifications_none,
              switchValue: _notificationsEnabled,
              onSwitchChanged: _setNotifications,
            ),
            // F22: granular per-type switches + auto dark schedule.
            if (_notificationsEnabled)
              for (final String cat
                  in AppPrefs.notificationCategories)
                _SettingsRow(
                  label: _notifyLabel(context, cat),
                  icon: Icons.tune,
                  switchValue: _notifyPrefs[cat] ?? true,
                  onSwitchChanged: (bool v) => _setNotifyPref(cat, v),
                ),
            _SettingsRow(
              label: t(context, 'Auto dark mode'),
              icon: Icons.brightness_3_outlined,
              switchValue: context.watch<ThemeProvider>().autoDark,
              onSwitchChanged: (bool v) => context
                  .read<ThemeProvider>()
                  .setAutoDark(v),
            ),
            if (context.watch<ThemeProvider>().autoDark) ...<Widget>[
              _SettingsRow(
                label: t(context, 'Dark from'),
                icon: Icons.nights_stay_outlined,
                value: _hourLabel(
                    context.watch<ThemeProvider>().autoDarkStart),
                onTap: () => _pickDarkHour(true),
              ),
              _SettingsRow(
                label: t(context, 'Dark until'),
                icon: Icons.wb_sunny_outlined,
                value: _hourLabel(
                    context.watch<ThemeProvider>().autoDarkEnd),
                onTap: () => _pickDarkHour(false),
              ),
            ],
            _SectionLabel(t(context, 'Accessibility').toUpperCase()),
            // Live notifiers: these rows must reflect changes made
            // elsewhere (e.g. the chat screen's auto-read toggle).
            ValueListenableBuilder<bool>(
              valueListenable: AppPrefs.assistantEnabledListenable,
              builder: (context, enabled, _) => _SettingsRow(
                label: t(context, 'Floating assistant'),
                icon: Icons.accessibility_new,
                switchValue: enabled,
                onSwitchChanged: _setAssistantEnabled,
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: AppPrefs.assistantAutoReadListenable,
              builder: (context, autoRead, _) => _SettingsRow(
                label: t(context, 'Auto-read assistant replies'),
                icon: Icons.record_voice_over_outlined,
                switchValue: autoRead,
                onSwitchChanged: _setAssistantAutoRead,
              ),
            ),
            _SettingsRow(
              label: t(context, 'Vibrate on notifications'),
              icon: Icons.vibration,
              switchValue: _vibrateOnNotifications,
              onSwitchChanged: _setVibrateOnNotifications,
            ),
            _SectionLabel(t(context, 'About').toUpperCase()),
            _SettingsRow(
              label: t(context, 'Privacy Policy'),
              icon: Icons.privacy_tip_outlined,
              // Flow: Settings -> Privacy Policy (49).
              onTap: () => AppNavigator.push(
                context,
                const PrivacyPolicyScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Rate us on the App Store'),
              icon: Icons.star_outline,
              onTap: _rateApp,
            ),
            _SettingsRow(
              label: t(context, 'Share the app'),
              icon: Icons.share_outlined,
              onTap: _shareApp,
            ),
            _SettingsRow(
              label: t(context, 'Help & support'),
              icon: Icons.help_outline,
              // Help & support content lives in the FAQ screen (40).
              onTap: () => AppNavigator.push(
                context,
                const FaqScreen(),
              ),
            ),
            _SectionLabel(t(context, 'Account').toUpperCase()),
            // T12: verification status + resend for unverified emails.
            if (_emailVerified != null)
              _SettingsRow(
                label: t(context, 'Email verification'),
                icon: Icons.mark_email_read_outlined,
                value: t(context,
                    _emailVerified! ? 'Verified' : 'Not verified'),
                onTap: _resendBusy ? null : _resendVerification,
              ),
            // T16: emergency contact (name + phone) for SOS & QR card.
            _SettingsRow(
              label: t(context, 'Emergency contact'),
              icon: Icons.contact_phone_outlined,
              value: (() {
                final UserModel u =
                    context.watch<UserProvider>().user;
                final String label = <String>[
                  u.emergencyContactName ?? '',
                  u.emergencyPhone ?? '',
                ].where((String s) => s.trim().isNotEmpty).join(' · ');
                return label.isEmpty ? null : label;
              })(),
              onTap: _editEmergencyContact,
            ),
            // T7: unblock management — chat safety.
            _SettingsRow(
              label: t(context, 'Blocked users'),
              icon: Icons.block_outlined,
              onTap: () => AppNavigator.push(
                context,
                const BlockedUsersScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Change password'),
              icon: Icons.lock_outline,
              onTap: () => AppNavigator.push(
                context,
                const ChangePasswordScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Delete account'),
              icon: Icons.delete_outline,
              destructive: true,
              // Flow: Settings -> Delete Account (50).
              onTap: () => AppNavigator.push(
                context,
                const DeleteAccountScreen(),
              ),
            ),
            _SettingsRow(
              label: t(context, 'Log out'),
              icon: Icons.logout,
              destructive: true,
              // Flow: Settings -> Logout (51).
              onTap: () => AppNavigator.push(
                context,
                const LogoutScreen(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 8),
      child: Text(
        label,
        style: tt.labelMedium?.copyWith(
          color: c.hint,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// One settings row: pastel icon circle + label + optional value/switch +
/// RTL-aware chevron.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.icon,
    this.value,
    this.onTap,
    this.switchValue,
    this.onSwitchChanged,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final String? value;
  final VoidCallback? onTap;
  final bool? switchValue;
  final ValueChanged<bool>? onSwitchChanged;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool hasSwitch = onSwitchChanged != null;
    final (Color bg, Color fg) = destructive
        ? (c.danger.withValues(alpha: 0.12), c.danger)
        : (c.primarySoft, c.primarySoftFg);

    return Semantics(
      button: !hasSwitch,
      toggled: hasSwitch ? switchValue : null,
      label: label,
      child: InkWell(
        onTap: hasSwitch
            ? () => onSwitchChanged!(!(switchValue ?? false))
            : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.divider)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: fg),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: tt.bodyLarge?.copyWith(
                    color: destructive ? c.danger : c.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (value != null) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  value!,
                  style: tt.bodyMedium?.copyWith(color: c.hint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (hasSwitch)
                Switch(
                  value: switchValue ?? false,
                  onChanged: onSwitchChanged,
                )
              else if (onTap != null) ...<Widget>[
                const SizedBox(width: 8),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  size: 22,
                  color: c.hint,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
