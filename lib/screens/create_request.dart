import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/blood_groups.dart';
import '../core/constants/profile_options.dart';
import '../core/theme/bl_colors.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/blood_data_provider.dart';
import '../widgets/bl/bl_button.dart';
import '../widgets/bl/bl_field.dart';
import '../widgets/bl/bl_top_bar.dart';
import 'blood_request_screen.dart';

/// Blood request form (flow 23, edit mode on Post Details).
///
/// All validation and submit logic unchanged — only the widgets moved to
/// the Bl* design system.
class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key, this.request});

  /// When set the form edits THIS request (owner manage row -> Edit):
  /// fields are prefilled and saving updates the same document.
  final BloodRequestModel? request;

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

  // Dropdown selections are kept in state so the chosen value is committed
  // and visible on the field.
  String? _bloodGroup;
  String? _date;
  String? _country;
  String? _city;
  String _urgency = 'Normal';
  bool _busy = false;
  String? _error;

  /// Needed-by date carried over from the edited request — used when its
  /// label falls outside the generated 14-day options.
  DateTime? _neededByOverride;

  bool get _isEdit => widget.request != null;

  @override
  void initState() {
    super.initState();
    final BloodRequestModel? r = widget.request;
    if (r == null) return;
    _postTitleController.text = r.title;
    _amountController.text = r.amount ?? '';
    _hospitalController.text = r.hospitalName ?? '';
    _whyController.text = r.description ?? '';
    _contactNameController.text = r.contactName ?? '';
    _mobileController.text = r.phone ?? '';
    _bloodGroup = r.bloodType;
    _neededByOverride = r.neededBy;
    _date = r.neededBy != null ? _formatDate(r.neededBy!) : null;
    _urgency = r.isUrgent ? 'Urgent' : 'Normal';
    // Country isn't stored on requests — recover it from the city catalogue.
    final String? city = r.city;
    if (city != null) {
      for (final String c in profileCountryOptions) {
        if (profileCitiesFor(c).contains(city)) {
          _country = c;
          _city = city;
          break;
        }
      }
    }
  }

  /// Date dropdown items: the generated next-14-days plus the edited
  /// request's own neededBy label when it falls outside that window.
  List<String> get _dateItems {
    final List<String> items = List<String>.of(_dateOptions);
    if (_date != null && !items.contains(_date)) items.add(_date!);
    return items;
  }

  DateTime? _resolveNeededBy() {
    if (_date == null) return null;
    if (_neededByOverride != null &&
        _date == _formatDate(_neededByOverride!)) {
      return _neededByOverride;
    }
    return _parseDate(_date!);
  }

  /// Placeholder date catalogue (next occurrences of today).
  static List<String> get _dateOptions {
    final DateTime now = DateTime.now();
    return <String>[
      for (int i = 0; i < 14; i++)
        _formatDate(DateTime(now.year, now.month, now.day + i)),
    ];
  }

  static String _formatDate(DateTime date) {
    const List<String> months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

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

  Widget _dropdown({
    required String label,
    required String hint,
    required List<String> items,
    String? value,
    required ValueChanged<String> onChanged,
  }) {
    return BlDropdownField<String>(
      label: label,
      hint: hint,
      items: items,
      value: value,
      onChanged: (String? v) {
        if (v != null) onChanged(v);
      },
    );
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (_postTitleController.text.trim().isEmpty ||
        _bloodGroup == null ||
        _mobileController.text.trim().isEmpty) {
      setState(() => _error = t(context, 'Please fill the required fields.'));
      return;
    }
    setState(() => _busy = true);
    if (_isEdit) {
      final bool ok = await context.read<BloodDataProvider>().updateRequest(
            widget.request!.id ?? '',
            title: _postTitleController.text.trim(),
            bloodType: _bloodGroup!,
            amount: _amountController.text.trim(),
            hospitalName: _hospitalController.text.trim(),
            neededBy: _resolveNeededBy(),
            city: _city,
            contactName: _contactNameController.text.trim(),
            phone: _mobileController.text.trim(),
            description: _whyController.text.trim(),
            urgency: _urgency == 'Urgent' ? 'urgent' : 'normal',
          );
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) {
        setState(() => _error = t(context, 'Could not save the request. Try again.'));
        return;
      }
      // Back to Post Details — the live stream shows the edit immediately.
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        AppNavigator.pushReplacement(context, const BloodRequestScreen());
      }
      return;
    }
    final String? id = await context.read<BloodDataProvider>().createRequest(
          title: _postTitleController.text.trim(),
          bloodType: _bloodGroup!,
          amount: _amountController.text.trim(),
          hospitalName: _hospitalController.text.trim(),
          date: _resolveNeededBy(),
          city: _city,
          contactName: _contactNameController.text.trim(),
          phone: _mobileController.text.trim(),
          description: _whyController.text.trim(),
          ownerName: context.read<UserProvider>().user.name,
          urgency: _urgency == 'Urgent' ? 'urgent' : 'normal',
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) {
      setState(() => _error = t(context, 'Could not save the request. Try again.'));
      return;
    }
    // Flow: submit -> Blood Request list (15); the new request appears at
    // the top via the live Firestore stream. pushReplacement so Back does
    // not return to the already-submitted form.
    AppNavigator.pushReplacement(context, const BloodRequestScreen());
  }

  static DateTime? _parseDate(String label) {
    final DateTime now = DateTime.now();
    final int index = _dateOptions.indexOf(label);
    if (index < 0) return null;
    return DateTime(now.year, now.month, now.day + index);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Create Request')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  BlTextField(
                    label: t(context, 'post Title'),
                    hint: t(context, 'Type title'),
                    controller: _postTitleController,
                  ),
                  const SizedBox(height: 16),
                  _dropdown(
                    label: t(context, 'Select Group'),
                    hint: t(context, 'Blood group'),
                    items: bloodGroups,
                    value: _bloodGroup,
                    onChanged: (String value) =>
                        setState(() => _bloodGroup = value),
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Amount of Request Blood'),
                    hint: t(context, 'Type how much'),
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  _dropdown(
                    label: t(context, 'Date'),
                    hint: t(context, 'Select Date'),
                    items: _dateItems,
                    value: _date,
                    onChanged: (String value) =>
                        setState(() => _date = value),
                  ),
                  const SizedBox(height: 16),
                  _dropdown(
                    label: t(context, 'Urgency'),
                    hint: t(context, 'Select'),
                    items: const <String>['Normal', 'Urgent'],
                    value: _urgency,
                    onChanged: (String value) =>
                        setState(() => _urgency = value),
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Hospital Name'),
                    hint: t(context, 'Type hospital'),
                    controller: _hospitalController,
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Why do you need blood?'),
                    hint: t(context, 'Type why'),
                    controller: _whyController,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Contact person Name'),
                    hint: t(context, 'Type name'),
                    controller: _contactNameController,
                    autofillHints: const <String>[AutofillHints.name],
                  ),
                  const SizedBox(height: 16),
                  BlTextField(
                    label: t(context, 'Mobile number'),
                    hint: t(context, 'Type mobile number'),
                    controller: _mobileController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    autofillHints: const <String>[
                      AutofillHints.telephoneNumber,
                    ],
                  ),
                  const SizedBox(height: 16),
                  _dropdown(
                    label: t(context, 'Country'),
                    hint: t(context, 'Select country'),
                    items: profileCountryOptions,
                    value: _country,
                    onChanged: (String value) => setState(() {
                      _country = value;
                      _city = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  _dropdown(
                    label: t(context, 'City'),
                    hint: t(context, 'Select city'),
                    items: profileCitiesFor(
                      _country ?? profileCountryOptions.first,
                    ),
                    value: _city,
                    onChanged: (String value) =>
                        setState(() => _city = value),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: c.danger),
                      ),
                    ),
                  BlButton(
                    label: _busy
                        ? '...'
                        : (_isEdit
                            ? t(context, 'Save changes')
                            : t(context, 'Get Started')),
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
