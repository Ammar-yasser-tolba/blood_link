import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bl_colors.dart';
import 'option_tile.dart';
import '../../l10n/app_strings.dart';
import '../../features/requests/data/services/blood_data_service.dart';
import 'bl/bl_button.dart';
import 'bl/bl_field.dart';
import 'bl/bl_top_bar.dart';

/// Searchable single-choice picker used by the Language, Governorate and
/// blood-group screens: a titled list with a search field and a confirm
/// button. Selection stays local; [onConfirm] receives the chosen option.
class OptionPickerScreen extends StatefulWidget {
  const OptionPickerScreen({
    super.key,
    required this.title,
    required this.options,
    required this.confirmLabel,
    this.initialSelection,
    this.onConfirm,
    this.onBack,
  });

  final String title;
  final List<String> options;
  final String confirmLabel;
  final String? initialSelection;
  final ValueChanged<String>? onConfirm;
  final VoidCallback? onBack;

  @override
  State<OptionPickerScreen> createState() => _OptionPickerScreenState();
}

class _OptionPickerScreenState extends State<OptionPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelection;
    // Programmatic text changes (clear button, autofill, tests) must
    // refresh the filtered list — onChanged alone misses them.
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<String> _visibleOptions(BuildContext context) {
    final String query = BloodDataService.normalizeArabic(
        _searchController.text);
    if (query.isEmpty) return widget.options;
    return widget.options.where((String option) {
      // Match BOTH the stored English value and its localized display
      // name — 'القاهرة' must find 'Cairo' in the Arabic UI.
      final String haystack = BloodDataService.normalizeArabic(
          '$option ${t(context, option)}');
      return haystack.contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final List<String> options = _visibleOptions(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            Theme.of(context).brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
        statusBarBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: c.background,
        systemNavigationBarIconBrightness:
            Theme.of(context).brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              BlTopBar(
                title: widget.title,
                onBack: widget.onBack,
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 20,
                        ),
                        child: BlSearchBar(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (int index = 0;
                          index < options.length;
                          index++) ...<Widget>[
                        OptionTile(
                          label: options[index],
                          selected: _selected == options[index],
                          onTap: () =>
                              setState(() => _selected = options[index]),
                        ),
                        const Padding(
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: 20,
                          ),
                          child: Divider(height: 1, thickness: 1),
                        ),
                      ],
                      if (options.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              t(context, 'No matches'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: c.inkMuted),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: BlButton(
                  label: widget.confirmLabel,
                  expanded: true,
                  // Confirm only when the selection is actually visible —
                  // a search filter or an initialSelection that is not in
                  // `options` must never be confirmable.
                  onPressed: (_selected == null || !options.contains(_selected))
                      ? null
                      : () {
                          // The callback decides navigation: screens that
                          // just confirm (Language, Select City) pop
                          // themselves through [onConfirm] being null or
                          // by calling maybePop; Country pushes the next
                          // step instead.
                          if (widget.onConfirm != null) {
                            widget.onConfirm!(_selected!);
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
