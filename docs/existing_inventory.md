# Existing inventory

Reusable pieces already in the project. Check this file before creating anything new.

## Screens
- `lib/screens/login_screen.dart` — Login (entry screen, Mobile + Password, social buttons, links to Forgot Password / Sign Up; valid login opens Home).
- `lib/screens/sign_up.dart` — Sign Up (Name + Mobile + Password, social buttons, back to Login; valid sign up opens Profile Setup step 1).
- `lib/screens/forget_password.dart` — Forget Password (Mobile field, Send -> Verification Code).
- `lib/screens/verification_code.dart` — Verification Code (5-box OTP input, resend text, Verify).
- `lib/screens/home/home_screen.dart` — Home (header, search, promo banner, activity/blood-group grids, recently viewed, contribution, recent posts, bottom nav).
- `lib/screens/profile_setup/profile_setup_step1_screen.dart` — Profile Setup 1 (name, mobile, blood group, country, city).
- `lib/screens/profile_setup/profile_setup_step2_screen.dart` — Profile Setup 2 (date of birth, age, gender, donate preference, about).
- `lib/screens/profile_setup/profile_setup_step3_screen.dart` — Profile Setup 3 (avatar upload placeholder, Home button).
- `lib/screens/donate_us_screen.dart` — Donate Us (title, red donation card, contact lines, four donor cards).
- `lib/screens/country_screen.dart` — Country (centred title, search field, four selectable country rows, pinned red Next button; UI-only callbacks).
- `lib/screens/delete_account_screen.dart` — Delete Account (dimmed Settings page + white Yes/No confirmation dialog).
- `lib/screens/logout_screen.dart` — Logout (dimmed Settings page + white Cancel/Logout confirmation dialog).

## Widgets
- `lib/widgets/auth_widgets.dart` — `AuthTopBar` back arrow + optional title + full-width divider.
- `lib/widgets/auth_widgets.dart` — `LabeledTextField` label, hint, controller, error text, obscure, keyboard type, input formatters.
- `lib/widgets/auth_widgets.dart` — `PrimaryButton` full-width red 48px button.
- `lib/widgets/auth_widgets.dart` — `SocialButtonsRow` Facebook + Google buttons (private `_SocialButton`).
- `lib/widgets/auth_widgets.dart` — `OrDivider` line + centered label + line.
- `lib/widgets/auth_widgets.dart` — `BottomLinkRow` centered question + tappable action label.
- `lib/screens/verification_code.dart` — `_OtpInputRow` (private) 5-digit OTP boxes with auto-advance/backspace.
- `lib/screens/home/widgets/` — `HomeHeader`, `HomeBottomNav`, `HomePromoBanner`, `HomeSectionHeader`, `ActivityCard`, `BloodGroupChip`, `ContributionTile`, `RecentlyViewedCard`, `RecentPostCard`.
- `lib/screens/profile_setup/widgets/` — `ProfileSetupPage` (shared layout/header/footer), `ProfileSetupAvatarHeader`.
- `lib/widgets/app_text_field.dart` — `AppTextField` labelled profile text field (single/multiline).
- `lib/widgets/app_dropdown_field.dart` — `AppDropdownField<T>` labelled dropdown.
- `lib/widgets/app_picker_field.dart` — `AppPickerField` labelled tappable field with trailing icon (date).
- `lib/widgets/app_primary_button.dart` — `AppPrimaryButton` red button with disabled state and optional inline loading spinner.
- `lib/widgets/app_search_field.dart` — `AppSearchField` rounded home search field.
- `lib/widgets/blood_drop.dart` — `BloodDrop` custom-painted droplet with optional label.
- `lib/widgets/blood_activity_icon.dart` — `BloodActivityIcon` custom-painted activity artwork.
- `lib/widgets/dashed_border_box.dart` — `DashedBorderBox` dashed rounded upload box.
- `lib/screens/donate_us/widgets/donation_info_card.dart` — `DonationInfoCard` red info card with blood-drop placeholder and contact rows.
- `lib/screens/donate_us/widgets/donor_card.dart` — `DonorCard` avatar/name/phone row with placeholder avatar.
- `lib/widgets/common/app_feedback.dart` — shared `FullScreenLoader`, `ErrorView`, `EmptyStateView`, `showConfirmDialog`, `showAppSnackBar`.
- `lib/screens/country/widgets/country_option_tile.dart` — `CountryOptionTile` radio + label row with selected/unselected visual state.
- `lib/screens/settings/widgets/settings_row.dart` — `SettingsRow` labelled tappable settings row with optional trailing control/divider.
- `lib/screens/settings/widgets/settings_page_content.dart` — `SettingsPageContent` shared dimmed Settings page layout (title, back button, six rows).
- `lib/screens/settings/widgets/confirmation_dialog.dart` — `SettingsConfirmationDialog` shared white confirmation panel with outlined left / solid red right actions.

## Controllers / state
- `lib/core/auth_form_controller.dart` — `AuthFormController` name/mobile/password controllers + errors + `validate()` + `dispose()`.
- `lib/providers/user_provider.dart` — `UserProvider` (ChangeNotifier) single app-wide user state.
- `lib/models/user_model.dart` — `UserModel` user data, `age`, completeness flags, `copyWith`.

## Validation
- `lib/core/app_validators.dart` — `AppValidators.name`, `.mobile`, `.password` (pure Dart, return error string or null).

## Styles / constants
- `lib/core/app_colors.dart` — single `AppColors` palette (auth + home/profile + Donate Us + Country tokens; `hintSecondary` is the profile/search grey).
- `lib/core/theme/app_colors.dart` — compatibility export of `core/app_colors.dart`.
- `lib/core/theme/app_text_styles.dart` — `AppTextStyles` DM Sans typography tokens (includes Donate Us and Country tokens).
- `lib/core/theme/app_theme.dart` — `buildAppTheme()` Material 3 theme applied only to home/profile routes.
- `lib/core/constants/app_spacing.dart` — `AppSpacing` layout measurements (includes Country screen metrics).
- `lib/core/constants/blood_groups.dart` — `bloodGroups` list.
- `lib/core/constants/profile_options.dart` — gender/donate/country/city option lists.
- `lib/core/constants/profile_setup_copy.dart` — profile setup subtitle copy.
- `lib/core/utils/date_formatter.dart` — `formatProfileDate` (`02 Aug 1920`).
- `lib/routes/app_routes.dart` — single named-route table for all screens.
- `lib/routes/app_route_names.dart` — single source of truth for route name constants.
- `assets/fonts/DMSans.ttf` — DM Sans variable font used by the new screens.
- `AppColors.dialogScrim`, `AppTextStyles.dialogTitle/dialogMessage/dialogButton/settingsTitle/settingsRowLabel`, `AppSpacing.settings*/dialog*` — shared Settings/confirmation tokens added in this task.

