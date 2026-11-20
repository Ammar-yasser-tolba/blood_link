import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import 'country/widgets/country_option_tile.dart';

/// Country selection screen: UI only.
///
/// Back/Next callbacks are optional so navigation can be attached later
/// without changing this layout. Selection stays local to this widget.
class CountryScreen extends StatefulWidget {
  const CountryScreen({super.key, this.onBack, this.onNext});

  final VoidCallback? onBack;
  final VoidCallback? onNext;

  @override
  State<CountryScreen> createState() => _CountryScreenState();
}

class _CountryScreenState extends State<CountryScreen> {
  static const List<String> _countries = <String>[
    'United States',
    'Bangladesh',
    'India',
    'Canada',
  ];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  int? _selectedIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                      const SizedBox(height: AppSpacing.countrySearchTopGap),
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpacing.screenPadding,
                        ),
                        child: _CountrySearchField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.countrySearchListGap),
                      for (int index = 0; index < _countries.length; index++) ...<Widget>[
                        CountryOptionTile(
                          label: _countries[index],
                          selected: _selectedIndex == index,
                          onTap: () => setState(() => _selectedIndex = index),
                        ),
                        const Padding(
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.countryRowInset,
                          ),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.countryListDivider,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.screenPadding,
                  vertical: AppSpacing.countryBottomPadding,
                ),
                child: Semantics(
                  button: true,
                  label: 'Next',
                  child: SizedBox(
                    height: AppSpacing.countryButtonHeight,
                    child: ElevatedButton(
                      onPressed: widget.onNext ?? () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.padded,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.profileFieldRadius,
                          ),
                          side: const BorderSide(
                            color: AppColors.countryButtonBottomEdge,
                            width: 1,
                          ),
                        ),
                        textStyle: AppTextStyles.primaryButton,
                      ),
                      child: const Text('Next'),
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
          height: AppSpacing.countryTopBarHeight,
          child: Stack(
            alignment: AlignmentDirectional.center,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14),
                  child: Semantics(
                    button: true,
                    label: 'Back',
                    child: InkWell(
                      onTap: widget.onBack ?? () {},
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
              Text('Country', style: AppTextStyles.countryTitle),
            ],
          ),
        ),
        Container(height: 1, color: AppColors.profileDivider),
      ],
    );
  }
}

class _CountrySearchField extends StatelessWidget {
  const _CountrySearchField({required this.controller, required this.focusNode});

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.countrySearchHeight,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        obscureText: false,
        autofillHints: const <String>[],
        textAlignVertical: TextAlignVertical.center,
        style: AppTextStyles.countrySearchText,
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Search',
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
            minHeight: AppSpacing.countrySearchHeight,
          ),
          contentPadding: const EdgeInsetsDirectional.only(end: 16),
          isDense: true,
          filled: true,
          fillColor: AppColors.countrySearchSurface,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.profileFieldRadius),
            borderSide: const BorderSide(color: AppColors.countrySearchEdge),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.profileFieldRadius),
            borderSide: const BorderSide(color: AppColors.primary),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.profileFieldRadius),
            borderSide: const BorderSide(color: AppColors.countrySearchEdge),
          ),
        ),
      ),
    );
  }
}
