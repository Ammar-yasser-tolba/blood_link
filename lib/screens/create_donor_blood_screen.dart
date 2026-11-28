import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../l10n/app_strings.dart';
import '../models/donor_info_row_model.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';
import '../services/blood_data_provider.dart';
import '../services/user_service.dart';
import '../widgets/bl/bl_button.dart';
import '../widgets/bl/bl_card.dart';
import '../widgets/bl/bl_top_bar.dart';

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

  bool _switchValue(UserModel user) =>
      _consentDirty ? _consent : (user.donateBloodEnabled ?? _consent);

  /// Shared write path: UserProvider + users doc + AppPrefs, then the
  /// donors doc — identical to the Home header switch.
  Future<bool> _applyAvailability(bool value) async {
    final UserProvider users = context.read<UserProvider>();
    final BloodDataProvider data = context.read<BloodDataProvider>();
    await UserService.updateField(
      users,
      field: 'donateBloodEnabled',
      value: value,
    );
    final user = users.user;
    return data.setDonorAvailability(
          available: value,
          name: user.name,
          bloodGroup: user.bloodGroup,
          city: user.city,
          phone: user.mobile,
        );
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
          label: t(context, 'City'),
          value: v(user.city)),
      DonorInfoRowModel(
          icon: Icons.language,
          label: t(context, 'Country'),
          value: v(user.country)),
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

  Future<void> _submit() async {
    if (_busy) return;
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
            BlTopBar(title: t(context, 'Create Donot Blood')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  _buildConsentCard(context),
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
                        : t(context, 'Create Donot Blood'),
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
                      'Are you sure willing donet blood with below information.'),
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
