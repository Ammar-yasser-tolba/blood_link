import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../screens/country/widgets/country_option_tile.dart';
import '../l10n/app_strings.dart';

/// Searchable single-choice picker used by the Language, Country and
/// Select City screens: a titled list with a search field and a confirm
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
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<String> get _visibleOptions {
    final String query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.options;
    return widget.options
        .where((String option) => option.toLowerCase().contains(query))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final List<String> options = _visibleOptions;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildTopBar(),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 20,
                        ),
                        child: _SearchField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (int index = 0; index < options.length; index++) ...<Widget>[
                        CountryOptionTile(
                          label: options[index],
                          selected: _selected == options[index],
                          onTap: () => setState(() => _selected = options[index]),
                        ),
                        const Padding(
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: 20,
                          ),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.countryListDivider,
                          ),
                        ),
                      ],
                      if (options.isEmpty)
                        Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: Text(t(context, 'No matches'))),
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
                child: Semantics(
                  button: true,
                  label: widget.confirmLabel,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _selected == null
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
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.primaryDisabled,
                        elevation: 0,
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.padded,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(
                            color: AppColors.countryButtonBottomEdge,
                            width: 1,
                          ),
                        ),
                        textStyle: AppTextStyles.primaryButton,
                      ),
                      child: Text(widget.confirmLabel),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 56,
          child: Stack(
            alignment: AlignmentDirectional.center,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14),
                  child: Semantics(
                    button: true,
                    label: t(context, 'Back'),
                    child: InkWell(
                      onTap: widget.onBack ?? () => Navigator.of(context).maybePop(),
                      borderRadius: BorderRadius.circular(24),
                      child: const Padding(
                        padding: EdgeInsetsDirectional.all(14),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Text(widget.title, style: AppTextStyles.countryTitle),
            ],
          ),
        ),
        Container(height: 1, color: AppColors.profileDivider),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        style: AppTextStyles.countrySearchText,
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: t(context, 'Search'),
          hintStyle: AppTextStyles.countrySearchText,
          prefixIcon: const Padding(
            padding: EdgeInsetsDirectional.only(start: 16),
            child: Icon(
              Icons.search_rounded,
              size: 20,
              color: AppColors.text,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 52,
            maxWidth: 52,
            minHeight: 48,
          ),
          contentPadding: const EdgeInsetsDirectional.only(end: 16),
          isDense: true,
          filled: true,
          fillColor: AppColors.countrySearchSurface,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.countrySearchEdge),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.countrySearchEdge),
          ),
        ),
      ),
    );
  }
}
