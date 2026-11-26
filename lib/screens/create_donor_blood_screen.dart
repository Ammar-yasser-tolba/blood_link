import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../l10n/app_strings.dart';
import '../models/donor_info_row_model.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';
import '../services/blood_data_provider.dart';
import '../services/user_service.dart';

class CreateDonorBloodScreen extends StatefulWidget {
  const CreateDonorBloodScreen({super.key});

  @override
  State<CreateDonorBloodScreen> createState() =>
      _CreateDonorBloodScreenState();
}

class _CreateDonorBloodScreenState extends State<CreateDonorBloodScreen> {
  static const Color _dividerColor = Color(0xFFF4F4F7);
  static const Color _consentBg = Color(0xFFF8F8FA);
  static const Color _iconCircleBg = Color(0xFFFCE8E8);
  static const Color _subText = Color(0xFF6E6B6B);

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
    final rows = _profileRows(context);
    final user = context.watch<UserProvider>().user;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildConsentCard(context),
                    const SizedBox(height: 18),
                    _buildProfileInfoCard(context, rows),
                    const SizedBox(height: 22),
                    Text(
                      t(context, 'About You'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (user.about ?? '').trim().isEmpty
                          ? '—'
                          : user.about!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _subText,
                        height: 1.45,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: !_busy ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.primaryDisabled,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(t(context, 'Create Donot Blood')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PositionedDirectional(
            start: 8,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 20,
                color: AppColors.text,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Center(
            child: Text(
              t(context, 'Create Donot Blood'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentCard(BuildContext context) {
    final UserModel user = context.watch<UserProvider>().user;
    return Container(
      decoration: BoxDecoration(
        color: _consentBg,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(context,
                      'Are you sure willing donet blood with below information.'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.text,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t(context,
                      '(The below information is based on your profile)'),
                  style: const TextStyle(fontSize: 11, color: _subText),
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
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primary,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.primaryDisabled,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfoCard(
      BuildContext context, List<DonorInfoRowModel> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.fieldBorder, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: _iconCircleBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(rows[i].icon, size: 14, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    rows[i].label,
                    style: const TextStyle(fontSize: 14, color: _subText),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.text,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1)
              const Divider(height: 1, thickness: 1, color: _dividerColor),
          ],
        ],
      ),
    );
  }
}
