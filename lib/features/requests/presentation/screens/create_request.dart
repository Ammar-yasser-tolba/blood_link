import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/blood_groups.dart';
import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/blood_request_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../data/services/blood_data_provider.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_chips.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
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
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _campaignGoalController =
      TextEditingController();

  /// Campaigns are requests with a unit goal (F2).
  bool _isCampaign = false;

  /// Medical report photos (F14): newly picked local files plus the
  /// existing URLs when editing. Up to 3 attachments.
  final ImagePicker _imagePicker = ImagePicker();
  final List<XFile> _reportPhotos = <XFile>[];
  List<String> _existingReportUrls = const <String>[];
  static const int _maxReportPhotos = 3;

  /// Selected tags, stored normalized with a single leading '#'.
  final List<String> _tags = <String>[];

  // Dropdown selections are kept in state so the chosen value is committed
  // and visible on the field.
  String? _bloodGroup;
  String? _date;
  String? _city;
  String _urgency = 'Normal';

  /// T9: 'Personal' (public) or 'Hospital' — hospital requests require the
  /// hospital name and show a verified-style chip on cards/details.
  String _requestType = 'Personal';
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
    _tags.addAll(r.tags);
    _neededByOverride = r.neededBy;
    _date = r.neededBy != null ? _formatDate(r.neededBy!) : null;
    _urgency = r.isUrgent ? 'Urgent' : 'Normal';
    _requestType = r.isHospital ? 'Hospital' : 'Personal';
    _isCampaign = r.isCampaign;
    _existingReportUrls = List<String>.of(r.reportImageUrls);
    if (r.campaignGoal != null) {
      _campaignGoalController.text = '${r.campaignGoal}';
    }
    // The request city is an Egyptian governorate from the shared list.
    final String? city = r.city;
    if (city != null && profileGovernorates.contains(city)) {
      _city = city;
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
    _tagController.dispose();
    _campaignGoalController.dispose();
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

  /// Normalizes a raw tag to '#name' (single leading '#', trimmed). Returns
  /// null for empty input. Capped at 40 chars so a pasted paragraph can't
  /// become a tag and pollute the tag catalogue.
  static String? _normalizeTag(String raw) {
    final String clean = raw.trim().replaceAll('#', '').trim();
    if (clean.isEmpty) return null;
    final String capped =
        clean.length > 40 ? clean.substring(0, 40).trimRight() : clean;
    return capped.isEmpty ? null : '#$capped';
  }

  static String _tagKey(String tag) =>
      tag.replaceAll('#', '').trim().toLowerCase();

  void _toggleTag(String tag) {
    setState(() {
      final String? normalized = _normalizeTag(tag);
      if (normalized == null) return;
      final int index = _tags.indexWhere(
          (String t) => _tagKey(t) == _tagKey(normalized));
      if (index >= 0) {
        _tags.removeAt(index);
      } else if (_tags.length < 10) {
        _tags.add(normalized);
      }
    });
  }

  void _addCustomTag() {
    final String? normalized = _normalizeTag(_tagController.text);
    if (normalized == null) return;
    _tagController.clear();
    setState(() {
      if (!_tags.any((String t) => _tagKey(t) == _tagKey(normalized)) &&
          _tags.length < 10) {
        _tags.add(normalized);
      }
    });
  }

  Future<void> _pickReportPhotos() async {
    try {
      final List<XFile> picked = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked.isEmpty || !mounted) return;
      setState(() {
        final int room =
            _maxReportPhotos - _existingReportUrls.length - _reportPhotos.length;
        if (room > 0) {
          _reportPhotos.addAll(picked.take(room));
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context, 'Could not pick the photo. Try again.')),
        ));
      }
    }
  }

  /// Uploads picked report photos to Storage under the request and
  /// returns their download URLs (existing URLs are kept separately).
  Future<List<String>> _uploadReportPhotos(String requestId) async {
    if (_reportPhotos.isEmpty) return const <String>[];
    final List<String> urls = <String>[];
    // Timestamped names: report paths are create-only in Storage rules,
    // so an edit must never reuse an existing object's path.
    final String stamp =
        DateTime.now().millisecondsSinceEpoch.toString();
    for (int i = 0; i < _reportPhotos.length; i++) {
      try {
        final Reference ref = FirebaseStorage.instance
            .ref('request_reports/$requestId/${stamp}_$i.jpg');
        // Explicit content type — the plugin doesn't reliably send
        // image/* on Android, and storage.rules rejects anything else.
        await ref.putFile(
          File(_reportPhotos[i].path),
          SettableMetadata(contentType: 'image/jpeg'),
        );
        urls.add(await ref.getDownloadURL());
      } catch (e) {
        debugPrint('report photo upload failed: $e');
      }
    }
    return urls;
  }

  Future<void> _submit() async {
    // Synchronous re-entry guard: the button only disables after the
    // setState rebuild, so a fast double-tap would otherwise run the
    // whole create/update twice (duplicate docs + notifications).
    if (_busy) return;
    setState(() => _error = null);
    if (_postTitleController.text.trim().isEmpty ||
        _bloodGroup == null ||
        _mobileController.text.trim().isEmpty) {
      setState(() => _error = t(context, 'Please fill the required fields.'));
      return;
    }
    // Amount must be a positive whole number (1 or more).
    final String amountText = _amountController.text.trim();
    final int? amount = int.tryParse(amountText);
    if (amountText.isEmpty || amount == null || amount < 1) {
      setState(
          () => _error = t(context, 'Enter a valid amount (1 or more).'));
      return;
    }
    int? campaignGoal;
    if (_isCampaign) {
      campaignGoal =
          int.tryParse(_campaignGoalController.text.trim());
      // Rules cap campaignGoal at 100000 — validate here so an
      // oversized goal shows a field error instead of a silent
      // PERMISSION_DENIED on submit.
      if (campaignGoal == null || campaignGoal < 1 || campaignGoal > 100000) {
        setState(() => _error =
            t(context, 'Enter a valid campaign goal (1 - 100000).'));
        return;
      }
    }
    // T9: hospital requests must name the issuing hospital.
    if (_requestType == 'Hospital' &&
        _hospitalController.text.trim().isEmpty) {
      setState(() => _error =
          t(context, 'Hospital name is required for hospital requests.'));
      return;
    }
    setState(() => _busy = true);
    if (_isEdit) {
      final String requestId = widget.request!.id ?? '';
      // A missing/empty id would upload to 'request_reports//' — skip
      // photo upload entirely rather than writing to a garbage path.
      final List<String> uploaded = requestId.isEmpty
          ? const <String>[]
          : await _uploadReportPhotos(requestId);
      final List<String> allUrls =
          <String>[..._existingReportUrls, ...uploaded];
      if (!mounted) return;
      // Partial upload failure must not be silent — the request saves
      // but some picked photos are missing.
      if (uploaded.length < _reportPhotos.length && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context,
              'Some report photos could not be uploaded.')),
        ));
      }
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
            tags: List<String>.of(_tags),
            isCampaign: _isCampaign,
            campaignGoal: campaignGoal,
            reportImageUrls: allUrls,
            requestType:
                _requestType == 'Hospital' ? 'hospital' : 'public',
            ownerName: context.read<UserProvider>().user.name,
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
        // allGroups: the list defaults to 'B+' — an edited request of any
        // other group would be hidden right after saving.
        AppNavigator.pushReplacement(
            context, const BloodRequestScreen(allGroups: true));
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
          tags: List<String>.of(_tags),
          isCampaign: _isCampaign,
          campaignGoal: campaignGoal,
          requestType: _requestType == 'Hospital' ? 'hospital' : 'public',
        );
    if (!mounted) return;
    if (id == null) {
      setState(() => _busy = false);
      setState(() => _error = t(context, 'Could not save the request. Try again.'));
      return;
    }
    // Upload report photos under the new request, then store their URLs.
    if (_reportPhotos.isNotEmpty) {
      final List<String> urls = await _uploadReportPhotos(id);
      if (!mounted) return;
      if (urls.isNotEmpty) {
        final bool attached = await context
            .read<BloodDataProvider>()
            .attachReportImages(id, urls);
        // The request is already created — a failed attach must not be
        // silent, or the user believes photos were saved when they weren't.
        if (!attached && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(context,
                'Request saved, but the report photos could not be attached.')),
          ));
        }
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    // Flow: submit -> Blood Request list (15); the new request appears at
    // the top via the live Firestore stream. pushReplacement so Back does
    // not return to the already-submitted form. allGroups: the list
    // defaults to 'B+' which would hide the request just created.
    AppNavigator.pushReplacement(
        context, const BloodRequestScreen(allGroups: true));
  }

  Widget _buildReportPhotosSection(BlColors c, TextTheme tt) {
    final bool canAdd =
        _existingReportUrls.length + _reportPhotos.length < _maxReportPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          t(context, 'Medical report (optional)').toUpperCase(),
          style: tt.labelMedium?.copyWith(
            color: c.ink,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          t(context, 'Attach up to 3 photos of the medical report.'),
          style: tt.bodySmall?.copyWith(color: c.hint),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (int i = 0; i < _existingReportUrls.length; i++)
              _reportThumb(
                child: Image.network(
                  _existingReportUrls[i],
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(Icons.broken_image,
                      color: c.hint),
                ),
                // Disabled while submitting — mutating the lists
                // mid-upload shifts indices and silently drops photos.
                onRemove: _busy
                    ? null
                    : () => setState(() =>
                        _existingReportUrls.removeAt(i)),
                c: c,
              ),
            for (int i = 0; i < _reportPhotos.length; i++)
              _reportThumb(
                child: Image.file(File(_reportPhotos[i].path),
                    fit: BoxFit.cover),
                onRemove: _busy
                    ? null
                    : () =>
                        setState(() => _reportPhotos.removeAt(i)),
                c: c,
              ),
            if (canAdd)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _busy ? null : _pickReportPhotos,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.fieldBorder),
                  ),
                  child: Icon(Icons.add_a_photo_outlined,
                      color: c.crimson, size: 26),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _reportThumb({
    required Widget child,
    required VoidCallback? onRemove,
    required BlColors c,
  }) {
    return Stack(
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 72, height: 72, child: child),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: context.bl.scrim,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.close,
                  size: 14, color: context.bl.onPrimary),
            ),
          ),
        ),
      ],
    );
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
    final TextTheme tt = Theme.of(context).textTheme;
    final List<({String title, int count})> tagCatalogue =
        context.watch<BloodDataProvider>().allTags;
    final Set<String> catalogueKeys = tagCatalogue
        .map((({String title, int count}) e) => _tagKey(e.title))
        .toSet();
    // Selected tags that are not in the catalogue (custom ones) still show
    // as removable chips.
    final List<String> customSelected = _tags
        .where((String tag) => !catalogueKeys.contains(_tagKey(tag)))
        .toList();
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
                  // T9: personal vs hospital-issued request.
                  _dropdown(
                    label: t(context, 'Request type'),
                    hint: t(context, 'Select'),
                    items: const <String>['Personal', 'Hospital'],
                    value: _requestType,
                    onChanged: (String value) =>
                        setState(() => _requestType = value),
                  ),
                  const SizedBox(height: 16),
                  // Campaign mode: the request gets a unit goal and shows
                  // progress on the Campaigns screens.
                  BlCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: <Widget>[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            t(context, 'Make it a campaign'),
                            style: tt.bodyLarge?.copyWith(color: c.ink),
                          ),
                          subtitle: Text(
                            t(context,
                                'Show a unit goal and collect pledges publicly'),
                            style: tt.bodySmall?.copyWith(color: c.hint),
                          ),
                          value: _isCampaign,
                          activeThumbColor: c.crimson,
                          onChanged: (bool v) =>
                              setState(() => _isCampaign = v),
                        ),
                        if (_isCampaign) ...<Widget>[
                          const SizedBox(height: 4),
                          BlTextField(
                            label: t(context, 'Campaign goal (units)'),
                            hint: t(context, 'Type the unit goal'),
                            controller: _campaignGoalController,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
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
                  _buildReportPhotosSection(c, tt),
                  const SizedBox(height: 16),
                  Text(
                    t(context, 'Tags').toUpperCase(),
                    style: tt.labelMedium?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final ({String title, int count}) e
                          in tagCatalogue)
                        BlTagChip(
                          label: e.title,
                          selected: _tags.any((String tag) =>
                              _tagKey(tag) == _tagKey(e.title)),
                          onTap: () => _toggleTag(e.title),
                        ),
                      for (final String tag in customSelected)
                        BlTagChip(
                          label: tag,
                          selected: true,
                          onTap: () => _toggleTag(tag),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  BlTextField(
                    hint: t(context, 'Add a tag'),
                    controller: _tagController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addCustomTag(),
                    suffixIcon: IconButton(
                      icon: Icon(Icons.add, size: 20, color: c.hint),
                      tooltip: t(context, 'Add a tag'),
                      onPressed: _addCustomTag,
                    ),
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
                    label: t(context, 'Governorate'),
                    hint: t(context, 'Select governorate'),
                    items: profileGovernorates,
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
                        ? t(context, 'Saving…')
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
