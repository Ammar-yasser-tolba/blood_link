import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import '../providers/user_provider.dart';
import '../services/volunteer_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/profile_widgets.dart';

/// Volunteer sign-up form opened from Join Now (flow 37).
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
  late final TextEditingController _cityController;
  late final TextEditingController _notesController;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<UserProvider>().user;
    _nameController = TextEditingController(text: user.name);
    _mobileController = TextEditingController(text: user.mobile);
    _cityController = TextEditingController(text: user.city ?? '');
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _cityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty ||
        _mobileController.text.trim().isEmpty) {
      setState(() => _error = 'Please fill the required fields.');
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
      city: _cityController.text.trim().isEmpty
          ? user.city
          : _cityController.text.trim(),
      country: user.country,
      bloodGroup: user.bloodGroup,
      notes: _notesController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _error = 'Could not submit. Please try again.');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, 'Thank you for volunteering!'))),
    );
    Navigator.of(context).maybePop();
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return LabeledTextField(
      label: label,
      hint: hint,
      controller: controller,
      compact: true,
      keyboardType: keyboardType,
      labelStyle: AppTextStyles.formLabel,
      hintStyle: AppTextStyles.formHint,
      valueStyle: AppTextStyles.formValue,
      borderColor: AppColors.formBorder,
      fieldHeight: AppDimens.buttonHeight,
      labelGap: 8,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: t(context, 'Work as volunteer'),
              titleStyle: AppTextStyles.listSectionTitle.copyWith(
                color: Colors.black,
              ),
              showDivider: true,
              dividerColor: AppColors.divider,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimens.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t(context, 'Join our volunteer team'),
                      style: AppTextStyles.screenTitle,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t(context,
                          'Fill in your details and we will contact you about volunteer opportunities.'),
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 24),
                    _field(
                      label: t(context, 'Name'),
                      hint: t(context, 'Type name'),
                      controller: _nameController,
                    ),
                    const SizedBox(height: 16),
                    _field(
                      label: t(context, 'Mobile Number'),
                      hint: t(context, 'Type Number'),
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    _field(
                      label: t(context, 'City'),
                      hint: t(context, 'Select city'),
                      controller: _cityController,
                    ),
                    const SizedBox(height: 16),
                    LabeledTextArea(
                      label: t(context, 'Anything we should know?'),
                      hint: t(context, 'Type here'),
                      controller: _notesController,
                      height: 100,
                      labelStyle: AppTextStyles.formLabel,
                      hintStyle: AppTextStyles.formHint,
                      valueStyle: AppTextStyles.formValue,
                      borderColor: AppColors.formBorder,
                      labelGap: 8,
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 4),
                        child: Text(
                          _error!,
                          style: AppTextStyles.formValue.copyWith(
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: _busy ? '...' : t(context, 'Join Now'),
                      onPressed: _busy ? null : _submit,
                      loading: _busy,
                    ),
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
