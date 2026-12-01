import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/data/core/app_validators.dart';
import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../data/services/volunteer_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

/// Volunteer sign-up form opened from Join Now (flow 56).
///
/// Prefilled from the signed-in user's profile; submitting writes a
/// `volunteers` document to Firestore.
class VolunteerFormScreen extends StatefulWidget {
  const VolunteerFormScreen({super.key});

  @override
  State<VolunteerFormScreen> createState() => _VolunteerFormScreenState();
}

class _VolunteerFormScreenState extends State<VolunteerFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _notesController;
  String? _governorate;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<UserProvider>().user;
    _nameController = TextEditingController(text: user.name);
    _mobileController = TextEditingController(text: user.mobile);
    _governorate =
        profileGovernorates.contains(user.city) ? user.city : null;
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Synchronous re-entry guard: _busy only flips inside setState, so a
    // fast double-tap could fire two signUp writes before the rebuild.
    if (_busy) return;
    if (_nameController.text.trim().isEmpty ||
        _mobileController.text.trim().isEmpty) {
      setState(() =>
          _error = t(context, 'Please fill the required fields.'));
      return;
    }
    final String? mobileError =
        AppValidators.mobile(_mobileController.text);
    if (mobileError != null) {
      setState(() => _error = t(context, mobileError));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final user = context.read<UserProvider>().user;
    final bool ok = await VolunteerService.signUp(
      name: _nameController.text.trim(),
      mobile: _mobileController.text.trim(),
      email: user.email,
      city: _governorate ?? user.city,
      country: user.country,
      bloodGroup: user.bloodGroup,
      notes: _notesController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _error =
          t(context, 'Could not submit. Please try again.'));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, 'Thank you for volunteering!'))),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Work as volunteer')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  Text(
                    t(context, 'Join our volunteer team'),
                    style: tt.titleLarge?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t(context,
                        'Fill in your details and we will contact you about volunteer opportunities.'),
                    style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                  ),
                  const SizedBox(height: 20),
                  BlTextField(
                    label: t(context, 'Name'),
                    hint: t(context, 'Type name'),
                    controller: _nameController,
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Mobile Number'),
                    hint: t(context, 'Type Number'),
                    controller: _mobileController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  BlDropdownField<String>(
                    label: t(context, 'Governorate'),
                    hint: t(context, 'Select governorate'),
                    items: profileGovernorates,
                    value: _governorate,
                    onChanged: (String? value) =>
                        setState(() => _governorate = value),
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Anything we should know?'),
                    hint: t(context, 'Type here'),
                    controller: _notesController,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        _error!,
                        style: tt.bodySmall?.copyWith(color: c.danger),
                      ),
                    ),
                  const SizedBox(height: 24),
                  BlButton(
                    label: _busy ? '...' : t(context, 'Join Now'),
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
}
