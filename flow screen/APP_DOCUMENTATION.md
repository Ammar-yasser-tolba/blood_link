# Blood Link — App Documentation

Everything a developer needs to plan a Firebase integration without reading
the code first. Screen numbers (00–51) refer to the flow map in
`flow screen/flow_map.txt`.

---

## 1. PROJECT FACTS

- **App name**: `blood_link` (display title in `MaterialApp`: "Blood Link")
- **Android applicationId / namespace**: `com.yourname.blood_link`
  (`android/app/build.gradle.kts`)
- **iOS bundle id**: `com.yourname.bloodLink`
  (`ios/Runner.xcodeproj/project.pbxproj`)
- **Flutter**: 3.47.1 stable · **Dart**: 3.13.1
- **pubspec.yaml dependencies**:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  cupertino_icons: ^1.0.8
  flutter_svg: ^2.3.0
  smooth_page_indicator: ^3.0.0
  provider: ^6.1.5
  shared_preferences: ^2.5.6

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
```

- Custom font: `DMSans` (`assets/fonts/DMSans.ttf`), declared in pubspec.
- Assets: `assets/images/`, `assets/images/Icons/`, `assets/images/photos/`,
  `assets/logo/`, `assets/welcome_images/`.
- Entry point: `lib/main.dart` → `BloodLink` → `MaterialApp(home: SplashScreen(),
  locale: LocaleProvider.locale)` wrapped in `MultiProvider` with
  `ChangeNotifierProvider<UserProvider>` and `ChangeNotifierProvider<LocaleProvider>`.
- Localization: `flutter_localizations` delegates + `lib/l10n/app_strings.dart`
  (English→Arabic table, `t(context, '...')` helper); Arabic runs RTL via
  `GlobalWidgetsLocalizations`/`GlobalMaterialLocalizations`.
- Assets: `assets/images/`, `assets/images/Icons/`, `assets/images/photos/`,
  `assets/logo/`, `assets/welcome_images/`, `assets/recent_post/` (recent-post
  card images recent1..3.png).

---

## 2. FOLDER STRUCTURE

```
lib/
├── main.dart                  App entry; provides UserProvider, sets theme, opens SplashScreen
├── l10n/                      app_strings.dart — en→ar string table + t() helper
├── services/                  Data-access layer (Firebase-ready; see §7)
│   ├── app_prefs.dart         SharedPreferences helper (single access point)
│   ├── blood_data_service.dart Mock blood requests/donors/tags/search
│   ├── notification_service.dart  Mock notifications
│   ├── chat_service.dart      Mock conversations/messages
│   ├── directory_service.dart Mock ambulances + organizations
│   └── content_service.dart   Mock FAQ/blog/volunteers/supporters
├── core/                      Shared non-UI code: two style systems + helpers
│   ├── app_colors.dart        OLD palette (AppColors) used by most screens
│   ├── app_sizes.dart         OLD size tokens (AppSizes)
│   ├── app_dimens.dart        OLD size tokens (AppDimens)
│   ├── app_text_styles.dart   OLD text styles (AppTextStyles)
│   ├── app_validators.dart    Form validators (mobile, etc.)
│   ├── auth_form_controller.dart  Shared name/mobile/password controllers + validation for auth screens
│   ├── auth_session.dart      "logged in" flag, backed by AppPrefs (persisted)
│   ├── text_controller_sync.dart  Syncs a TextEditingController with provider state
│   ├── donor_model.dart       DonorModel (name, phoneNumber, bloodGroup)
│   ├── profile_options.dart   Country/city/blood-group option lists (OLD set)
│   ├── constants/             NEW style data: app_spacing, blood_groups, profile_options, profile_setup_copy
│   ├── theme/                 NEW theme: app_colors, app_text_styles, app_theme (buildAppTheme)
│   └── utils/date_formatter.dart  formatProfileDate helper
├── models/                    Data classes (see §5)
├── providers/                 user_provider.dart + locale_provider.dart (ChangeNotifiers)
├── navigation/                app_navigator.dart — the ONLY navigation helper
├── screens/                   One file per screen (see §3); subfolders hold screen-local widgets
│   ├── home/                  Home screen + its private widgets + static content lists
│   ├── profile_setup/         3-step profile setup + shared page/avatar widgets
│   ├── country/widgets/       country_option_tile.dart (used by OptionPickerScreen)
│   ├── donate_us/widgets/     donation_info_card.dart, donor_card.dart
│   └── settings/widgets/      settings_row.dart, settings_page_content.dart, confirmation_dialog.dart
└── widgets/                   Shared widgets used by 2+ screens (see §4)
```

Two style systems coexist: older screens use `core/app_*` tokens; newer screens
(home, profile setup, country, delete/logout overlays, donate-us top area) use
`core/theme` + `core/constants`. `AppNavigator.pushThemed` wraps a screen in
`buildAppTheme()` for the themed ones.

---

## 3. SCREENS

Flow order. "Data" = what is displayed and where it comes from today.

### 00 Splash — `lib/screens/splash_screen.dart` `SplashScreen`
Logo + 2 s timer, then: `AuthSession.isLoggedIn` → `HomeScreen` (reset stack);
otherwise → `Welcome` (onboarding). No user input.

### 02–04 Onboarding — `lib/screens/welcome_screen.dart` `Welcome`
3-page `PageView` (images + title + description, hard-coded in file via
`OnboardingModel` list). Skip button and last-page "Get Started"
(`widgets/elevated_button_widget.dart` `CustomElevatedButton`) → `LoginScreen`
(replace). Data: hard-coded.

### 05 Sign In — `lib/screens/login_screen.dart` `LoginScreen`
Mobile + password fields (`AuthFormController`), Forgot Password link, Login
button, social buttons row (placeholders), Sign Up link.
- Login → `AuthSession.signIn` (accepts any non-empty input — TODO backend) →
  `HomeScreen` (reset stack).
- Forgot Password → `ForgetPasswordScreen`. Signup link → `SignUpScreen`.
- Mobile field writes `UserProvider.updateProfile(mobile:)` on change.

### 06 Sign Up — `lib/screens/sign_up.dart` `SignUpScreen`
Name + mobile + password. Sign Up → `AuthSession.signUp` → saves name+mobile to
provider → `VerificationCodeScreen`. "Already have an account? Login" → pop.

### 07 Verification Code — `lib/screens/verification_code.dart` `VerificationCodeScreen`
Shows `user.mobile` from provider; 5-box OTP input (`_OtpInputRow`), static
"Resend code in 04:24" text, Resend link (no-op), Verify button.
- `forPasswordReset == false` (default, from Sign Up): Verify →
  `ProfileSetupStep1Screen`.
- `forPasswordReset == true` (from Forget Password): Verify → pop back to Sign In.

### 08 Forget Password — `lib/screens/forget_password.dart` `ForgetPasswordScreen`
Mobile field validated by `AppValidators.mobile`; Send → saves mobile →
`VerificationCodeScreen(forPasswordReset: true)`.

### 09–10 Profile step 1 — `lib/screens/profile_setup/profile_setup_step1_screen.dart`
Name, mobile, blood group, country, city fields bound to `UserProvider`
(`updateProfile`). Next enabled only when `user.isPersonalInfoComplete` → step 2.

### 11–12 Profile step 2 — `lib/screens/profile_setup/profile_setup_step2_screen.dart`
Date-of-birth picker (`showDatePicker`), age label, gender dropdown,
"I Want to donate blood" Yes/No, about-yourself text area. Skip → step 3.
Next enabled when `user.isBasicInfoComplete` → step 3.

### 13 Profile step 3 — `lib/screens/profile_setup/profile_setup_step3_screen.dart`
Avatar upload box (tap is a no-op placeholder — needs image picker/backend).
Skip or Home → `HomeScreen` (reset stack). Home button enabled only when a
custom avatar is set (`user.hasCustomAvatar`).

### 14 Home — `lib/screens/home/home_screen.dart` `HomeScreen`
Header (avatar, name, "Donate Blood: On/Off" from provider, mail icon → Inbox,
bell icon → Notification, search field submit → SearchResults), promo banner,
"Activity As" 4 cards, "Blood Group" 8 chips, "Recently Viewed" cards,
"Our Contribution" tiles, "Recent Post" horizontal cards, bottom nav.
- Activity cards (order): Blood Donor → `BloodDonorScreen` (19); Blood Recepent
  → `BloodRequestScreen` (15); Create Post → `CreateRequestScreen` (23);
  Blood Given → `CreateDonorBloodScreen` (31).
- Blood-group chip → `DonorSearchResultsScreen` (25). Recently Viewed card →
  `PostDetailsScreen` (16). Recent Post card → `BlogScreen` (41).
- Avatar → `MoreScreen` (29). Bottom nav: Home (stay) / Search → `SearchScreen`
  / More → `MoreScreen`.
- All list content hard-coded in `home/home_content.dart`.

### 15 Blood Request — `lib/screens/blood_request_screen.dart` `BloodRequestScreen`
Place selector (→ `SelectCityScreen`), list of `SearchRequestCard`s (hard-coded
`_requests`), floating "B+ Blood" filter chip (no-op). Card → `PostDetailsScreen`
with that `BloodRequestModel`.

### 16 Post Details — `lib/screens/post_details_screen.dart` `PostDetailsScreen`
Shows one `BloodRequestModel` (optional `request` param; falls back to a sample
`_fallback`). Title, hospital, date, city, blood group, description, #tag chips
(→ `TagDetailScreen(tag:)`), contact name + phone row (tap = placeholder for
phone dialer). Data: passed-in model or hard-coded fallback.

### 17/18 User Profile — `lib/screens/profile_details.dart` `ProfileDetailsScreen`
About tab (age, gender, city, country, mobile, email rows + About + social
buttons — all placeholders) and Create Ads tab (one hard-coded `ProfileAdCard`).
Header shows provider `user.name`/blood group; **Chat Now → `ChatScreen`**;
Call button placeholder. Reached from donor cards, search results, Donate Us.

### 19 Blood Donar — `lib/screens/blood_donor.dart` `BloodDonorScreen`
Place selector (→ `SelectCityScreen`), `BloodDonorCard` list (hard-coded
`DonorModel`s), floating "B+ Blood" filter chip (no-op). Card →
`ProfileDetailsScreen`.

### 20/21 Notification — `lib/screens/notification_screen.dart` `NotificationScreen`
Today/Yesterday groups, hard-coded `NotificationRow`s. Blood Camp + Blood
Request rows → `PostDetailsScreen`; Message request row → `ChatScreen`, its
"click here" link → `InboxScreen`; Facebook live row = no-op.

### 22/34/35 Inbox — `lib/screens/inbox_screen.dart` `InboxScreen`
Search field (no-op), hard-coded `_sampleChats` rows. Row → `ChatScreen`.

### 23/30 Create Request — `lib/screens/create_request.dart` `CreateRequestScreen`
Stateful form: post title, blood group dropdown, amount, date dropdown
(placeholder list), hospital, "why" text area, contact name, mobile, country,
city dropdowns — all keep text in controllers/local state only. Get Started →
`BloodRequestScreen` (15).

### 24 Search — `lib/screens/search_screen.dart` `SearchScreen`
Search field (submit → `SearchResultsScreen`), Blood Group chip grid (→
`DonorSearchResultsScreen`), Best Tags chips (→ `TagDetailScreen`), Recent
Blood Request cards (→ `PostDetailsScreen`), Recent Blood Donor card (→
`ProfileDetailsScreen`), bottom nav (Home/Search stay/More → `MoreScreen`).
All content hard-coded.

### 25 Blood Search (donor results) — `lib/screens/donor_search_results_screen.dart` `DonorSearchResultsScreen`
Same layout as 27 but donor cards only (hard-coded `_donors`). Card →
`ProfileDetailsScreen`. Search bar → back to `SearchScreen`.

### 26 Tag search — merged into `TagDetailScreen` (see 39); the separate
`search_results_hashtag_screen.dart` was deleted.

### 27 Search results — `lib/screens/search_results_screen.dart` `SearchResultsScreen`
Hard-coded `_entries` (`BloodRequestModel`s). Request cards →
`PostDetailsScreen(request:)`; donor card (`isDonor`) → `ProfileDetailsScreen`.
Search bar → `SearchScreen`. Bottom nav → Home/Search/More.

### 28 Search no result — `lib/screens/search_empty_screen.dart` `SearchEmptyScreen`
`EmptyStateView` "Sorry nothing found". Search bar → `SearchScreen`.

### 29 More — `lib/screens/more_screen.dart` `MoreScreen` (+ `more_card_screen.dart` `MoreCardScreen`, collapsed-header variant)
Profile header reads `UserProvider` (name, bloodGroup, avatarAsset). Pencil
icon → `ProfileSetupStep1Screen`. `MoreMenuList` rows → Create Request (23),
Create Donor (31), Blood Donate Org (32), Ambulance (33), Inbox (22),
Work as volunteer (37), Tags (38), FAQ (40), Blog (41), Settings (42),
Compatibility (43), Donate Us (45). Bottom nav → Home/Search/More.

### 31 Create Donot Blood — `lib/screens/create_donor_blood_screen.dart` `CreateDonorBloodScreen`
Opt-in toggle form (stays on screen per flow). Back → pop.

### 32 Blood Donate Org — `lib/screens/blood_donate_organization_screen.dart` `BloodDonateOrganizationScreen`
`CountryCityFilterRow` (Country → `CountryScreen`, City → `SelectCityScreen`),
hard-coded org cards; **Chat Now → `ChatScreen`**.

### 33 Ambulance — `lib/screens/ambulance_screen.dart` `AmbulanceScreen`
Same filter row → 47/48. Hard-coded ambulance cards; **Call Now = placeholder**
(phone dialer is outside the app).

### 36 Chat — `lib/screens/chat_screen.dart` `ChatScreen`
Hard-coded message list; composer owns a `TextEditingController` but Send is a
no-op (needs backend; flow has no next screen). Back → pop.

### 37 Work as volunteer — `lib/screens/work_as_volunteer_screen.dart` `WorkAsVolunteerScreen`
Hero card + "Join Now" button = placeholder (volunteer form screen was not in
the flow/captured), hard-coded volunteer tiles.

### 38 Tags — `lib/screens/tags_screen.dart` `TagsScreen`
Hard-coded tag rows → `TagDetailScreen(tag: title)`.

### 39 Tag results — `lib/screens/tag_detail_screen.dart` `TagDetailScreen`
Title = `tag` param (default '#Oldman'); hard-coded `TagDetailCard`s →
`PostDetailsScreen`.

### 40 FAQ — `lib/screens/faq_screen.dart` `FaqScreen`
Hard-coded Q&A list; rows are non-navigating (flow has no next screen).

### 41 Blog — `lib/screens/blog_screen.dart` `BlogScreen`
Search field (no-op), featured card, 3 article rows — all non-navigating
(no article screen in flow).

### 42 Settings — `lib/screens/settings_screen.dart` `SettingsScreen`
Rows: Language → `LanguageScreen` (46); Country → `CountryScreen` (47);
Mood/notification switches (local state only); Privacy Policy →
`PrivacyPolicyScreen` (49); Rate Us / Share App = placeholders;
Delete Account → `DeleteAccountScreen` (50); Logout → `LogoutScreen` (51).

### 43/44 Compatibility — `lib/screens/compatibility_screen.dart` `CompatibilityScreen`
Fully static. Toggle between grid view and table view; recipient blood-group
dropdowns (`BloodGroupDrop`) show compatible donor groups. No backend.

### 45 Donate Us — `lib/screens/donate_us_screen.dart` `DonateUsScreen`
Info card + hard-coded supporter `DonorCard`s → `ProfileDetailsScreen`.
Back arrow → pop (default).

### 46 Language — `lib/screens/language_screen.dart` `LanguageScreen`
`OptionPickerScreen` (English / العربية / Français / Deutsch / Español). Save
calls `LocaleProvider.setLanguageCode` → persists via `AppPrefs` and switches
`MaterialApp.locale`; English and Arabic are real locales (Arabic = RTL),
the other three map to English. All visible UI strings go through
`t(context, ...)` in `lib/l10n/app_strings.dart` (untranslated strings fall
back to English).

### 47 Country — `lib/screens/country_screen.dart` `CountryScreen`
`OptionPickerScreen` with 5 countries. Next → `SelectCityScreen` (48).
Selection is persisted via `AppPrefs.country`.

### 48 Select City — `lib/screens/select_city_screen.dart` `SelectCityScreen`
`OptionPickerScreen` with a static list of Egyptian cities/governorates.
Confirm → pop; selection persisted via `AppPrefs.city`.

### 49 Privacy Policy — `lib/screens/privacy_policy_screen.dart` `PrivacyPolicyScreen`
Static placeholder privacy-policy text.

### 50 Delete Account — `lib/screens/delete_account_screen.dart` `DeleteAccountScreen`
Settings page content + "Are you Sure…?" dialog. Yes → `AuthSession.signOut()`
+ `LoginScreen` (reset); No → pop. Embedded settings rows: Country → 47,
Logout → `LogoutScreen`.

### 51 Logout — `lib/screens/logout_screen.dart` `LogoutScreen`
Same layout; Logout → `AuthSession.signOut()` + `LoginScreen` (reset);
Cancel → pop.

---

## 4. SHARED WIDGETS (`lib/widgets/`)

| Widget | File | Renders | Used by |
|---|---|---|---|
| `AppTextField` | app_text_field.dart | Labeled text field (new style) | profile_setup steps |
| `AppDropdownField<T>` | app_dropdown_field.dart | Labeled dropdown (new style) | profile_setup steps |
| `AppPickerField` | app_picker_field.dart | Tappable picker row (new style) | profile_setup step 2 |
| `AppPrimaryButton` | app_primary_button.dart | Primary button (new style) | profile_setup steps |
| `AppSearchField` | app_search_field.dart | Rounded "Search Blood" field | home header |
| `AuthTopBar` / `AuthTopBar` variants, `PrimaryButton`, `LabeledTextField`, `LabeledDropdownField`, `LabeledTextArea`, `OrDivider`, `BottomLinkRow`, `SocialButtonsRow` | auth_widgets.dart | Old-style auth chrome | login, sign_up, forget_password, verification_code, create_request, most old-style screens |
| `BlogFeaturedCard`, `BlogArticleRow` | blog_cards.dart | Blog cards | blog_screen |
| `BloodActivityIcon` | blood_activity_icon.dart | Activity card icon | home activity_card |
| `BloodGroupDrop`, `BloodFilterChip`, `DonorPlaceSelector`, `SearchBloodGroupChip`, `SearchTagChip`, `SearchRequestCard`, `SearchDonorCard`, `SearchBottomNav`, `VolunteerHeroCard`, `VolunteerTile` | blood_donor_widgets.dart + search_widgets.dart + volunteer widgets | Various | blood_donor, blood_request, search screens, work_as_volunteer |
| `BloodDrop` | blood_drop.dart | Decorative drop | several |
| `BloodRequestCard` | blood_request_card.dart | Request/donor list card (new style) | search_results, donor_search_results, blood_request |
| `ChatMessageRow`/`ChatMessageBubble` | chat_message_bubble.dart | Chat bubbles | chat_screen |
| `CountryCityFilterRow` | country_city_filter_row.dart | Country+City dropdown row | ambulance, blood_donate_org |
| `CustomBottomNavBar` | custom_bottom_nav_bar.dart | Home/Search/More bar (navigates itself) | blood_request, donor_search_results, search_results, search_empty, more screens |
| `CustomSearchBar` | custom_search_bar.dart | Read-only search pill | search results screens |
| `DashedBorderBox` | dashed_border_box.dart | Dashed border container | profile_setup step 3 |
| `DirectoryListingCard` | directory_listing_card.dart | Org/ambulance card + action button | ambulance, blood_donate_org |
| `CustomElevatedButton` | elevated_button_widget.dart | Onboarding Next/Get Started button | welcome_screen |
| `EmptyStateView` | empty_state_view.dart | "nothing found" view | search_empty_screen |
| `InboxSearchField`, `InboxChatRow` | inbox_widgets.dart | Search field + chat row | inbox, search screens |
| `LabeledListCard` | labeled_list_card.dart | Simple titled card | tags_screen |
| `MoreMenuList` | more_menu_list.dart | More-tab menu rows (navigates by title) | more_screen, more_card_screen |
| `NotificationRow`, `NotificationSectionLabel` | notification_widgets.dart | Notification rows | notification_screen |
| `OptionPickerScreen` | option_picker_screen.dart | Searchable single-choice picker + confirm | language, select_city, country screens |
| `ProfileDetailRow`, `ProfileDetailsTabBar`, `ProfileAdCard`, `ProfileDetailsHeader`, `ProfileSocialButton` | profile_details_widgets.dart | Profile details UI | profile_details |
| `ProfileAvatar` etc. | profile_widgets.dart | Avatar + form rows | inbox, create_request |
| `RequestFormField` | request_form_field.dart | Form field | (create-request family) |
| `TagDetailCard` | tag_detail_card.dart | Tag-results card | tag_detail_screen |

Screen-local widgets (not shared): `screens/home/widgets/*`,
`screens/home/home_content.dart` (static data), `screens/profile_setup/widgets/*`,
`screens/country/widgets/country_option_tile.dart`,
`screens/donate_us/widgets/*`, `screens/settings/widgets/*`.

---

## 5. MODELS

- `lib/models/user_model.dart` — `UserModel` (`@immutable`):
  `name` String (req), `email` String='', `mobile` String='',
  `donateBloodEnabled` bool?, `bloodGroup` String?, `country` String?,
  `city` String?, `dateOfBirth` DateTime?, `gender` String?, `about` String?,
  `avatarAsset` String (default `assets/images/avatar.png`).
  Getters: `age` int?, `isPersonalInfoComplete`, `isBasicInfoComplete`,
  `hasCustomAvatar`; `copyWith(...)`. Used by `UserProvider` and every screen
  that reads user state.
- `lib/models/blood_request_model.dart` — `BloodRequestModel`:
  `title` String (req), `hospitalName`/`date`/`phone`/`city`/`contactName`/
  `description` String?, `bloodType` String='B+', `tags` List<String>=[].
  Getter `isDonor` (phone != null). Used by blood_request, post_details,
  search_results, donor_search_results screens.
- `lib/models/directory_listing_model.dart` — `DirectoryListingModel`:
  `title`, `imageAsset`, `firstRowIcon` IconData, `firstRowText`,
  `secondRowIcon`, `secondRowText`, `actionLabel`. Used by ambulance +
  blood_donate_org screens.
- `lib/models/donor_info_row_model.dart` — `DonorInfoRowModel`:
  `icon`, `label`, `value`. Used by create_donor_blood_screen.
- `lib/models/more_menu_item_model.dart` — `MoreMenuItemModel`:
  `icon`, `title`, `onTap` VoidCallback?. Used by more_menu_list.
- `lib/models/welcome_model.dart` — `OnboardingModel`:
  `imageAsset`, `title`, `description`. Used by welcome_screen.
- `lib/core/donor_model.dart` — `DonorModel`: `name`, `phoneNumber`,
  `bloodGroup` (all required String). Used by blood_donor, search_screen.

---

## 6. FORMS AND INPUTS

- **LoginScreen**: mobile (11-digit formatter, `AuthFormController`),
  password (obscured). Validate via `_form.validate()`; on success calls
  `AuthSession.signIn` (any credentials accepted — TODO backend) → Home.
- **SignUpScreen**: name, mobile, password; `validate(requireName: true)`;
  writes name+mobile to provider → Verification.
- **ForgetPasswordScreen**: mobile validated by `AppValidators.mobile` →
  Verification (reset mode).
- **VerificationCodeScreen**: 5 single-digit OTP boxes (`_OtpInputRow`),
  auto-advance focus; Verify navigates (no code check — TODO backend);
  Resend = no-op.
- **ProfileSetupStep1Screen**: name/mobile/bloodGroup/country/city →
  `provider.updateProfile`; Next gated by `isPersonalInfoComplete`.
- **ProfileSetupStep2Screen**: date picker, gender, donate-blood Yes/No,
  about → provider; Next gated by `isBasicInfoComplete`; Skip allowed.
- **ProfileSetupStep3Screen**: avatar upload tap = no-op (needs image
  picker); Home gated by `hasCustomAvatar`, Skip always available.
- **CreateRequestScreen**: 9 fields in controllers/local dropdown state;
  Get Started → BloodRequest list (values NOT persisted — TODO backend).
- **CreateDonorBloodScreen**: opt-in toggle form; stays on screen.
- **ChatScreen**: composer TextField; Send = no-op (TODO backend).
- **SearchScreen / InboxSearchField**: submit-only callbacks → results screens.
- **OptionPickerScreen** (Language/Select City/Country): searchable list,
  single selection, confirm button. Language → `LocaleProvider` (persisted);
  Country/City → `AppPrefs` (persisted).
- **SettingsScreen**: Mood + notification switches = local `setState` only.

---

## 7. STATE AND SERVICES

- **State management**: `provider` package only. `UserProvider`
  (`lib/providers/user_provider.dart`) is a `ChangeNotifier` registered once
  in `main.dart` above `MaterialApp`. It holds a single `UserModel`
  (`_user`) and exposes `updateProfile({...})` + `setDonateBloodEnabled`.
  Screens use `context.watch`/`context.read`; several auth screens also keep a
  local `AuthFormController` mirrored via `text_controller_sync`.
- **Auth state**: `lib/core/auth_session.dart` — static fields
  (`_currentName`, `_currentMobile`) mirrored into `AppPrefs.loggedIn`;
  `isLoggedIn` is restored on app start, so a logged-in user skips onboarding
  (Splash → Home).
- **Local storage**: `shared_preferences` via `lib/services/app_prefs.dart`
  — the ONLY place SharedPreferences is touched. Keys: `language`, `country`,
  `city`, `onboardingSeen`, `loggedIn`.
- **Navigation**: `lib/navigation/app_navigator.dart` — `push`, `pushThemed`,
  `pushReplacement`, `resetTo`, all `MaterialPageRoute`. No named routes,
  no routing package.
- **Services/helpers**: `AuthFormController` (auth form state+validation),
  `AppValidators`, `formatProfileDate`, `text_controller_sync`,
  `LocaleProvider` (app locale, persisted), and the `lib/services/` data
  layer: `BloodDataService` (requests, donors, tags, compatibility,
  search), `NotificationService`, `ChatService`, `DirectoryService`
  (ambulances/organizations), `ContentService` (FAQ/blog/volunteers/
  supporters). Screens read through these services instead of owning mock
  data, so wiring Firebase later only means swapping service internals.
- **Localization**: `lib/l10n/app_strings.dart` `AppStrings._ar` map +
  top-level `t(context, text)`; `LocaleProvider` drives `MaterialApp.locale`
  (en/ar supported; ar is RTL automatically).

---

## 8. DATA THAT NEEDS A BACKEND (Firebase)

- **User profile**: `users` collection — name, email, mobile, bloodGroup,
  country, city, dateOfBirth, gender, about, avatar (Storage),
  donateBloodEnabled. Currently all in-memory via UserProvider.
- **Auth**: real email/mobile+password auth, OTP verification/reset
  (VerificationCodeScreen), social login (SocialButtonsRow placeholders).
- **Blood requests**: list of requests (title, bloodType, hospital, date,
  city, description, tags, contact) for screens 15/16/23/27/39 and Home
  "Recent Post"/"Recently Viewed".
- **Donors**: donor profiles (name, bloodGroup, phone, city) for 19/25/27/17
  and Home blood-group chips.
- **Chat/messages**: conversations + messages for Inbox (22) and Chat (36).
- **Notifications**: notification list for screen 20/21.
- **Tags**: tag catalog for 26/38/39 and Post Details chips.
- **Blog/FAQ/Compatibility/Privacy/Language**: content can stay static or
  move to Firestore/Remote Config later; Language selection should persist.
- **Create Request / Create Donor / Volunteer / Donate Us**: write
  collections for requests, donor opt-ins, volunteer sign-ups, donations.
- **Settings**: persist mood/notification toggles; Rate Us/Share App need
  platform intents; Delete Account needs a real delete flow.
- **Directory screens** (32/33): organizations + ambulances with phone
  numbers; Call Now needs `url_launcher` tel: links.

---

## 9. GAPS AND TODOs

- Login accepts ANY credentials (`// TODO(backend)` in login_screen.dart);
  the logged-in flag itself IS persisted via AppPrefs.
- OTP verification/resend are not implemented (Verify just navigates).
- Chat send does nothing (backend TODO).
- Profile step 3 avatar upload is a no-op; `hasCustomAvatar` can never be
  true, so the Home button there is effectively Skip-only.
- Create Request form values are not saved anywhere.
- Mock data now lives in `lib/services/` (blood_data_service,
  notification_service, chat_service, directory_service, content_service);
  screen-local samples were removed. Strings not yet in the ar table fall
  back to English (mock content like FAQ/blog bodies stays English).
- Arabic translations were authored without a translator — review wording
  before release.
- `MoreCardScreen` (collapsed More header) exists but nothing navigates to
  it now — kept per user decision; the pencil goes to Profile Setup.
- Social login buttons, Rate Us, Share App, Mood/notification switches,
  Call Now (ambulance), phone number on Post Details = visible placeholders.
- Two style systems (`core/app_*` vs `core/theme`+`core/constants`) still
  coexist; consolidation was intentionally not done to avoid visual changes.
- `assets/images/Icons/profile_avatar.png` was replaced by
  `user.avatarAsset` on More screens; default avatar asset may be missing —
  `Image.asset` has errorBuilder fallbacks.
- `flow screen/_missing_crops/` contains temporary image crops used while
  building the missing screens; not part of the app.
