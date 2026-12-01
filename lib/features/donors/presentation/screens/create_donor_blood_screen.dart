import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../features/requests/data/core/donor_model.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/models/donor_info_row_model.dart';
import '../../../../features/auth/presentation/models/user_model.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/requests/data/services/blood_data_provider.dart';
import '../../../../features/auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

class CreateDonorBloodScreen extends StatefulWidget {
  const CreateDonorBloodScreen({super.key});

  @override
  State<CreateDonorBloodScreen> createState() =>
      _CreateDonorBloodScreenState();
}

class _CreateDonorBloodScreenState extends State<CreateDonorBloodScreen> {
  // The consent switch IS the donor-availability state — the same single
  // state the Home header switch controls (donateBloodEnabled + donors doc).
  bool _consent = false;
  bool _consentDirty = false;
  bool _busy = false;
  String? _error;

  /// F17 availability schedule: ISO weekdays (empty = every day) and an
  /// optional HH:mm time window (null = all day).
  final Set<int> _days = <int>{};
  TimeOfDay? _from;
  TimeOfDay? _to;
  bool _scheduleLoaded = false;

  static const List<String> _dayKeys = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  /// The signed-in user's own donors-doc schedule, if it exists.
  /// Prefers the deterministic donors/{uid} doc — duplicate/stale legacy
  /// docs used to hydrate the schedule from whichever came first.
  DonorModel? _ownDonor(BuildContext context) {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    DonorModel? fallback;
    for (final DonorModel d
        in context.read<BloodDataProvider>().donors) {
      if (d.ownerId != uid) continue;
      if (d.id == uid) return d;
      fallback ??= d;
    }
    return fallback;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hydrate the schedule OUTSIDE build — mutating _days/_from/_to
    // during build is a side-effect, and this refires each time the
    // watched BloodDataProvider emits (donors stream arrival).
    _ensureScheduleLoaded(context);
  }

  void _ensureScheduleLoaded(BuildContext context) {
    if (_scheduleLoaded) return;
    final DonorModel? d = _ownDonor(context);
    // Do NOT latch on an empty donors list — the stream may still be
    // loading, and the schedule must hydrate once it arrives.
    if (d == null) return;
    _scheduleLoaded = true;
    _days.addAll(d.availableDays);
    _from = _parseTod(d.availableFrom);
    _to = _parseTod(d.availableTo);
  }

  static TimeOfDay? _parseTod(String? hhmm) {
    if (hhmm == null || hhmm.isEmpty) return null;
    final List<String> p = hhmm.split(':');
    if (p.length != 2) return null;
    final int? h = int.tryParse(p[0]);
    final int? m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  static String _fmtTod(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  bool _switchValue(UserModel user) =>
      _consentDirty ? _consent : (user.donateBloodEnabled ?? _consent);

  /// Shared write path: UserProvider + users doc + AppPrefs, then the
  /// donors doc — identical to the Home header switch. Both writes are
  /// checked: if the users write fails the donors doc is NOT touched,
  /// and on any failure both sides roll back (same pattern as Home's
  /// _setDonateAvailability) so the two stores never diverge.
  Future<bool> _applyAvailability(bool value) async {
    final UserProvider users = context.read<UserProvider>();
    final BloodDataProvider data = context.read<BloodDataProvider>();
    final user = users.user;
    // Snapshot the previous donor entry: on failure the rollback must
    // restore THIS state, not blindly write available=false — which
    // would create a phantom donors doc for a non-donor.
    final DonorModel? prevDonor = data.myDonorEntry;
    // Snapshot the PREVIOUS flag — `!value` is wrong when the consent
    // switch was never touched (value == persisted flag, so !value is
    // its opposite and the rollback would flip it).
    final bool? prevFlag = user.donateBloodEnabled;
    final bool userOk = await UserService.updateField(
      users,
      field: 'donateBloodEnabled',
      value: value,
    );
    final bool donorOk = userOk
        ? await data.setDonorAvailability(
            available: value,
            name: user.name,
            bloodGroup: user.bloodGroup,
            city: user.city,
            phone: user.mobile,
            availableDays: _days.toList()..sort(),
            availableFrom: _from == null ? '' : _fmtTod(_from!),
            availableTo: _to == null ? '' : _fmtTod(_to!),
          )
        : false;
    if (!userOk || !donorOk) {
      // Roll back ONLY what was actually written: when the users write
      // failed nothing reached Firestore, so writing donors/flag now
      // would CREATE state that never existed.
      if (userOk) {
        unawaited(UserService.updateField(
          users,
          field: 'donateBloodEnabled',
          value: prevFlag,
        ));
        if (prevDonor == null) {
          // No donor doc existed before — delete any partial creation
          // instead of leaving an available=false phantom entry.
          unawaited(data.removeMyDonorEntry());
        } else {
          unawaited(data.setDonorAvailability(
            available: prevDonor.available,
            name: prevDonor.name,
            bloodGroup: prevDonor.bloodGroup,
            city: prevDonor.city,
            phone: prevDonor.phoneNumber,
            availableDays: prevDonor.availableDays,
            availableFrom: prevDonor.availableFrom,
            availableTo: prevDonor.availableTo,
          ));
        }
      }
      return false;
    }
    return true;
  }

  List<DonorInfoRowModel> _profileRows(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    String v(String? s) => (s == null || s.trim().isEmpty) ? '—' : s;
    return <DonorInfoRowModel>[
      DonorInfoRowModel(
          icon: Icons.person_outline, label: t(context, 'Name'), value: v(user.name)),
      DonorInfoRowModel(
          icon: Icons.favorite_border,
          label: t(context, 'Blood Group'),
          value: v(user.bloodGroup)),
      DonorInfoRowModel(
          icon: Icons.manage_accounts_outlined,
          label: t(context, 'Age'),
          value: user.age?.toString() ?? '—'),
      DonorInfoRowModel(
          icon: Icons.female,
          label: t(context, 'Gender'),
          value: v(user.gender)),
      DonorInfoRowModel(
          icon: Icons.near_me_outlined,
          label: t(context, 'Governorate'),
          value: v(user.city)),
      DonorInfoRowModel(
          icon: Icons.phone_outlined,
          label: t(context, 'Mobile'),
          value: v(user.mobile)),
      DonorInfoRowModel(
          icon: Icons.chat_bubble_outline,
          label: t(context, 'Email'),
          value: v(user.email)),
    ];
  }

  /// Minutes-of-day comparison for the from/to validation.
  static int _todMin(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _submit() async {
    if (_busy) return;
    // Schedule sanity: when both bounds are set, from must be before to
    // (overnight windows are not supported by the availability filter).
    if (_from != null &&
        _to != null &&
        _todMin(_from!) >= _todMin(_to!)) {
      setState(() =>
          _error = t(context, 'Start time must be before end time.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final bool value = _switchValue(context.read<UserProvider>().user);
    final bool ok = await _applyAvailability(value);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _error = t(context, 'Could not save. Please try again.'));
      return;
    }
    // _applyAvailability already persisted the schedule via
    // setDonorAvailability — no second write needed.
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? t(context, 'Thank you! You are now a blood donor.')
              : t(context, 'You are no longer listed as a donor.'),
        ),
      ),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final rows = _profileRows(context);
    final user = context.watch<UserProvider>().user;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Create Donor Blood')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  _buildConsentCard(context),
                  const SizedBox(height: 16),
                  _buildScheduleSection(context),
                  const SizedBox(height: 16),
                  BlCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < rows.length; i++) ...<Widget>[
                          _InfoRow(row: rows[i]),
                          if (i < rows.length - 1)
                            Container(height: 1, color: c.divider),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    t(context, 'About You'),
                    style: tt.titleSmall?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (user.about ?? '').trim().isEmpty
                        ? '—'
                        : user.about!,
                    style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: tt.bodySmall?.copyWith(color: c.danger),
                    ),
                  ],
                  const SizedBox(height: 24),
                  BlButton(
                    label: _busy
                        ? '...'
                        : t(context, 'Create Donor Blood'),
                    onPressed: _busy ? null : _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// F17: day-of-week chips + optional from/to time window. Empty days
  /// means "every day"; empty times mean "all day".
  Widget _buildScheduleSection(BuildContext context) {
    // Watch (not read) so didChangeDependencies refires when the donors
    // stream delivers the doc — the schedule hydrates without a
    // build-time mutation.
    context.watch<BloodDataProvider>();
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return BlCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            t(context, 'Availability schedule'),
            style: tt.titleSmall?.copyWith(
              color: c.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            t(context, 'Pick the days and hours you can donate. Empty = any time.'),
            style: tt.bodySmall?.copyWith(color: c.hint),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (int i = 0; i < _dayKeys.length; i++)
                ChoiceChip(
                  label: Text(t(context, _dayKeys[i])),
                  selected: _days.contains(i + 1),
                  onSelected: (bool sel) => setState(() {
                    if (sel) {
                      _days.add(i + 1);
                    } else {
                      _days.remove(i + 1);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _timeButton(
                  context,
                  label: t(context, 'From'),
                  value: _from,
                  onPick: (TimeOfDay? v) =>
                      setState(() => _from = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timeButton(
                  context,
                  label: t(context, 'To'),
                  value: _to,
                  onPick: (TimeOfDay? v) =>
                      setState(() => _to = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeButton(
    BuildContext context, {
    required String label,
    required TimeOfDay? value,
    required ValueChanged<TimeOfDay?> onPick,
  }) {
    final BlColors c = context.bl;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final TimeOfDay? picked = await showTimePicker(
          context: context,
          initialTime: value ?? TimeOfDay.now(),
        );
        if (picked != null) onPick(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: c.field,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.fieldBorder),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.schedule, size: 16, color: c.hint),
            const SizedBox(width: 8),
            Text(
              '$label: ${value == null ? '—' : _fmtTod(value)}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: c.ink),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsentCard(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final UserModel user = context.watch<UserProvider>().user;
    return BlCard(
      color: c.field,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t(context,
                      'Are you willing to donate blood with the information below?'),
                  style: tt.bodyMedium?.copyWith(color: c.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  t(context,
                      '(The below information is based on your profile)'),
                  style: tt.bodySmall?.copyWith(color: c.hint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: _switchValue(user),
            onChanged: (bool v) => setState(() {
              _consent = v;
              _consentDirty = true;
            }),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.row});

  final DonorInfoRowModel row;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: <Widget>[
          Icon(row.icon, size: 18, color: c.crimson),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              row.label,
              style: tt.bodySmall?.copyWith(color: c.hint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              row.value,
              textAlign: TextAlign.end,
              style: tt.bodyMedium?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
