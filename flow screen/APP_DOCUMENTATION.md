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
  firebase_core / firebase_auth / cloud_firestore / firebase_storage
  image_picker / url_launcher / share_plus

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

### 00 Splash — `lib/features/auth/presentation/screens/splash_screen.dart` `SplashScreen`
Logo + 2 s timer, then: `AuthSession.isLoggedIn` → `HomeScreen` (reset stack);
otherwise → `Welcome` (onboarding). No user input.

### 02–04 Onboarding — `lib/features/auth/presentation/screens/welcome_screen.dart` `Welcome`
3-page `PageView` (images + title + description, hard-coded in file via
`OnboardingModel` list). Skip button and last-page "Get Started"
(`widgets/elevated_button_widget.dart` `CustomElevatedButton`) → `LoginScreen`
(replace). Data: hard-coded.

### 05 Sign In — `lib/features/auth/presentation/screens/login_screen.dart` `LoginScreen`
Mobile + password fields (`AuthFormController`), Forgot Password link, Login
button, social buttons row (show "unavailable" notice — providers not
enabled), Sign Up link.
- Login → Firebase sign-in with `<mobile>@bloodlink.app` → `resetTo` Home.
  `HomeScreen` (reset stack).
- Forgot Password → `ForgetPasswordScreen`. Signup link → `SignUpScreen`.
- Mobile field writes `UserProvider.updateProfile(mobile:)` on change.

### 06 Sign Up — `lib/features/auth/presentation/screens/sign_up.dart` `SignUpScreen`
Name + mobile + password. Sign Up → `AuthSession.signUp` → saves name+mobile to
provider → `VerificationCodeScreen`. "Already have an account? Login" → pop.

### 07 Verification Code — `lib/features/auth/presentation/screens/verification_code.dart` `VerificationCodeScreen`
Shows `user.mobile` from provider; 5-box OTP input (`_OtpInputRow`), static
"Resend code" link, Verify button (requires all 5 digits; demo pass-through).
- `forPasswordReset == false` (default, from Sign Up): Verify →
  `ProfileSetupStep1Screen`.
- `forPasswordReset == true` (from Forget Password): Verify → pop back to Sign In.

### 08 Forget Password — `lib/features/auth/presentation/screens/forget_password.dart` `ForgetPasswordScreen`
Mobile field validated by `AppValidators.mobile`; Send → saves mobile →
`VerificationCodeScreen(forPasswordReset: true)`.

### 09–10 Profile step 1 — `lib/features/account/presentation/screens/profile_setup/profile_setup_step1_screen.dart`
Name, mobile, blood group, country, city fields bound to `UserProvider`
(`updateProfile`). Next enabled only when `user.isPersonalInfoComplete` → step 2.

### 11–12 Profile step 2 — `lib/features/account/presentation/screens/profile_setup/profile_setup_step2_screen.dart`
Date-of-birth picker (`showDatePicker`), age label, gender dropdown,
"I Want to donate blood" Yes/No, about-yourself text area. Skip → step 3.
Next enabled when `user.isBasicInfoComplete` → step 3.

### 13 Profile step 3 — `lib/features/account/presentation/screens/profile_setup/profile_setup_step3_screen.dart`
Avatar box opens gallery → uploads to Firebase Storage → `avatarUrl` on the
user doc (see §8 avatar flow).
Skip or Home → `HomeScreen` (reset stack). Home button enabled only when a
custom avatar is set (`user.hasCustomAvatar`).

### 14 Home — `lib/features/community/presentation/screens/home/home_screen.dart` `HomeScreen`
Header (avatar, name, "Donate Blood: On/Off" from provider, mail icon → Inbox
with unread-conversation badge via `ChatService.unreadConversationsStream`,
bell icon → Notification with unread-notification badge, search field —
submit-only → `SearchResultsScreen`; typing never navigates), promo banner,
"Activity As" 4 cards, "Blood Group" 8 chips, "Recently Viewed" cards,
"Our Contribution" tiles, "Recent Post" horizontal cards, bottom nav.
- Activity cards (order): Blood Donor → `BloodDonorScreen` (19); Blood Recepent
  → `BloodRequestScreen` (15); Create Post → `CreateRequestScreen` (23);
  Blood Given → `CreateDonorBloodScreen` (31).
- Blood-group chip → `DonorSearchResultsScreen` (25). Recently Viewed card →
  `PostDetailsScreen` (16). Recent Post card → `BlogScreen` (41).
- Avatar → `MoreScreen` (29). Bottom nav: Home (stay) / Search → `SearchScreen`
  / More → `MoreScreen`.
- Lists read `BloodDataProvider` (live Firestore requests/donors); Home
  "Recent Post" images come from `assets/recent_post/`.

### 15 Blood Request — `lib/features/requests/presentation/screens/blood_request_screen.dart` `BloodRequestScreen`
Place selector (→ `SelectCityScreen`), live `requests` filtered by city and
blood group. Card → `PostDetailsScreen` with that `BloodRequestModel`.

### 16 Post Details — `lib/features/requests/presentation/screens/post_details_screen.dart` `PostDetailsScreen`
Shows one `BloodRequestModel` (optional `request` param; falls back to a sample
`_fallback`). Title, hospital, date, city, blood group, description, #tag chips
(→ `TagDetailScreen(tag:)`), contact name + phone row → `tel:` dialer.

### 17/18 User Profile — `lib/features/account/presentation/screens/profile_details.dart` `ProfileDetailsScreen`
Shows the TAPPED person's data (`subject` param: donor or requester) — name,
age, gender, city, country, mobile (`tel:` dialer), email, avatar, About, and
their other requests. **Chat Now → `ChatScreen`** with their `ownerId`.
Reached from donor cards, search results, Donate Us. Donor entries with no
usable `ownerId` (unlinked donors) render read-only: Chat and favourite are
disabled and no account data is fetched — the embedded donor fields only.

### 19 Blood Donar — `lib/features/donors/presentation/screens/blood_donor.dart` `BloodDonorScreen`
Place selector (→ `SelectCityScreen`), live `donors` filtered by city and
blood group. Card → `ProfileDetailsScreen`.

### 20/21 Notification — `lib/features/notifications/presentation/screens/notification_screen.dart` `NotificationScreen`
Today/Yesterday/Earlier groups from the live `notifications` stream (empty
state when none). Request rows → `PostDetailsScreen`; message rows →
`ChatScreen`; "click here" → `InboxScreen`.

### 22/34/35 Inbox — `lib/features/chat/presentation/screens/inbox_screen.dart` `InboxScreen`
Search field filters conversations live; rows come from the
`conversations` stream. Row → that `ChatScreen`.

### 23/30 Create Request — `lib/features/requests/presentation/screens/create_request.dart` `CreateRequestScreen`
Stateful form: post title, blood group, amount, date, hospital, "why" text
area, contact name, mobile, country, city — validated and written to
Firestore `requests` via `BloodDataProvider.createRequest`. Get Started →
`BloodRequestScreen` (15) where the new request appears at the top.

### 24 Search — `lib/features/community/presentation/screens/search_screen.dart` `SearchScreen`
Search field (submit-only → `SearchResultsScreen`; typing never navigates),
Blood Group chip grid (→ `DonorSearchResultsScreen`), Tags row — ALL tags
(`BloodDataProvider.allTags`) in a horizontal scroller, each chip showing
its request count (→ `TagDetailScreen`), Recent
Blood Request cards (→ `PostDetailsScreen`), Recent Blood Donor card (→
`ProfileDetailsScreen`), bottom nav (Home/Search stay/More → `MoreScreen`).

### 25 Blood Search (donor results) — `lib/features/donors/presentation/screens/donor_search_results_screen.dart` `DonorSearchResultsScreen`
Same layout as 27 but donor results filtered from live `donors`. Card →
`ProfileDetailsScreen`. Search bar → back to `SearchScreen`.

### 26 Tag search — merged into `TagDetailScreen` (see 39); the separate
`search_results_hashtag_screen.dart` was deleted.

### 27 Search results — `lib/features/community/presentation/screens/search_results_screen.dart` `SearchResultsScreen`
Results from `BloodDataProvider.searchAll(query)` (live requests + donors,
case-insensitive, Arabic-safe) — the search runs ONLY for a non-empty
query; an empty/whitespace query shows a localized "Type what you're
looking for" empty state with no count header. Request cards →
`PostDetailsScreen(request:)`; donor card (`isDonor`) → `ProfileDetailsScreen`.
In-screen typing still live-filters results via a debounced `_query`.
Bottom nav → Home/Search/More.

### 28 Search no result — merged into `SearchResultsScreen`
An empty result set shows the inline `EmptyStateView` ("Sorry nothing
found") with the query kept in the search bar; the separate
`search_empty_screen.dart` was deleted as redundant.

### 29 More — `lib/features/community/presentation/screens/more_screen.dart` `MoreScreen`
Red profile card (overlapping avatar + edit pencil → Profile Setup step 1)
+ `MoreMenuList` 12 rows. `more_card_screen.dart` was deleted (nothing opened
it). Profile header reads `UserProvider` (name, bloodGroup, avatar). Pencil
icon → `ProfileSetupStep1Screen`. `MoreMenuList` rows → Create Request (23),
Create Donor (31), Blood Donate Org (32), Ambulance (33), Inbox (22),
Work as volunteer (37), Tags (38), FAQ (40), Blog (41), Settings (42),
Compatibility (43), Donate Us (45). Bottom nav → Home/Search/More.

### 31 Create Donor Blood — `lib/features/donors/presentation/screens/create_donor_blood_screen.dart` `CreateDonorBloodScreen`
Shows the CURRENT user's real profile (name, blood group, age, gender, city,
country, mobile, email from `UserProvider`); consent `Switch` must be ON to
enable submit, which writes a `donors` doc (`ownerId` = current user).
Opt-in toggle form (stays on screen per flow). Back → pop.

### 32 Blood Donate Org — `lib/features/donors/presentation/screens/blood_donate_organization_screen.dart` `BloodDonateOrganizationScreen`
`CountryCityFilterRow` (Country → `CountryScreen`, City → `SelectCityScreen`),
Egyptian org cards from `DirectoryService`; **Chat Now → `ChatScreen`** with a
stable `org_<i>` participant id.

### 33 Ambulance — `lib/features/donors/presentation/screens/ambulance_screen.dart` `AmbulanceScreen`
Same filter row → 47/48. Egyptian ambulance cards from `DirectoryService`;
**Call Now** opens the phone dialer via `url_launcher` (`tel:`).

### 36 Chat — `lib/features/chat/presentation/screens/chat_screen.dart` `ChatScreen`
Real Firestore chat: streams `messages` subcollection live, composer Send
writes via `ChatService` (empty text blocked), title = other participant,
opening with `otherUserId`/`otherName` creates-or-opens the deterministic
`conversations` doc; recipient gets a `notifications` doc. Back → pop.
Composer also has a photo button (compress → base64 message) and a mic
button (voice note, see `docs/specs/chat_voice.md`); tapping an image
bubble opens a fullscreen viewer with a Download-to-gallery action.

### 37 Work as volunteer — `lib/features/community/presentation/screens/work_as_volunteer_screen.dart` `WorkAsVolunteerScreen`
Hero card + "Join Now" → `VolunteerFormScreen`
(`lib/features/community/presentation/screens/volunteer_form_screen.dart`), a prefilled sign-up form that
writes a `volunteers` Firestore document; the volunteer tiles below read
the same collection live (`VolunteerService.volunteersStream`), with a
one-time demo backfill (settings/volunteers_seeded marker).

### 38 Tags — `lib/features/community/presentation/screens/tags_screen.dart` `TagsScreen`
Tag rows from `BloodDataProvider.allTags` (seeded catalogue) →
`TagDetailScreen(tag: title)`.

### 39 Tag results — `lib/features/community/presentation/screens/tag_detail_screen.dart` `TagDetailScreen`
Title = `tag` param; cards = live requests filtered by `requestsByTag` →
`PostDetailsScreen`.

### 40 FAQ — `lib/features/community/presentation/screens/faq_screen.dart` `FaqScreen`
Hard-coded Q&A list; rows are non-navigating (flow has no next screen).

### 41 Blog — `lib/features/community/presentation/screens/blog_screen.dart` `BlogScreen`
Search field filters `ContentService.articles` live; featured card + article
rows → `BlogArticleScreen` (`lib/features/community/presentation/screens/blog_article_screen.dart`) with
demo body text.

### 42 Settings — `lib/features/account/presentation/screens/settings_screen.dart` `SettingsScreen`
Rows: Language → `LanguageScreen` (46); Country → `CountryScreen` (47);
Mood/notification switches persist via AppPrefs + user doc; Privacy Policy →
`PrivacyPolicyScreen` (49); Rate Us → star-rating dialog saved to AppPrefs;
Share App → `share_plus`;
Delete Account → `DeleteAccountScreen` (50); Logout → `LogoutScreen` (51).

### 43/44 Compatibility — `lib/features/donors/presentation/screens/compatibility_screen.dart` `CompatibilityScreen`
Fully static. Toggle between grid view and table view; recipient blood-group
dropdowns (`BloodGroupDrop`) show compatible donor groups. No backend.

### 45 Donate Us — `lib/features/community/presentation/screens/donate_us_screen.dart` `DonateUsScreen`
Info card (`mailto:`/`tel:` taps) + supporter `DonorCard`s read live `donors`
→ `ProfileDetailsScreen`.
Back arrow → pop (default).

### 46 Language — `lib/features/account/presentation/screens/language_screen.dart` `LanguageScreen`
`OptionPickerScreen` with TWO options only: English / العربية. Save calls
`LocaleProvider.setLanguageCode` → persists via `AppPrefs` and switches
`MaterialApp.locale`; Arabic is RTL. All visible UI strings go through
`t(context, ...)` in `lib/l10n/app_strings.dart` (untranslated strings fall
back to English).

### 47 Country — `lib/screens/country_screen.dart` `CountryScreen`
`OptionPickerScreen` with 5 countries. Next → `SelectCityScreen` (48).
Selection is persisted via `AppPrefs.country`.

### 48 Select City — `lib/features/account/presentation/screens/select_city_screen.dart` `SelectCityScreen`
`OptionPickerScreen` with a static list of Egyptian cities/governorates.
Confirm → pop; selection persisted via `AppPrefs.city`.

### 49 Privacy Policy — `lib/features/account/presentation/screens/privacy_policy_screen.dart` `PrivacyPolicyScreen`
Static placeholder privacy-policy text.

### 50 Delete Account — `lib/features/account/presentation/screens/delete_account_screen.dart` `DeleteAccountScreen`
Settings page content + "Are you Sure…?" dialog. Yes → `AuthSession.signOut()`
+ `LoginScreen` (reset); No → pop. Embedded settings rows: Country → 47,
Logout → `LogoutScreen`.

### 51 Logout — `lib/features/account/presentation/screens/logout_screen.dart` `LogoutScreen`
Same layout; Logout → `AuthSession.signOut()` + `LoginScreen` (reset);
Cancel → pop.

---

## 4. SHARED WIDGETS (`lib/features/*/presentation/widgets/`, `lib/core/widgets/`)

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

Screen-local widgets (not shared): `features/community/presentation/screens/home/widgets/*`,
`features/community/presentation/screens/home/home_content.dart` (static data),
`features/account/presentation/screens/profile_setup/widgets/*`,
`screens/country/widgets/country_option_tile.dart`,
`features/community/presentation/screens/donate_us/widgets/*`,
`features/account/presentation/screens/settings/widgets/*`.

---

## 5. MODELS

- `lib/features/auth/presentation/models/user_model.dart` — `UserModel` (`@immutable`):
  `name` String (req), `email` String='', `mobile` String='',
  `donateBloodEnabled` bool?, `bloodGroup` String?, `country` String?,
  `city` String?, `dateOfBirth` DateTime?, `gender` String?, `about` String?,
  `avatarAsset` String (default `assets/images/avatar.png`).
  Getters: `age` int?, `isPersonalInfoComplete`, `isBasicInfoComplete`,
  `hasCustomAvatar`; `copyWith(...)`. Used by `UserProvider` and every screen
  that reads user state.
- `lib/features/requests/data/models/blood_request_model.dart` — `BloodRequestModel`:
  `title` String (req), `hospitalName`/`date`/`phone`/`city`/`contactName`/
  `description` String?, `bloodType` String='B+', `tags` List<String>=[].
  Getter `isDonor` (phone != null). Used by blood_request, post_details,
  search_results, donor_search_results screens.
- `lib/features/donors/data/models/directory_listing_model.dart` — `DirectoryListingModel`:
  `title`, `imageAsset`, `firstRowIcon` IconData, `firstRowText`,
  `secondRowIcon`, `secondRowText`, `actionLabel`. Used by ambulance +
  blood_donate_org screens.
- `lib/core/models/donor_info_row_model.dart` — `DonorInfoRowModel`:
  `icon`, `label`, `value`. Used by create_donor_blood_screen.
- `lib/core/models/more_menu_item_model.dart` — `MoreMenuItemModel`:
  `icon`, `title`, `onTap` VoidCallback?. Used by more_menu_list.
- `lib/models/welcome_model.dart` — `OnboardingModel`:
  `imageAsset`, `title`, `description`. Used by welcome_screen.
- `lib/features/requests/data/core/donor_model.dart` — `DonorModel`: `name`, `phoneNumber`,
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
- **ChatScreen**: composer TextField + photo + mic buttons; Send writes a
  text message, mic records a voice note (60 s cap, permission-gated).
- **SearchScreen / InboxSearchField**: submit-only callbacks → results screens.
- **OptionPickerScreen** (Language/Select City/Country): searchable list,
  single selection, confirm button. Language → `LocaleProvider` (persisted);
  Country/City → `AppPrefs` (persisted).
- **SettingsScreen**: Mood + notification switches = local `setState` only.

---

## 7. STATE AND SERVICES

- **State management**: `provider` package only. `UserProvider`
  (`lib/features/auth/presentation/providers/user_provider.dart`) is a `ChangeNotifier` registered once
  in `main.dart` above `MaterialApp`. It holds a single `UserModel`
  (`_user`) and exposes `updateProfile({...})`, `setDonateBloodEnabled`,
  `clear()`. Screens use `context.watch`/`context.read`; several auth screens
  also keep a local `AuthFormController` mirrored via `text_controller_sync`.
- **Auth state**: Firebase Auth (`firebase_auth`). `main.dart`'s `_AuthSync`
  listens to `authStateChanges()`: sign-in loads the `users` doc via
  `UserService.loadCurrentUser`, sign-out calls `UserProvider.clear()` and
  syncs `AppPrefs.loggedIn`. Splash waits for the first auth-state event
  before routing. `AuthSession`/`AppPrefs.loggedIn` is only a cache — the
  real session is Firebase's persisted login.
- **Mobile → email mapping**: the app collects mobile + password only.
  `AuthService` maps each mobile to `<mobile>@bloodlink.app` for Firebase
  Email/Password auth (e.g. `01012345678` → `01012345678@bloodlink.app`).
- **Local storage**: `shared_preferences` via `lib/features/notifications/data/services/app_prefs.dart`
  — the ONLY place SharedPreferences is touched. Keys: `language`, `country`,
  `city`, `onboardingSeen`, `loggedIn`, `mood`, `notificationsEnabled`,
  `rating`, `recentlyViewedIds`, `profileCache` (name, bloodGroup, country,
  city, avatarUrl, donateBloodEnabled for instant start).
- **Navigation**: `lib/core/navigation/app_navigator.dart` — `push`, `pushThemed`,
  `pushReplacement`, `pushReplacementThemed`, `resetTo`, all
  `MaterialPageRoute`. No named routes, no routing package. Bottom-nav tabs
  use `pushReplacementThemed` so tabs never stack duplicates; auth flows end
  with `resetTo` so back never returns to auth screens.
- **Services/helpers**: `AuthFormController` (auth form state+validation),
  `AppValidators`, `formatProfileDate`, `text_controller_sync`,
  `LocaleProvider` (app locale, persisted), and the `lib/features/*/data/services/` data
  layer: `UserService` (users collection CRUD), `AuthService` (Firebase
  auth), `BloodDataProvider` (ChangeNotifier over Firestore
  requests/donors + seed), `BloodDataService` (pure search/filter helpers),
  `ChatService` (conversations/messages Firestore incl.
  `sendVoiceMessage` + `unreadConversationsStream` for the Home inbox
  badge), `VoicePlayerService` (single shared audio
  player), `AudioPipeline`/`ImagePipeline` (base64 media encoding +
  size guards), `NotificationService`
  (notifications collection), `AvatarService` (image_picker → Storage),
  `VolunteerService` (volunteers collection), `DirectoryService`
  (ambulances/organizations demo data), `ContentService` (FAQ/blog/volunteers/
  supporters).
- **Localization**: `lib/l10n/app_strings.dart` `AppStrings._ar` map +
  top-level `t(context, text)`; `LocaleProvider` drives `MaterialApp.locale`
  (en/ar supported; ar is RTL automatically). Language screen offers only
  English and العربية.

---

## 8. FIREBASE INTEGRATION

- **Project**: `blood-link-5535e`, configured via `flutterfire configure`
  (android only). `lib/core/firebase_options.dart` +
  `android/app/google-services.json`; `Firebase.initializeApp` runs first in
  `main.dart`.
- **Packages**: `firebase_core`, `firebase_auth`, `cloud_firestore`,
  `firebase_storage`, `image_picker`, `url_launcher`, `share_plus`,
  `provider`, `shared_preferences`, `flutter_localizations`,
  `record` (voice capture), `audioplayers` (voice playback), `gal`
  (gallery save), `permission_handler` (mic permission).
- **Auth**: Email/Password. Mobile → `<mobile>@bloodlink.app` synthetic
  email. Sign Up creates the auth account + `users` doc; Login signs in;
  Forget Password calls `sendPasswordResetEmail`; Logout `signOut`; Delete
  Account deletes the `users` doc best-effort then signs out. Verification
  Code is a demo pass-through (no real OTP). Social login buttons show an
  "unavailable" notice (providers not enabled in Firebase console).
- **Firestore collections** (security rules DEPLOYED — see
  `firestore.rules`; Storage rules file exists but Storage is not yet
  provisioned in the project, so avatar uploads need the console
  "Get Started" step first):
  - `users` — doc id = uid: name, email, mobile, bloodGroup, country, city,
    dateOfBirth, gender, about, avatarUrl, donateBloodEnabled, mood,
    notificationsEnabled, createdAt.
  - `requests` — title, bloodType, amount, hospitalName, date, city,
    contactName, phone, description, tags, ownerId, ownerName, status=open,
    createdAt.
  - `donors` — name, bloodGroup, phone, city, ownerId, available, createdAt.
  - `conversations` — deterministic id `c_<sortedUids>`; participantIds,
    participantNames, lastMessage, lastSenderId, lastMessageAt,
    lastMessageType (text/image/voice); `messages` subcollection
    (text, senderId, createdAt, type, imageUrl/imageBase64 for images,
    audioBase64/durationMs for voice notes — full payload at CREATE).
  - `notifications` — userId, type, title, body, senderId, senderName,
    conversationId, requestId, requestOwnerId, createdAt, read.
  - `volunteers` — sign-up form submissions (prefilled from profile).
- **Security rules + indexes**: `firestore.rules` DEPLOYED;
  `firestore.indexes.json` DEPLOYED (notifications userId+createdAt,
  conversations participantIds+lastMessageAt). `scripts/cleanup-firebase.js`
  is a one-off admin wipe (key stays outside the repo, gitignored).
- **Seed data**: `BloodDataProvider._seed()` runs AT MOST ONCE per project
  (settings/seeded marker), and only while `users`, `requests` and `donors`
  are all empty. It creates 10 demo Firebase Auth accounts (emails
  `user01@bloodlink.app`–`user10@bloodlink.app`, password `123456`) using a SECONDARY
  `FirebaseApp`'s auth so the current session is never touched, plus their
  `users` docs, 8 requests, 10 donors and a tag catalogue — all Egyptian
  names/cities/blood groups.
- **Avatar flow**: Profile Setup step 3 → `image_picker` gallery → instant
  local circle preview → upload to Storage `users/{uid}/avatar.jpg` →
  download URL saved to the `users` doc, `UserProvider` and the AppPrefs
  profile cache. `UserAvatar`/`RemoteUserAvatar` render network URL, local
  file while uploading, or default asset — always clipped to a circle.
- **Notifications**: written on chat send (recipient) and on request create
  (owner). Notification screen streams them live, grouped Today /
  Yesterday / Earlier.
- **Recently Viewed**: Post Details persists request ids via
  `AppPrefs.addRecentlyViewedId`; Home resolves them against live requests.
- **External actions**: Call Now / phone rows → `tel:` dialer;
  Donate Us email/phone → `mailto:`/`tel:`; Share App → `share_plus`;
  Rate Us → star dialog saved to `AppPrefs.rating`.

---

## 9. GAPS AND TODOs

- Auth uses REAL emails + password with Firebase email verification
  (sendEmailVerification gate after sign-up; login does not require it).
  Forget Password sends a real reset email. Delete Account re-authenticates
  with the password, then deletes avatar/users doc/owned content/auth user.
- New-request notifications are broadcast to ALL other users (demo); unread
  badge + in-app banner work while the app is open. Push while closed needs
  FCM/Cloud Functions (Blaze) — not configured.
- Social login: Google Sign-In uses `FirebaseAuth.signInWithProvider
  (GoogleAuthProvider())` (Credential Manager on Android) — no
  google_sign_in plugin. Console still needs the Android OAuth client:
  add the debug keystore SHA-1 to the Firebase Android app (see
  CLEANUP_NOTES bug-fix round). Facebook remains informational only.
- Directory "organizations" are demo listings without accounts; their Chat
  Now opens a persisted conversation under a stable `org_<i>` participant
  id (messages are stored but no org user reads them).
- Rate Us stores the rating locally only (no Play Store review intent).
- Blog/FAQ/Compatibility/Privacy content is static demo text.
- Arabic translations were authored without a translator — review wording
  before release; mock content bodies remain English.
- `flow screen/_missing_crops/` contains temporary image crops used while
  building the missing screens; not part of the app.
- Two style systems (`core/app_*` vs `core/theme`+`core/constants`) still
  coexist; consolidation was intentionally not done to avoid visual changes.
- `blocks` rules deny reads on non-existent block docs, so every chat open
  logs native PERMISSION_DENIED warnings (handled client-side since the
  voice branch). A rules follow-up (`allow get` guard for missing docs)
  would silence them — deferred, rules were frozen for this task.
- Voice notes play from decoded base64 (`BytesSource`); very long threads
  re-decode each bubble once per widget lifetime — acceptable at the
  700 KB cap.

---

## 10. FOLLOW-UP v2 ADDITIONS

- **Request lifecycle**: `requests.status` = open/closed/fulfilled;
  `BloodRequestModel.isOpen`/`visibleTo(uid)`; provider `visibleRequests`
  = open + own non-open; `setRequestStatus`/`deleteRequest` (owner-only,
  delete also removes the id from `AppPrefs.recentlyViewedIds`).
- **My Requests**: Profile Details > Create Ads tab (self view) lists own
  requests live with per-card Close/Reopen + Delete actions.
- **Donate toggle**: `donors.available` is the single source — Home header
  Switch and Create Donor consent switch both call
  `BloodDataProvider.setDonorAvailability` (upsert, keeps doc when off);
  `BloodDataService.searchDonorsIn` filters `available` only.
- **Read states**: `ChatConversation.unread` derives from
  `lastReadBy[uid]` vs `lastMessageAt`; `ChatService.markConversationRead`
  merges a server timestamp on open. `AppNotification.read` flag;
  `markRead(id)`/`markAllRead()`; home badge counts unread only.
- **Dates**: `requests.neededBy` + `createdAt` are Firestore Timestamps;
  `BloodRequestModel.dateLabel(lang)` renders localized `d MMM y`
  (English/Arabic month names via `formatDateLocalized`).
- **Urgency**: `requests.urgency` normal|urgent; red badge on
  BloodRequestCard + Post Details when urgent.
- **Stats**: provider streams `users` too; `statsReady`, `usersCount`,
  `availableDonorsCount`, `openRequestsCount`, `urgentRequestsCount`,
  `_tagCounts`/`bestTags` (sorted by real count). Home "Our Contribution"
  and "Activity As" subtitles render these live ('—' while loading).
- **List states**: `ListStatusView` (loading/error+Retry) +
  `RefreshIndicator` on all list screens; `BloodDataProvider.isLoading`,
  `hasError`, `retry()` (cancels + resubscribes streams).
- **App identity**: `android:label="Blood Link"`; launcher icons from
  `assets/logo/logo_small_hq.png` via flutter_launcher_icons (dev dep,
  `flutter_launcher_icons.yaml`) + hand-written `mipmap-anydpi-v26`
  adaptive icon (tool crashes on build.gradle.kts projects).

## 11. ROUND 4 ADDITIONS

- **Group chips**: Home blood-group chips open
  `DonorSearchResultsScreen(bloodGroup: <tapped group>)`.
- **Mood removed**: dead Mood toggle deleted everywhere (Settings row,
  embedded settings page content, delete-account/logout params, AppPrefs
  key, user doc field).
- **Notifications gate**: `AppPrefs.notificationsEnabled` (+
  `notificationsEnabledListenable`) — OFF hides the home badge count and
  the in-app banner; docs still written, screen still live; synced from
  the user doc via `UserProvider.applyFirestoreProfile`.
- **Amount**: `requests.amount` -> `BloodRequestModel.amount`; Post Details
  meta row (water-drop icon, "N units" localized via `unit`/`units`
  strings) + BloodRequestCard subtitle row; absent = hidden.
- **Banner routing**: `openNotificationTarget(context, n)` (top-level in
  notification_screen.dart) — markRead + Chat (`type=='message'`) or
  PostDetails (`type=='request'`, deleted -> snackbar). Home banner
  SnackBar 'View' action uses it.
- **Under-18 notice**: `showDonationAgeNotice()` (single-button
  SettingsConfirmationDialog) when enabling donation with computed age
  < 18 — profile setup step 2 + Home donate switch; informational only.

## 12. ROUND 5 ADDITIONS

- **Chat fix**: rules `allow get` on conversations permits not-yet-existing
  docs (was PERMISSION_DENIED -> chat could never start); new docs write
  `lastMessageAt` at creation; error logs include FirebaseException.code.
- **Recent Posts**: Home shows a 2-column grid (max 4) of compact
  RecentPostCard tiles; `HomeSectionHeader.onSeeAll` opens
  `RecentPostsScreen` (full live list, pull-to-refresh, empty state).
- **No seed**: all demo-data generation removed from the app; empty
  states invite the first action (Create Request / Create Donor / Join
  volunteer team).
- **Avatars**: `AuthTopBar.avatar` slot; chat header shows the other
  participant via `RemoteUserAvatar`; Home/More own-avatar ->
  `ProfileSetupStep1Screen(isEdit: true)`.
- **L10n/RTL**: login link, profile tabs/details, notification titles,
  setup subtitles localized; all blood-group labels forced LTR.
- **Tiles**: `ContributionTile.onTap` routes to live lists;
  `BloodRequestScreen(status/urgentOnly/allGroups)`; new
  `RegisteredUsersScreen`; provider exposes `users`/`usersLoaded`.

## 13. ROUND 6 ADDITIONS

- **Edit request**: Post Details owner row = Edit + Close/Reopen + Delete.
  `CreateRequestScreen(request:)` prefills and calls
  `BloodDataProvider.updateRequest` (merge-set on the SAME doc); button
  reads "Save changes"; pops back to Post Details (live stream).
- **Change password**: Settings row -> `ChangePasswordScreen`
  (current/new/confirm). `AuthService.changePassword` re-auths with
  EmailAuthProvider, `updatePassword`, one `requires-recent-login` retry;
  errors via `authErrorText` + dedicated wrong-current-password text.
- **Delete conversation**: Inbox row trailing icon -> confirm dialog ->
  `ChatService.deleteConversation` (messages subcollection batched, then
  doc). Rules now allow participant delete on conversations + messages.
- **Pagination**: `PagedListView` renders 20/page, auto-loads near the
  end with a loader row, `resetKey` resets on pull-to-refresh. Applied to
  BloodRequestScreen, BloodDonorScreen, RegisteredUsersScreen,
  RecentPostsScreen, SearchResultsScreen, DonorSearchResultsScreen,
  TagDetailScreen. (Client-side paging over the live provider lists;
  counts/search/tags still see full data.)
- **Expiry**: `BloodRequestModel.isExpired` (neededBy >7d past) hides
  requests from `visibleRequests`/all public surfaces; owner still sees
  them in My Requests with an "Expired" chip and can close/delete;
  "I can donate" disabled on expired Post Details.
- **Image messages**: composer image button -> gallery -> Storage
  `conversations/{id}/` -> message `type:'image'` + `imageUrl`.
  `ChatImageBubble` (rounded, capped width, progress overlay for pending
  uploads, tap -> full-screen InteractiveViewer). Inbox shows localized
  "Photo" for image last-messages (`lastMessageType`). Storage rules
  updated for the conversations/ path.

## 14. DONATION LIFECYCLE (redesign round — pledges / fulfilment / history / favourites)

Data model (Firestore):
- `requests/{id}/pledges/{pledgerUid}` — one pledge per user (doc id = uid,
  fields: uid, name, avatarUrl, status:'pending', createdAt).
- `requests/{id}.pledgedUnits` — denormalized pledge counter; non-owners
  may only change it by exactly +/-1 while their pledge doc exists/doesn't
  (firestore.rules `pledgeCountUpdate`).
- `users/{uid}/donations/{requestId}` — one record per completed donation
  (requestTitle, hospitalName, bloodType, amount, city, donorUid,
  markedByUid, createdAt). Written ONLY by the fulfilled request's owner.
- `donors/{id}.lastDonationAt` — stamped on fulfilment; non-owners may
  change only this field.
- `users/{uid}.favourites` — array of donor owner uids.

Flow:
- Post Details "I can donate" -> `PledgeService.pledge` (doc + counter +
  owner "pledged to donate" notification) then opens chat as before.
  Already-pledged users see "You pledged to donate" + Cancel pledge
  (confirm -> delete doc + decrement). Contact card shows
  "N people pledged to donate" -> pledges dialog (avatar/name/date).
- Owner manage row gains "Mark fulfilled" (hint appears when
  pledgedUnits >= requested amount) -> `BloodDataProvider
  .markRequestFulfilled`: status='fulfilled', then per pledger a
  donation record + lastDonationAt stamp + thank-you notification +
  AUTO thank-you note (`ThankYouService.postThanks` with the localized
  default 'Thank you for your donation!' — skipped when a
  `{requestId}_{pledgerUid}` doc already exists so custom owner notes
  are never overwritten; best-effort, never fails fulfilment).
  Closing a request notifies every pledger ("closed before your
  donation"). Fulfilled requests stay visible only to the owner.
- "My donations" (More menu -> `MyDonationsScreen`): donation history +
  90-day eligibility countdown from the newest record.
- Home stats "Blood given" = live count of `users/{uid}/donations`
  (`DonationService.donationCountStream`), not donor entries.
- Donor cards (`BlDonorCard`) show a star (favourites, synced on the
  user doc via `UserService.toggleFavouriteWithNotice` — starring
  notifies the donor) and "Last donation: Xd ago" when stamped.
  Blood Donar screen has a "Favourites" filter pill; Profile Details
  shows a star on other users' profiles.
- More screen profile header shows a live completeness bar
  (`UserModel.completenessPercent`, 9 fields across the 3 setup steps);
  tapping it opens the first incomplete step.

New files: `lib/features/requests/data/models/pledge_model.dart`,
`lib/features/requests/data/models/donation_record.dart`,
`lib/features/requests/data/services/pledge_service.dart`,
`lib/features/requests/data/services/donation_service.dart`,
`lib/features/requests/presentation/screens/my_donations_screen.dart`.

## 15. BUG-FIX + FEATURES ROUND (redesign — 20 device-testing items)

- **Location model**: Egypt is the only country; one shared governorate
  list in `lib/core/constants/profile_options.dart` feeds profile setup,
  Create Request, filters and pickers. `DirectoryListingModel` gained
  `governorate`/`latitude`/`longitude` and a real per-governorate
  ambulance/blood-bank dataset (`ambulancesFor`/`organizationsFor`);
  cards show a location action -> `MapsLauncher` (geo: or name search).
- **Scoping**: `BloodDataService` queries accept a governorate scope;
  Home blood-supply capsules and donor results show "My governorate" /
  "All Egypt" and always derive counts from live Firestore.
- **Auth**: Google Sign-In via `google_sign_in` + Firebase Google
  provider (`AuthService.signInWithGoogle`, `AuthSession`,
  `UserService.ensureProfileForSocialSignIn`); `SocialButtonsRow` is
  Google-only. Password minimum unified at 6 chars everywhere.
- **Chat**: conversations are created lazily on first send
  (`ChatService.conversationIdFor`/`_ensureConversation`); rules permit
  reading messages on a not-yet-created parent. Header avatar opens the
  participant's profile (org chats use `org_*` ids and skip this).
- **Create Request**: selectable + custom `#tag` chips stored on the
  request doc; amount must be a whole number >= 1.
- **Notifications**: in-app banner auto-dismisses after 3 s (tap still
  navigates); new-request broadcasts target only users whose
  `city`/governorate matches the request's.
- **Privacy**: Donate Us shows aggregate supporter stats only; user
  email is visible only on your own profile; `RegisteredUsersScreen`
  deleted.
- **Navigation**: `lib/core/navigation/home_tabs.dart` `goToHomeTab` is the
  single router for the Home/Search/More pill on every screen that
  shows it (pushReplacement, no stacking).
- **Index-free queries**: `WatchService.myWatchesStream`,
  `MyPledgesScreen._indexStream` and `LeaderboardService.monthlyStream`
  query by equality only and sort/limit client-side, so they work with
  or without the composite indexes now declared in
  `firestore.indexes.json` (watches, pledge_index, leaderboard —
  deployed). Their error states have real retry (StreamBuilder key
  bump resubscribes).

## Mega feature round (upgrade branch)

22 features + 8 screen upgrades + a logic-repair pass, all wired to
Firestore/Storage through existing services. Highlights:

- Emergency SOS center (call 123, emergency contact, WhatsApp/SMS
  location share, nearest blood banks).
- Campaigns = requests with isCampaign + campaignGoal and progress rings.
  `CampaignDetailScreen` shows the pledger list (names/avatars) ONLY to
  the campaign owner; everyone else sees the progress ring, units and a
  pledger COUNT — never who pledged.
- Certificates, badges/levels, verified-donor check, monthly leaderboard
  (opt-in), thank-you wall, saved-search watchlist, my pledges, blood
  banks directory with open-now hours, announcements board, health tips
  hub, donation reminders, request report photos, share request,
  referral codes, donor availability schedule, demand ranking, urgent
  countdown chips, Arabic-aware search, donor QR card, granular
  notification prefs + auto dark schedule.
- Upgrades: time-of-day greeting + eligibility countdown on Home,
  search filter bar, chat read receipts + delete-for-me, pledges
  avatars/dates, branded empty states with actions, profile badges +
  QR entry, request sort menu.
- Logic repairs: Google-account password/delete guards, photoURL avatar
  fallback, deleted-user rendering, governorate prompt, fulfilled-only
  eligibility, owner fulfilment nudge.

## Evolution round — final feature + consistency pass (evolution branch)

16 features, one commit each, all on live Firestore data:

- **T1 Supply consistency**: Blood Supply card has a persisted
  My-governorate / All-Egypt scope (`supplyScopeAll` on the user doc);
  counts derive only from live donors in that scope; donor `city` is
  synced to the owner user doc (`UserService.syncDonorCity`) plus a
  one-time alignment pass.
- **T2 Ratings**: request owners rate each pledger 1–5 + comment after
  fulfilment (`ratings` subcollection, one per request+donor); donor
  aggregates `ratingSum`/`ratingCount` on the donors doc.
- **T3 Readiness quiz**: `donation_quiz_dialog.dart` gates every pledge;
  result stored on the pledge doc.
- **T4 Bank booking**: `bookings` collection — date + slot per bank,
  live day count, user cancel; see `bank_booking_sheet.dart`.
- **T5 On-my-way**: pledge fields `onMyWay/onMyWayAt/arrived`;
  owner "Confirm arrival" increments `collectedUnits`.
- **T6 Health log**: optional Hb/BP after fulfilment in
  `health_logs`, rendered inline on My donations.
- **T7 Chat safety**: `blocks` + `reports` collections; blocked
  counterpart messages hidden, inbox rows greyed, conversation create
  blocked both directions; unblock in Settings → Blocked users.
- **T8 Weekly digest**: once-per-week dialog counting matching requests,
  pledges and donations (`weekly_digest_service.dart`).
- **T9 Hospital requests**: `requestType`/`hospitalName` + HOSPITAL chip.
- **T10 Urgent-first**: global sort in `visibleRequests` plus custom
  sorts on request/campaign screens.
- **T11 Expiry nudges**: `expiryNudgeSent` one-time owner notification
  when `neededBy` passes; Expired badge until owner acts.
- **T12 Resend verification**: Settings row reloads `emailVerified` and
  resends the link.
- **T13 Share history**: My donations exports formatted text via share
  sheet.
- **T14 Beginner guide**: `guide_screen.dart`, 4 steps, Home card +
  empty-state entry, `AppPrefs.guide_seen`.
- **T15 Compatibility strip**: Post Details lists donor groups
  compatible with the request group (`BloodDataService.compatibleDonors`).
- **T16 Emergency contact**: name + phone in Settings
  (`emergencyContactName`/`emergencyPhone`), shown on QR card + SOS.

New collections and their rules: `bookings`, `health_logs`, `blocks`,
`reports`, `ratings` (+ donor aggregate fields). Composite indexes:
bookings (bankId+userId+createdAt), blocks (blockerId+createdAt).
Deployed to blood-link-5535e.

## Polish round (evolution — audit gap closure)

- All hard-coded colours in screens/widgets tokenized to BlColors.
- Fulfilment now prompts ratings for each unrated pledger immediately.
- BookingService.book returns BookResult {booked, duplicate, failed};
  one active appointment per user/bank/day enforced before write.
- setRequestStatus(non-open) clears pledge onMyWay flags; rules permit
  the owner exactly those two fields on pledges.
- Passed donation-quiz answers cached in AppPrefs per
  (uid, requestId) as JSON; reused instead of re-asking.

## Assistant round (assistant branch)

- **server/**: standalone Node.js proxy (express only, no DB) bridging the
  app to Gemini `generateContent`; bilingual system prompt, per-IP rate
  limit, typed error mapping, `/health`. Run locally (`node index.js`,
  env `GEMINI_API_KEY`, `PORT`) or deploy on Render. See
  `server/README-server.md`.
- **New screen**: `lib/features/assistant/presentation/screens/ai_chat_screen.dart` — AI health
  Q&A chat (bubbles, typing dots, error+retry, STT mic, per-bubble TTS,
  auto-read toggle, 5 s cooldown).
- **New services**: `assistant_service.dart` (HTTP client + typed errors +
  12-turn history), `assistant_nav_tracker.dart` (current screen
  ValueNotifier), `screen_reader_registry.dart` (screen→summary map for
  TTS), `assistant_floating_button.dart` widget (draggable button +
  bottom sheet: Ask / Read screen / Voice command; inserted only in
  main.dart's builder Stack; hidden on auth screens and when signed out
  or disabled).
- **New plugins**: `speech_to_text`, `flutter_tts`, `permission_handler`.
- **New prefs**: `assistant_enabled` (true), `assistant_auto_read`
  (false), `settings_vibrate` (true → `HapticFeedback.mediumImpact()` in
  `InAppBanner.show`).
- **Settings**: new Accessibility section with 3 switches.
- **Manifest**: `usesCleartextTraffic="true"` for the plain-HTTP local
  assistant server.

## Full-project fix round (assistant branch)

- **Search fix**: `BloodRequestModel.isDonorEntry` flag replaces the
  `phone != null` heuristic — requests (which always have a phone) no
  longer render as donor cards in combined search.
- **Chat hardening**: blocks enforced at rules level (message create,
  both directions) AND in `ChatService` send paths + notification
  fan-out; sends are one `WriteBatch` (message + conversation
  metadata); voice notes capped at 60 s and the 1,000,000-char audio
  rule matches the pipeline ceiling; delete-for-me prunes every local
  cache; read receipts mark on mount and on markers-snapshot confirm.
- **Requests/pledges**: pledges allowed only on open requests and never
  by the owner (service + rules + campaigns screen); "Cancel pledge"
  independent of the donate gate; thank-yous are create-only; fulfilment
  awaits every pledger write and reports partial failures by name;
  "Reopen" only exists for `closed`, never `fulfilled`.
- **Home/settings**: donor toggle requires a real blood group (no O+
  default) with rollback + localized nudge; `_alignDonorCities` touches
  only the current user's donor doc; recently-viewed stores
  newest-last; theme picker highlights the selected mode; identical
  auto-dark hours rejected; settings switches persist via
  `updateRaw` → bool with rollback on failure; emergency-contact
  controllers disposed; emergency launches wrapped (tel/sms/whatsapp/
  mailto/geo/https `<queries>` added); certificate share null-safe;
  donate-us email display == mailto target; diastolic >= systolic
  rejected in health log; donor schedule no longer latches on an empty
  donors list and validates from < to.
- **Content**: leaderboard retry recreates the stream; ranks use the
  full list; tag counts over `visibleRequests`; dead `onRetry` handlers
  replaced by stream-resubscribe; `InAppBanner` `onDismissed` fires from
  dispose.
- **Assistant**: `server/knowledge.js` bilingual KB (16 topics) —
  keyword-scored instant answers (`source:'kb'`) with the full KB
  appended to the Gemini system prompt otherwise (`source:'ai'`);
  `GET /assistant/topics`; `personal` own-data block sanitized and
  forwarded per-request only; trust proxy only in production;
  model fallback only on 404+not-found; client sends real locale +
  personal context, shows "From the app" chip, 504 → distinct timeout
  message, failed turns excluded from history, session reset on
  sign-out. See `docs/specs/assistant.md`.
- **Firestore rules** (`firestore.rules`, NOT yet deployed): message
  create gains the two block checks; `requests`/`donors`/`notifications`
  creates cap free-text/URL-array fields; `conversations` update limited
  to `['lastMessage','lastMessageType','lastSenderId','lastMessageAt',
  'lastReadBy','blockedBy']`; `blocks` get allows reading non-existent
  docs; pledges create requires parent `status=='open'`, arrival update
  requires `arrived==false`; volunteers write `mobile` to an
  owner-only subcollection instead of the public doc.
- **Firestore indexes** (`firestore.indexes.json`, NOT yet deployed):
  bookings `(bankId ASC, date ASC)` and `(bankId ASC, userId ASC,
  date ASC)`; ratings `(requestId ASC, requestOwnerId ASC)`;
  notifications `(userId ASC, read ASC)`.
- **i18n**: ~35 new EN→AR keys (notification bodies that are stored in
  English — 'Sent a photo', 'New favourite', section labels, FAQ Q&A,
  new dialogs); NotificationRow subtitle/linkLabel/section labels,
  FAQ, volunteer errors, compatibility 'Recipient', 'Expired' badge,
  'User' fallbacks, 'Edit profile' semantics, home supply-cap
  semantics, privacy-policy Arabic body.
