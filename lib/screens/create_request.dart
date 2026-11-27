import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/profile_options.dart';
import '../navigation/app_navigator.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/profile_widgets.dart';
import 'blood_request_screen.dart';

/// Blood request form. UI only: all actions stay empty until the backend task.
class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final TextEditingController _postTitleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _hospitalController = TextEditingController();
  final TextEditingController _whyController = TextEditingController();
  final TextEditingController _contactNameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();

  // The design only shows collapsed pickers; these are placeholder catalogues.
  static const List<String> _dateOptions = <String>['Select Date'];

  @override
  void dispose() {
    _postTitleController.dispose();
    _amountController.dispose();
    _hospitalController.dispose();
    _whyController.dispose();
    _contactNameController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Widget _textField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    Iterable<String>? autofillHints,
  }) {
    return LabeledTextField(
      label: label,
      hint: hint,
      controller: controller,
      compact: true,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      labelStyle: AppTextStyles.formLabel,
      hintStyle: AppTextStyles.formHint,
      valueStyle: AppTextStyles.formValue,
      borderColor: AppColors.formBorder,
      fieldHeight: AppSizes.createRequestTextFieldHeight,
      labelGap: AppSizes.createRequestLabelGap - AppSizes.createRequestTapPadding,
      tapPadding: const EdgeInsets.symmetric(
        vertical: AppSizes.createRequestTapPadding,
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String hint,
    required List<String> items,
  }) {
    return LabeledDropdownField<String>(
      label: label,
      hint: hint,
      value: null,
      items: items,
      itemLabel: (item) => item,
      onChanged: (_) {},
      height: AppSizes.createRequestDropdownHeight,
      borderRadius: 6,
      labelStyle: AppTextStyles.formLabel,
      hintStyle: AppTextStyles.formHint,
      valueStyle: AppTextStyles.formValue,
      borderColor: AppColors.formBorder,
      labelGap: AppSizes.createRequestLabelGap -
          AppSizes.createRequestDropdownTapPadding,
      chevronSize: AppSizes.createRequestChevronSize,
      chevronColor: AppColors.iconMuted,
      tapPadding: const EdgeInsets.symmetric(
        vertical: AppSizes.createRequestDropdownTapPadding,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTopBar(
              title: 'Create Request',
              height: AppSizes.createRequestTopBarHeight,
              dividerHeight: 1,
              dividerColor: AppColors.divider,
              // Existing shared 18px semibold exact-black top-bar style.
              titleStyle: AppTextStyles.notificationTopBarTitle,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  AppSizes.createRequestTopPadding,
                  AppSizes.pagePadding,
                  AppSizes.createRequestBottomPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _textField(
                      label: 'post Title',
                      hint: 'Type title',
                      controller: _postTitleController,
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestTapPadding,
                    ),
                    _dropdown(
                      label: 'Select Group',
                      hint: 'Blood group',
                      items: ProfileOptions.bloodGroups,
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestDropdownTapPadding,
                    ),
                    _textField(
                      label: 'Amount of Request Blood',
                      hint: 'Type how much',
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestTapPadding,
                    ),
                    _dropdown(
                      label: 'Date',
                      hint: 'Select Date',
                      items: _dateOptions,
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestDropdownTapPadding,
                    ),
                    _textField(
                      label: 'Hospital Name',
                      hint: 'Select Date',
                      controller: _hospitalController,
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestTapPadding,
                    ),
                    LabeledTextArea(
                      label: 'Why do you need blood?',
                      hint: 'Type why',
                      controller: _whyController,
                      height: AppSizes.createRequestTextAreaHeight,
                      labelStyle: AppTextStyles.formLabel,
                      hintStyle: AppTextStyles.formHint,
                      valueStyle: AppTextStyles.formValue,
                      borderColor: AppColors.formBorder,
                      labelGap: AppSizes.createRequestLabelGap,
                      textInputAction: TextInputAction.newline,
                    ),
                    const SizedBox(height: AppSizes.createRequestFieldGap),
                    _textField(
                      label: 'Contact person Name',
                      hint: 'Type name',
                      controller: _contactNameController,
                      autofillHints: const <String>[AutofillHints.name],
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestTapPadding,
                    ),
                    _textField(
                      label: 'Mobile number',
                      hint: 'Type mobile number',
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const <String>[
                        AutofillHints.telephoneNumber,
                      ],
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestTapPadding,
                    ),
                    _dropdown(
                      label: 'Country',
                      hint: 'Select country',
                      items: ProfileOptions.countries,
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestFieldGap -
                          AppSizes.createRequestDropdownTapPadding,
                    ),
                    _dropdown(
                      label: 'City',
                      hint: 'Select city',
                      items: ProfileOptions.citiesFor(
                        ProfileOptions.countries.first,
                      ),
                    ),
                    const SizedBox(
                      height: AppSizes.createRequestButtonGap -
                          AppSizes.createRequestDropdownTapPadding,
                    ),
                    PrimaryButton(
                      label: 'Get Started',
                      // Flow: submit -> Blood Request list (15).
                      onPressed: () => AppNavigator.push(
                        context,
                        const BloodRequestScreen(),
                      ),
                      height: AppSizes.createRequestButtonHeight,
                      borderRadius: 6,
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
