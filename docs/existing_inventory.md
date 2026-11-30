# Combined notes

## Added in this branch

# Existing inventory

Map of reusable code already in the project. Check this list before creating any
widget, style, constant, controller, or model. Reuse first; extend old code with
optional parameters instead of duplicating it.

## State management

- `lib/main.dart` — `ChangeNotifierProvider<UserProvider>` registered once above `MaterialApp`; delegates the route table to `AppRouter`.
- `lib/core/user_provider.dart` — global `ChangeNotifier` holding the single `UserModel` (name, mobile, email, blood group, country, city, date of birth, gender, donate preference, about) with update methods.
- `lib/core/user_model.dart` — immutable single user record (name, mobile, email, blood group, country, city, date of birth, gender, donate preference, about) + `copyWith`, equality, `hasProfileInformation`, `hasBasicInformation`, computed `age`.
- `lib/core/donor_model.dart` — immutable sample donor row for the Blood Donar list (name, phone number, blood group).

## Theme / constants

- `lib/core/app_colors.dart` — shared palette; Inbox screen adds search background `#F5F5F8`, hairline `#EBEBEB`, timestamp `#858585`, blue dot `#08A9E6`: primary red `#FF4747`, field border `#E5E7EB`, upload dashed border `#E0E0E9`, social background `#F5F5F7`, hint `#9CA3AF`, text `#111111`, success green, error red `#F44336`, divider `#F4F4F7`, disabled primary `#FFDADA`, avatar wash `#FFEDED`, profile placeholder `#757575`, muted icon `#828282`; notification green `#2CC485`, red `#F45152`, blue `#1778F2`, subtitle `#717887`; canonical exact black `ink` (`#000000`, with `notificationText` as an alias); Create Request form border `#E5E5E5` and hint `#9B9999`; Search adds tag fill `#FFF0F0`, field border `#F4F4F8` and inactive-nav gray `#757C8B`.
- `lib/core/app_sizes.dart` — shared page gutter `20`, profile avatar/field/dropdown/button heights and profile gaps, the date-age gap and about-box height for Basic Information, upload-box/dash/hint/button sizes for Upload Your Image, the profile-details card/row/social and Create Ads badge/card measurements, the Blood Donar place-selector/card/avatar/drop/filter sizes, notification badge/text/gap/divider measurements, Create Request top-bar/field/dropdown/tap-padding/text-area/button measurements, and Search top-bar/field/chip/tag/card/bottom-nav measurements.
- `lib/core/app_text_styles.dart` — shared text styles: screen title, section title, body, muted body, profile meta, field label/hint/value, caption, error text, button label, top-bar title, OR divider, link, link action, donor-list header/value, donor name/phone, filter label, notification top-bar/section/title/subtitle/time; Create Request adds 12px `formLabel`/`formHint`/`formValue` and reuses `notificationTopBarTitle` for its exact-black 18px title; Search adds `searchSectionTitle`, `searchFieldHint`, `searchTagLabel`, `searchCardTitle`, `searchCardMeta`, `searchPhone` and `searchNavLabel`.
- `lib/core/app_routes.dart` — named-route constants: login, sign-up, forget-password, verification-code, profile-setup, profile-basic-info, profile-photo, profile-details, blood-donors, notification, inbox, create-request, search.
- `lib/core/app_router.dart` — single named-route table (`AppRouter.routes`) mapping every `AppRoutes` name to its screen, including Search; `main.dart` registers this table on `MaterialApp`.
- `lib/core/profile_options.dart` — placeholder blood group, gender, donate-blood, country, city catalogues + `citiesFor(country)`.
- `lib/core/app_validators.dart` — pure validators for name, mobile, password.
- `lib/core/text_controller_sync.dart` — `syncTextController` helper that mirrors a shared value into a screen's editing buffer without moving the caret.

## Controllers

- `lib/core/auth_form_controller.dart` — text controllers + field errors + validation for the auth forms (name, mobile, password).

## Shared widgets

- `lib/widgets/auth_widgets.dart`
  - `AuthTopBar` — back arrow (48 x 48 tap target, "Back" semantics label) + optional centered title + full-width divider; optional divider height/color and optional `titleStyle` (default keeps the old auth title style); optional `showBackButton` hides the arrow for root screens like Search.
  - `LabeledTextField` — label above a text field, optional error under it; `compact` variant = 40 px profile field, configurable radius; optional `suffixIcon`, `readOnly`, `onTap` for date-picker fields; optional label/hint/value styles, border color, height, label gap, tap padding, text input action and autofill hints (defaults keep old screens unchanged).
  - `PrimaryButton` — full-width red button, disabled pale style, configurable height/radius; optional `keepDisabledStyle` keeps the pale look while still tappable (pending destinations).
  - `SocialButtonsRow` — Facebook + Google buttons using SVG assets (private `_SocialButton`).
  - `OrDivider` — `──── label ────` divider.
  - `BottomLinkRow` — centered question + red action link.
- `lib/widgets/profile_widgets.dart`
  - `ProfileAvatar` — pale red circle with custom-painted person outline or an optional custom `child` icon, configurable size.
  - `ProfileSetupHeader` — profile-step title + optional trailing action + subtitle + hairline divider.
  - `ProfileStepScaffold` — shared page skeleton for the profile steps: top bar, header, avatar, section title, scrollable form children and bottom action button; optional `pinActionToBottom` keeps the button fixed while the form scrolls.
  - `LabeledTextArea` — label + fixed-height multi-line text box (About yourself), configurable height/radius/error and optional label/hint/value styles, border color, label gap, input action and autofill hints.
  - `LabeledDropdownField<T>` — label + bordered 44 px dropdown with hint/value, configurable height/radius; optional label/hint/value styles, border color, label gap, chevron size/color and tap padding.
  - `DashedUploadBox` — tappable dashed rounded upload area with centered icon + label, configurable size/colors/dash.
- `lib/widgets/profile_details_widgets.dart`
  - `ProfileDetailsHeader` — centered avatar, name, blood line and Chat/Call action buttons.
  - `ProfileDetailsActionButton` — compact 113 x 44 filled or outlined profile action.
  - `ProfileDetailsTabBar` — two-label tab header with active red underline.
  - `ProfileDetailRow` — 49 px icon + label + right-aligned value row.
  - `ProfileSocialButton` — 48 x 48 white square with a brand-colored icon and border; optional `semanticLabel` for screen readers.
  - `ProfileAdCard` — blood-type badge + ad title + hospital/date metadata card.
- `lib/widgets/blood_donor_widgets.dart`
  - `DonorPlaceSelector` — "Select place / Dhaka" row with a 48 px tap target and semantics.
  - `BloodGroupDrop` — custom-painted blood drop with the group text inside (no artwork asset); optional `filled`, width/height, colors and text size extend it for the solid Search drops while old outlined usages are unchanged.
  - `BloodDonorCard` — bordered donor row: pale blood-group avatar, name and red phone line; optional tap callback.
  - `BloodFilterChip` — floating white/red "B+ Blood" pill with a 48 px tap target.
- `lib/widgets/notification_widgets.dart`
  - `NotificationBadge` — 56 px colored circle with a white built-in icon and semantics label.
  - `NotificationSectionLabel` — `Today` / `Yesterday` group label.
  - `NotificationRow` — tappable badge + title + subtitle + optional inline link + time row with an inset divider; empty callbacks only.
- `lib/widgets/inbox_widgets.dart`
  - `InboxSearchField` — rounded `#F5F5F8` search field, leading search icon, `Search name` hint, owns + disposes a `TextEditingController`, no logic; optional height/radius/icon/hint/border/autofill overrides let Search reuse it without changing Inbox.
  - `InboxChatRow` — tappable chat row: `ProfileAvatar`, name, optional `#08A9E6` blue dot, right-aligned timestamp, message preview; empty callback only.
- `lib/widgets/search_widgets.dart`
  - `SearchBloodGroupChip` — bordered tile with a solid red `BloodGroupDrop`, responsive width, 48+ tap target.
  - `SearchTagChip` — pale-red pill with transparent padding for a 48 px tap target.
  - `SearchRequestCard` — bordered blood-request row with solid B+ drop, title and red hospital/calendar metadata icons.
  - `SearchDonorCard` — bordered donor row with solid drop, name and red phone line; separate from `BloodDonorCard` because that widget paints a pale circular avatar.
  - `SearchBottomNav` — Home / Search / More bar with Search selected, semantics and empty callbacks.
- `lib/widgets/app_feedback_widgets.dart`
  - `ButtonLoadingIndicator` — small spinner for primary buttons.
  - `AppFullScreenLoader` — centered page spinner with optional message.
  - `AppErrorView` — centered error state with optional Retry.
  - `AppEmptyState` — centered empty state with optional action.
  - `showAppConfirmDialog` — two-action confirmation dialog returning `bool`.
  - `showAppSnackBar` — floating snackbar helper with an error color variant.

## Screens

- `lib/screens/login_screen.dart` — Login (mobile + password, forgot password link, social buttons, signup link).
- `lib/screens/sign_up.dart` — Sign Up (name, mobile, password, social buttons, login link).
- `lib/screens/forget_password.dart` — Forget Password (mobile field + Send).
- `lib/screens/verification_code.dart` — Verification Code (5 OTP boxes, resend text/link, Verify).
- `lib/screens/profile_setup.dart` — Profile Setup step 1 "Personal Information" (name, mobile, blood group, country, city, Next → Basic Information).
- `lib/screens/profile_basic_info.dart` — Profile Setup step 2 "Basic Information" (date of birth + age, gender, donate preference, about, Skip/Next → photo step).
- `lib/screens/profile_photo.dart` — Profile Setup step 3 "Upload Your Image" (dashed photo upload area, 1MP note, Skip, disabled Home).
- `lib/screens/profile_details.dart` — Profile Details with About (detail rows, About text, social buttons) and Create Ads (blood-request ad card) tab states, reading the shared user.
- `lib/screens/blood_donor.dart` — Blood Donar donor list (place selector, 8 sample donor cards, floating B+ Blood filter); donor card opens Profile Details.
- `lib/screens/notification_screen.dart` — Notification list with Today/Yesterday groups and four read-only tappable rows; all row/link callbacks empty.
- `lib/screens/inbox_screen.dart` — Inbox chat list: shared `AuthTopBar`, `InboxSearchField`, three sample `InboxChatRow`s; empty callbacks.
- `lib/screens/create_request.dart` — Create Request blood-request form: 10 labelled fields/dropdowns + Get Started; UI only, controllers disposed, route registered, no incoming link yet.
- `lib/screens/search_screen.dart` — Search: shared top bar (no back), reusable search field, blood-group drops, tags, request/donor cards and bottom nav; donor card opens Profile Details, all other actions empty.

## Assets

- `assets/images/Icons/ArrowBack.svg`
- `assets/images/Icons/DividerTopPages.svg` (currently unused; top bars use a `Container` divider)
- `assets/images/Icons/Facebook.svg`
- `assets/images/Icons/FacebookWord.svg`
- `assets/images/Icons/IconGoogle.svg`
- `assets/images/Icons/GoogleWord.svg`

## Dependencies

- `flutter`, `cupertino_icons`, `flutter_svg`, `provider`. No font package; the app uses Flutter's default font.

## Session notes

- 2026-11-26 continuation: no new files were created or deleted. All entries
  above were verified against the current `lib/` tree and remain accurate.
- 2026-11-26 Notification session: added `notification_screen.dart` and
  `notification_widgets.dart`; notification colors/sizes/text styles were merged
  into the existing shared theme files, the notification route into the existing
  route constants/table, and `AuthTopBar` gained an optional `titleStyle` with the
  old style as its default. No old file was deleted; `main.dart` only gained the
  route table and had two unused imports removed. Nothing was merged into a
  separate new constants file, since the existing theme files own those values.

## 2026-11-26 Inbox session

- Created `lib/screens/inbox_screen.dart`, `lib/widgets/inbox_widgets.dart`
  (`InboxSearchField`, `InboxChatRow`), `docs/specs/inbox.md`.
- Reused `AuthTopBar`, `ProfileAvatar`, existing `AppTextStyles`, `AppColors`,
  `AppSizes`; added only `inbox*` entries to the shared theme files; added
  `AppRoutes.inbox` (`/inbox`) + `AppRouter` entry. No old widget redesigned;
  nothing merged away; no files deleted.
- Inbox screen recovered via OCR + pixel analysis (model cannot view images);
  unclear items listed in `docs/specs/inbox.md`.

## 2026-11-26 Create Request session

- Created `lib/screens/create_request.dart` and `docs/specs/create_request.md`;
  added `AppRoutes.createRequest` + route table entry.
- Reused `AuthTopBar`, `PrimaryButton`, `LabeledTextField`, `LabeledTextArea`,
  `LabeledDropdownField`, `ProfileOptions` and the shared theme files. No new
  widget/constant file was created; the new 12px form styles and measurements
  were added to the existing theme files, and the form widgets were extended
  with optional parameters whose defaults keep old screens unchanged.
- Duplicates merged away: the exact-black `ink` is canonical (with
  `notificationText` as an alias), and the Create Request top bar reuses
  `AppTextStyles.notificationTopBarTitle` instead of a duplicate style.
- The design image could not be displayed to this model; text/layout were
  recovered with Windows OCR + pixel analysis (see the spec for uncertainties).

## 2026-11-27 Search session

- Created `lib/screens/search_screen.dart`, `lib/widgets/search_widgets.dart`,
  `docs/specs/search.md`; added the Search route to the existing constants and
  route table, and added Search colors/sizes/styles to the existing theme files.
- Reused and extended three old widgets instead of duplicating them:
  `AuthTopBar` (`showBackButton`), `InboxSearchField` (height/radius/icon/hint/
  border/autofill overrides) and `BloodGroupDrop` (`filled`, size, colors, text
  size). All old usages keep their previous look and behaviour (verified by
  searching every usage and by `flutter analyze`).
- Kept `SearchDonorCard` separate from `BloodDonorCard`: the old card always
  paints a pale circular avatar, while the Search design uses a bare solid drop;
  adding a stack of style overrides would have made the old widget unclear.
- No files were deleted; no new package was added; specs and action-map paths
  still point to the code files listed above.


## Existing notes from the remote branch

# Existing project inventory

Reusable code that already exists in the project. Check this file before creating any new widget, style, constant, controller, or model.

## Entry point / theme
- `lib/main.dart` — App entry point. `MaterialApp` with Material 3, `colorSchemeSeed` `0xFFFF4747`, named routes via `initialRoute: AppRoutes.splash` + `AppRouter.onGenerateRoute`. No state-management package.
- `lib/core/app_routes.dart` — `AppRoutes`: every route name (`/`, `/welcome`, `/login`, `/sign-up`, `/forgot-password`, `/verification-code`, `/inbox`, `/work-as-volunteer`, `/chat`, `/tags`, `/tag-detail`, `/faq`, `/blog`, `/settings`, `/all-screens`).
- `lib/core/app_router.dart` — `AppRouter.onGenerateRoute`: builds every screen; passes the phone number to Verification Code through route arguments; unknown routes fall back to Splash. Also owns every named-route transition (`toWelcome`, `toLogin`, `toSignUp`, `toForgotPassword`, `toVerificationCode`, `toHome`, `toWorkAsVolunteer`, `toChat`, `toTags`, `toTagDetail`, `toFaq`, `toBlog`, `toSettings`, `toAllScreensFlow`).
- `lib/core/app_colors.dart` — `AppColors`: primary `0xFFFF4747`, fieldBorder `0xFFE5E7EB`, socialBackground `0xFFF5F5F7`, hint `0xFF9CA3AF`, text `0xFF111111`, success `0xFF22C55E`, successBackground `0xFFE8F8EE`, searchBackground `0xFFF3F4F6`, subtitle `0xFF6B7280`, divider `0xFFE5E7EB`, adminAvatarBackground `0xFFFDE8E8`, avatarPlaceholderBackground `0xFFF5F5F7`, volunteerRole `0xFF656C7D`, chatBubbleIncoming `0xFFF5F5F8`, chatBubbleOutgoing `0xFF08A9E6`, imagePlaceholder `0xFFE5E5E5`. Central palette for all screens.
- `lib/core/app_text_styles.dart` — `AppTextStyles`: pageTitle, sectionTitle, conversationTitle, conversationSubtitle, conversationTime, searchHint, body, bodyMuted, onPrimary, volunteerRole, buttonLabel, chatMessage, chatMessageOutgoing, chatHint, listTitle, listSubtitle, faqAnswer. Auth screens keep their inline styles.
- `lib/core/app_dimens.dart` — `AppDimens`: shared spacing (`xs`…`xxl`), screen padding, button height, field/search radius, search height, avatar/badge sizes, plus volunteer card/avatar/row, chat, tags, tag-detail, blog and settings constants.

## Controllers
- `lib/core/auth_form_controller.dart` — `AuthFormController`: owns name/mobile/password `TextEditingController`s + error strings, `validate({requireName})`, `dispose()`. Used by Login and Sign Up.
- `lib/core/app_validators.dart` — `AppValidators`: static name/mobile/password validators. Used by `AuthFormController` and Forget Password.
- `lib/core/auth_session.dart` — `AuthSession`: local in-memory signed-in state (`isLoggedIn`, `signIn`, `signUp`, `signOut`). No package, no backend; created in this session.

## Models
- `lib/models/welcome_model.dart` — `OnboardingModel`: image asset, title, description for the onboarding pages.
- `lib/models/conversation_model.dart` — `ConversationModel`: name, message preview, time, unread count, optional avatar asset, admin flag. UI data for Inbox rows.

## Screens (already built — do not rebuild)
- `lib/screens/splash_screen.dart` — `SplashScreen`: logo splash, auto-advances to `Welcome` after 3 s.
- `lib/screens/welcome_screen.dart` — `Welcome`: 3-page onboarding carousel, Skip/Get Started → Login.
- `lib/screens/login_screen.dart` — `LoginScreen`: mobile + password, forgot password link, social buttons, Sign Up link.
- `lib/screens/sign_up.dart` — `SignUpScreen`: name + mobile + password, social buttons, Login link.
- `lib/screens/forget_password.dart` — `ForgetPasswordScreen`: mobile field, Send → Verification Code.
- `lib/screens/verification_code.dart` — `VerificationCodeScreen`: 5-box OTP row, resend link, Verify button.
- `lib/screens/inbox_screen.dart` — `InboxScreen`: header + search field + 3 conversation rows with unread badge. Built in this session.
- `lib/screens/work_as_volunteer_screen.dart` — `WorkAsVolunteerScreen`: thin UI-only screen for screen 37 (hero card, intro copy, 3 volunteer rows).
- `lib/screens/chat_screen.dart` — `ChatScreen`: centred contact title, 5 message bubbles and a bottom composer (controllers owned locally, send callback empty).
- `lib/screens/tags_screen.dart` — `TagsScreen`: four bordered tag cards with title/request-count subtitle.
- `lib/screens/tag_detail_screen.dart` — `TagDetailScreen`: two red-icon detail cards with hospital/date rows.
- `lib/screens/faq_screen.dart` — `FaqScreen`: five numbered FAQ entries with full-width dividers.
- `lib/screens/blog_screen.dart` — `BlogScreen`: search field, featured image card and three thumbnail article rows.
- `lib/screens/settings_screen.dart` — `SettingsScreen`: nine pastel-icon setting rows with dividers.

## Shared widgets
- `lib/widgets/auth_widgets.dart` — `AuthTopBar` (back arrow + optional centered title + divider; optional `titleStyle`, `showDivider` and `onBack`, back button has a "Back" Semantics label), `LabeledTextField` (label + outlined field + error text), `PrimaryButton` (full-width red 48 px button), `SocialButtonsRow` (+ private `_SocialButton`), `OrDivider`, `BottomLinkRow`.
- `lib/widgets/elevated_button_widget.dart` — `CustomElevatedButton`: onboarding Next / Get Started button tied to a `PageController`.
- `lib/widgets/search_field.dart` — `SearchField`: filled pill search input with magnifier icon; caller owns the controller.
- `lib/widgets/conversation_tile.dart` — `ConversationTile`: avatar (admin drop / photo / placeholder), name, unread badge, time, message preview, indented divider; private `_ConversationAvatar`, `_UnreadBadge`.
- `lib/widgets/app_feedback.dart` — generic feedback widgets: `ButtonLoadingIndicator`, `FullScreenLoader`, `ErrorView` (retry), `EmptyStateView`, `showConfirmDialog`, `showAppSnackBar`. Not connected to logic yet.
- `lib/widgets/volunteer_hero_card.dart` — `VolunteerHeroCard`: red card with hero copy, 48 px tap-target Join Now button and the exported team illustration.
- `lib/widgets/volunteer_tile.dart` — `VolunteerTile`: bordered volunteer row with photo placeholder, name and role.
- `lib/widgets/chat_message_bubble.dart` — `ChatMessageBubble` + `ChatMessageRow`: incoming/outgoing bubbles with reserved avatar column.
- `lib/widgets/labeled_list_card.dart` — `LabeledListCard`: bordered title/subtitle card (defaults to Tags dimensions; callers can override height/radius).
- `lib/widgets/tag_detail_card.dart` — `TagDetailCard`: large heart, title and two material-icon metadata rows.
- `lib/widgets/blog_cards.dart` — `BlogFeaturedCard` + `BlogArticleRow`: rounded image placeholders with title/date overlays or text column.
- `lib/widgets/settings_row.dart` — `SettingsRow`: 48 px row with pastel icon bubble, optional red accent and bottom divider.

## Assets available
- `assets/images/Icons/`: ArrowBack.svg, DividerTopPages.svg, Facebook.svg, FacebookWord.svg, GoogleWord.svg, IconGoogle.svg.
- `assets/logo/`: Blood Link.svg, logo_small_hq.png.
- `assets/welcome_images/`: hero_illustration_hq.png, Groups_hq.png, Image_hq.png + SVG originals.
- `assets/images/photos/`: `Smiling Blood Donation Team Against Globe_37.png` (exported screen-37 illustration).

## Styles / conventions
- White scaffold background, 20 px screen padding, red primary, 6 px field/button radius, system default font, `SafeArea` + `SingleChildScrollView` on every screen.
- State management: none (plain `StatefulWidget` + `setState`, plus the local `AuthSession` singleton). Do not add a package.

## Developer preview helpers
- `lib/all_screens_flow.dart` — `AllScreensFlow`: ordered `PageView` wrapper (Chat → Tags → Tag → FAQ → Blog → Settings) with 48 px Previous/Next controls. Reuses the six screen widgets; screen implementations remain separate.


## Added in the 20-task bug-fix round (redesign branch)

- `lib/navigation/home_tabs.dart` — `goToHomeTab(context, index)`: shared
  pushReplacement router for the Home/Search/More pill nav; use it on any
  screen that shows `HomeBottomNav` so all three tabs respond.
- `lib/core/utils/maps_launcher.dart` — `MapsLauncher`: opens Google Maps
  via geo:/maps URLs (coordinates, or name+governorate search fallback)
  with url_launcher; no map SDK.
- `lib/models/directory_listing_model.dart` — extended with `governorate`,
  `latitude`, `longitude`; per-governorate ambulance/organization dataset
  with `ambulancesFor`/`organizationsFor` filters.
- `lib/core/auth_session.dart` — `signInWithGoogle()` + `AuthService`
  Google provider path (google_sign_in ^7.2.0); Facebook removed.
- `lib/screens/chat_screen.dart` — conversations created lazily on first
  message (`ChatService.conversationIdFor`/`_ensureConversation`); header
  avatar opens the other user's profile (skips `org_*` ids).

## Added in the voice-messages round (voice branch)

- `lib/core/utils/audio_pipeline.dart` — `AudioPipeline`: voice-note size
  limits (60 s, 300 KB target, 700 KB hard cap), base64 data-URI
  encode/decode, `m:ss` duration formatting; `VoiceTooLargeException`.
- `lib/services/voice_player.dart` — `VoicePlayerService`: app-wide
  single `AudioPlayer` (audioplayers); `activeId`/`isPlaying`/`position`
  ValueNotifiers, `toggle(id, bytes)`/`stop()`; one voice plays at a
  time, BytesSource playback (no temp files).
- `lib/widgets/chat_message_bubble.dart` — added `ChatVoiceBubble`
  (play/pause + progress + duration, sending/failed states);
  `ChatMessageRow` gained `audioBase64`/`audioBytes`/`voiceDurationMs`/
  `voiceId`/`voiceSending`/`voiceFailed`/`onVoiceRetry` params;
  `ChatImageBubble` fullscreen viewer gained a Download action
  (`_download`/`_fetchBytes`, `Gal.putImageBytes`).
- `lib/services/chat_service.dart` — `ChatMessage.audioBase64`/
  `durationMs`/`isVoice`; `ChatConversation.lastMessageIsVoice`;
  `sendVoiceMessage()`; `blockedEitherWayStream` listeners now tolerate
  PERMISSION_DENIED on non-existent block docs.
- `lib/screens/chat_screen.dart` — mic button in `_ComposerBar`,
  `_RecordingBar` (live timer/cancel/send), `_PendingVoice` optimistic
  bubbles, `_startRecording`/`_stopRecording`/`_sendPendingVoice`,
  merged message+pending ordering by send time; playback stops on
  dispose.
- `lib/screens/inbox_screen.dart` — `lastMessageIsVoice` → localized
  "Voice message" preview.
- Plugins: `record` 7.2.0 (AAC/m4a recording), `audioplayers` 6.8.1
  (playback), `gal` 3.0.1 (gallery save), `permission_handler` 13.0.2
  (mic permission). Permissions: RECORD_AUDIO + WRITE_EXTERNAL_STORAGE
  (maxSdk 29) in AndroidManifest; NSMicrophoneUsageDescription +
  NSPhotoLibraryAddUsageDescription in Info.plist; compileSdk 37.
- `test/chat_media_widgets_test.dart` — widget smoke tests for
  ChatVoiceBubble and the viewer download button.

## Bug-fix round (12 device bugs, voice branch)

- `lib/services/chat_service.dart` — added
  `unreadConversationsStream()` (count of conversations with unread
  incoming messages; same unread math as `conversationsStream`, skips
  the per-snapshot user-existence checks).
- `lib/screens/home/widgets/home_header.dart` — `HomeHeader` gained
  `messageBadgeCount` (mail icon badge); `onSearchChanged` removed
  (submit-only search).
- `lib/services/auth_service.dart` — Google sign-in + re-auth now use
  `FirebaseAuth.signInWithProvider`/`reauthenticateWithProvider`
  (google_sign_in plugin removed from pubspec).
- `lib/services/watch_service.dart` — `myWatchesStream()` queries by
  userId only, sorts client-side (index-free).
- `lib/services/leaderboard_service.dart` — `monthlyStream()` queries
  by month only, sorts by count + caps at 100 client-side.
- `lib/screens/my_pledges_screen.dart` — `pledge_index` query dropped
  orderBy (client-side sort); StatefulWidget retry via StreamBuilder
  key bump. Same retry pattern in `watchlist_screen.dart` and
  `leaderboard_screen.dart`.
- `lib/screens/profile_details.dart` — `_otherUid` getter normalizes
  unlinked donors (null/empty ownerId): Chat Now disabled, favourite
  star hidden, badges/requests scoped to the real uid only.
- `lib/screens/campaigns_screen.dart` — `CampaignDetailScreen` shows
  pledger rows only to the owner; others get a pledger count.
- `lib/services/blood_data_provider.dart` — `markRequestFulfilled`
  auto-posts a default thank-you per pledger via
  `ThankYouService.postThanks` (existence check first, best-effort).
- `lib/screens/search_screen.dart` — `_TagRow` now lists ALL tags
  (`allTags`) horizontally with counts.
- `lib/screens/search_results_screen.dart` — empty query shows a
  localized prompt state; search runs only for non-empty queries;
  dead list slot removed.
- `lib/widgets/bl/bl_field.dart` — `BlTextField` with `maxLines: null`
  now wraps the expands TextField in `Expanded` so a bounded parent
  (fixed-height SizedBox) reaches it (fixes infinite-height error box).
- `test/profile_setup_step2_test.dart` — widget regression test:
  About field renders below the donate selector, no layout exceptions.
- `firestore.indexes.json` — added composite indexes: watches
  (userId+createdAt), pledge_index (userId+createdAt), leaderboard
  (month+count). DEPLOYED to blood-link-5535e.

## Fix round — correctness/privacy/reliability (T1–T13)

- `lib/core/constants/app_version.dart` — NEW: `kAppVersion` single
  source for the version footer (MoreScreen renders
  'BLOODLINK · V$kAppVersion').
- `lib/services/user_service.dart` — `syncDonorCity` REPLACED by
  `syncDonorProfile(UserModel)` (merge-sets name/phone/bloodGroup/city
  on every donors doc owned by the user, per-doc diff skip); triggered
  from updateField/updateFields/persistAll when any of the 4 fields
  change. `userExists` now caches results in a session-scoped
  `_existsCache` map (kills the inbox N+1 gets).
- `lib/services/auth_service.dart` — `_deleteOwnedContent` extended:
  deletes pledge_index/watches/bookings/health_logs/notifications by
  userId, blocks by blockerId, all pledges via
  collectionGroup('pledges').where('uid'), then anonymizes
  ratings/thank_yous/leaderboard name fields to 'Deleted user'.
  Helpers `_deleteDocs` (400-per-batch) and `_anonymizeName`.
- `firestore.rules` — narrow update paths added: ratings + thank_yous
  allow the donorUid owner to change ONLY donorName; leaderboard update
  split into create vs update with an added uid-owner name-only diff
  branch. All other update/delete stays false.
- `lib/services/pledge_service.dart` — pledge docs no longer store the
  raw `quiz` answers map (only quizPassed + quizAt); new
  `myPledgesIndexStream({int limit = 100})` (index-free, client sort).
- `lib/services/blood_data_provider.dart` — users collection stream
  REMOVED; `usersCount` now comes from a one-shot `count()` aggregate
  (`_refreshUsersCount`, re-run per subscribe/retry); `_userFromDoc`,
  `users`, `usersLoaded` removed; `statsReady` waits on
  `_usersCountReady`. requests stream `.limit(300)`, donors `.limit(1000)`.
- `lib/services/notification_service.dart` — notificationsStream
  `.limit(100)` (unreadCountStream inherits the cap).
- `lib/services/chat_service.dart` — messagesStream now pages the
  newest 50 (desc + reverse); new `olderMessages(convId, before)` for
  history paging; shared `_blockedByMap`/`_mapMessageDocs`/
  `_chatMessageFromDoc` helpers. sendMessage/sendImageMessage/
  sendVoiceMessage notifications now go through
  `NotificationService.notify` (respects the chat mute).
- `lib/screens/chat_screen.dart` — "Load earlier messages" BlButton at
  the top of the list pages older history via `olderMessages`, with
  `_olderMessages`/`_streamMessages`/`_hasEarlier`/`_loadingEarlier`
  state and id dedupe.
- `lib/screens/my_pledges_screen.dart` — raw pledge_index query moved
  into `PledgeService.myPledgesIndexStream`.
- `lib/screens/home/home_screen.dart` + `lib/widgets/bl/bl_banner.dart`
  — persistent email-verification banner under the header for
  unverified accounts (WidgetsBindingObserver re-check on resume);
  BlNoticeBanner gained optional `secondaryActionLabel`/
  `onSecondaryAction`.
- `lib/screens/more_screen.dart` — version footer uses kAppVersion.
- `lib/screens/create_donor_blood_screen.dart` — copy fixes
  ('Create Donor Blood', 'Are you willing to donate blood...').
- `lib/screens/create_request.dart` — busy label '...' →
  t(context, 'Saving…').
- `lib/l10n/app_strings.dart` — added 'Please verify your email to
  unlock everything', 'Check again', 'Load earlier messages'; fixed
  'Are you willing...' key; removed dead 'Create Donot Blood' key.
- `test/core_logic_test.dart` — NEW: pure-Dart tests for AppValidators,
  canDonate, normalizeArabic, searchRequestsIn, donorSubject/
  donorResultsFrom, quiz isPassed, Debouncer, isAvailableAt overnight,
  daysUntilEligible.
- NOTE: `lib/screens/forget_password.dart` already implemented the
  email + sendPasswordReset flow (audit pointer was stale) — no change.
- NOTE: PostDetailsScreen pledge count/subtitle already used
  pledges.length — no change needed for T10.

## Hardening round (T1–T14)
- `lib/services/auth_service.dart` — `_deleteOwnedContent` pledge cleanup
  is now TWO-PASS: delete all pledge docs first (committed), then
  `pledgedUnits` `FieldValue.increment(-count)` per parent request
  (rules require the pledge doc absent for a -1 write).
- `storage.rules` — `request_reports/` and `conversations/` are now
  create-only (read signedIn, create signedIn, update/delete false);
  conversations path kept for legacy data only (chat images are base64
  in Firestore). `users/{uid}` avatars unchanged.
- `lib/screens/create_request.dart` — report photo uploads use
  timestamped names `{requestId}/{ms}_{i}.jpg` (create-only rules mean
  an edit can never reuse a path).
- `firestore.rules` — messages create rule caps payloads: text ≤4000,
  imageBase64 ≤400000, audioBase64 ≤950000, durationMs int 1–60000
  (`in`-guarded so absent fields pass).
- `lib/services/chat_service.dart` — `unreadConversationsStream`
  `.limit(200)`; `uploadChatImage` + firebase_storage/dart:io imports
  REMOVED (dead code — images are base64); `reportUser` gained optional
  `requestId` written to the reports doc.
- `lib/services/voice_player.dart` — AudioContext set (Android
  gainTransient focus, iOS duckOthers); non-user-initiated
  pause/stop clears activeId+position so interruptions don't stick the
  bubble in "playing".
- `lib/screens/home/home_screen.dart` — body wrapped in RefreshIndicator
  (AlwaysScrollableScrollPhysics) → BloodDataProvider.retry() + 300ms.
- `lib/widgets/bl/bl_banner.dart` — (prev round) BlNoticeBanner optional
  secondary action.
- `lib/widgets/user_report_dialog.dart` — optional `requestId`; title
  becomes 'Report this request' and the reports doc carries requestId.
- `lib/screens/profile_details.dart` — BlTopBar more_vert menu on other
  linked users' profiles (Report user / Block user via
  UserReportDialog + showBlConfirmDialog + ChatService.blockUser);
  invite-code row gained a share IconButton (SharePlus).
- `lib/screens/post_details_screen.dart` — 'Report' TextButton under
  Share (non-owner, linked ownerId) and 'Notify me about {group}
  requests' secondary BlButton height 40 (non-owner + open) →
  WatchService.addWatch; rating stars wrapped in Semantics.
- `lib/screens/certificate_screen.dart` — StatelessWidget →
  StatefulWidget; card wrapped in RepaintBoundary+GlobalKey; new
  secondary 'Share as image' BlButton (pixelRatio 3 PNG, _sharing guard).
- `lib/screens/chat_screen.dart` — attach/mic/cancel-recording hit
  areas raised to 48px (padding 8→13, 10→14).
- `lib/screens/home/widgets/home_header.dart` — filter IconButton
  constraints 32→48.
- `lib/screens/search_screen.dart` — chip clear IconButton 32→48.
- `lib/screens/search_results_screen.dart` — clear IconButton gained
  'Clear' tooltip.
- `lib/widgets/chat_message_bubble.dart` — fullscreen viewer close
  IconButton gained 'Close' tooltip.
- `lib/widgets/inbox_widgets.dart` — delete IconButton visualDensity
  compact removed (back to 48px target).
- `lib/screens/settings_screen.dart` — rating stars wrapped in
  Semantics('Rate i').
- `lib/l10n/app_strings.dart` — added 'Report this request', 'Report',
  'Notify me about', 'requests', 'Watch added', 'Share as image',
  'Join me on Blood Link', 'My invite code', 'Share invite code',
  'More options' (EN+AR).
- `test/core_logic_test.dart` — AudioPipeline group: formatDuration
  boundaries, toBase64/decodeBytes roundtrip, oversized/malformed/null
  rejection.

## Performance round (chat flicker + app-wide sweep)

- `lib/services/chat_service.dart` — `messagesStream` is now a PURE
  snapshots->map stream (decode + reverse only); the per-snapshot
  parent-doc `asyncMap`/`_blockedByMap` round-trip was REMOVED.
  `readMarkersStream` now returns `ConversationMarkers`
  (`{lastReadBy, blockedBy}`) so consumers get both maps from the ONE
  parent-doc listener; delete-for-me + incoming-block filtering moved
  client-side into the screen merge (same semantics).
- `lib/services/user_service.dart` — session-scoped `getUser` cache:
  static `_userDocs` map (cap 100) + in-flight `_userDocInflight`
  dedupe; `_forgetUserDoc(id)` invalidates after every user-doc write
  (createUserDoc, applyReferral, updateField(s), updateRaw, persistAll,
  toggleFavourite, deleteUserDoc). `userExists` unchanged.
- `lib/widgets/user_avatar.dart` — `RemoteUserAvatar` is now a
  StatefulWidget; the `UserService.getUser` future is created once per
  instance instead of per build.
- `lib/widgets/chat_message_bubble.dart` — `gaplessPlayback: true` on
  every Image.memory/Image.file/Image.network (bubble + fullscreen
  viewer) so rebuilds never flash blank. `ChatVoiceBubble` rebuilds are
  scoped: only the ACTIVE bubble (player.activeId match) subscribes to
  position ticks; non-active bubbles render statically. `ChatMessageRow.
  voiceId` is now REQUIRED (length-based fallback removed — unique per
  message).
- `lib/screens/chat_screen.dart` — stable stream fields
  `_markersStream`/`_messagesStream` created once per conversation in
  `_openStreams()` (initState + didUpdateWidget); messages stream is
  `.asBroadcastStream()` shared by a bookkeeping `_messagesSub`
  listener (runs before the StreamBuilder subscription) and the
  StreamBuilder — build() stays side-effect free (T10). Media decode
  cache `_decodedMedia` (cap 40, LRU) keyed `img_<id>`/`voice_<id>`
  feeds BOTH image rows and voice bubbles via `_voiceBytes` (T13) so
  scrolled-back rows never re-decode ~300 KB base64. Auto-scroll gated
  on `_lastNewestId` + near-bottom check (~250 px); own sends still
  scroll explicitly. `_loadEarlierMessages` preserves viewport by
  scroll-delta compensation. Recording timer moved to
  `ValueNotifier<Duration>` consumed by `_RecordingBar` only (no more
  200 ms full-screen setState). Window-slide fix: ids that fall out of
  the newest-50 stream window are pushed into `_olderMessages` so seen
  messages never vanish. `addAutomaticKeepAlives: false` on the list.
  `_PendingImage` gained `id = 'pi_...'` passed as voiceId. Composer
  block banner stream cached per other-user id (`_blockedStreams`).
- `lib/screens/home/home_screen.dart` — four Firestore streams hoisted
  to State fields (`_unreadNotificationsStream`, `_unreadChatsStream`,
  `_donationsStream`, `_donationCountStream`). The provider-watching
  sections were extracted into private consumer widgets that each
  `context.watch<BloodDataProvider>()` locally: `_StatsRowSection`,
  `_BloodSupplySection`, `_RecentlyViewedSection`,
  `_ContributionSection`, `_RecentPostsSection`, `_AllCaughtUpNote`.
  Home's build() no longer watches BloodDataProvider — static sections
  (promo/SOS/saved-searches/guide) rebuild only on their own deps.
- `lib/screens/post_details_screen.dart` — `_pledgesStreamFor(id)`
  per-request-id stream cache; `_DonatePledgeButton` converted to
  StatefulWidget with a stable `myPledgeStream`; the pledges dialog
  hoists `ThankYouService.forRequestStream` +
  `RatingService.myRatingsStream` OUT of the nested StreamBuilders
  (inner stream used to be recreated on every outer emission).
- Stream-hoist sweep (T14): `late final` stream fields added in
  search_screen, search_results_screen, blood_donor,
  blood_request_screen, donor_search_results_screen, recent_posts_screen,
  tag_detail_screen (all `unreadCountStream`), leaderboard_screen
  (`monthlyStream`), watchlist_screen (`myWatchesStream`),
  inbox_screen (`conversationsStream`), notification_screen
  (`notificationsStream`), announcements_screen (`AnnouncementService.
  stream()`), campaigns_screen `_CampaignDetailScreenState`
  (`myPledgeStream`/`pledgesStream` keyed by request id),
  blood_banks_screen `_BankCard` (StatelessWidget->StatefulWidget,
  `myBookingStream`), bank_booking_sheet (`dayCountStream` cached per
  picked day), badge_chip `DonorBadgesRow` (StatelessWidget->
  StatefulWidget, lazy `donationsStream` only when isSelf).
  StatelessWidget screens converted to StatefulWidget for stable
  streams: my_donations_screen (+ `_DonationCard` for its
  `HealthLogService.forDonationStream`), blocked_users_screen,
  thankyou_wall_screen, work_as_volunteer_screen.

## Assistant round (branch `assistant`)

- `server/` — standalone Node.js proxy (express only, no DB) bridging the
  app to the Gemini `generateContent` REST API; system prompt, rate limit,
  error mapping, `/health`. See `server/README-server.md`.
- `lib/core/constants/assistant_config.dart` — `assistantBaseUrl`
  (`http://10.0.2.2:3000` emulator default; LAN IP / https for device+deploy).
- `lib/services/assistant_service.dart` — `chat(message, {history})`,
  typed errors (notConfigured/quota/rateLimited/offline/upstream),
  12-turn in-memory history.
- `lib/services/assistant_nav_tracker.dart` — `currentScreenType`
  ValueNotifier fed by `AppNavigator` push/replace/reset +
  `AssistantRouteObserver` pops.
- `lib/services/screen_reader_registry.dart` — screen runtimeType →
  localized-summary key for TTS screen reading (10 screens + generic).
- `lib/screens/assistant/ai_chat_screen.dart` — full chat UI: bubbles,
  typing dots, error+retry card, STT mic, per-bubble TTS, auto-read
  toggle, 5 s send cooldown.
- `lib/widgets/assistant_floating_button.dart` — draggable 44 px button
  (main.dart builder Stack only), bottom sheet with Ask / Read screen /
  Voice command actions; `AssistantRouteObserver` + global
  `assistantRouteObserver`.
- `lib/services/app_prefs.dart` — new keys: `assistant_enabled` (true),
  `assistant_auto_read` (false), `settings_vibrate` (true) +
  ValueListenable mirrors for the first two.
- `lib/services/in_app_banner.dart` — `HapticFeedback.mediumImpact()`
  when `AppPrefs.vibrateOnNotifications`.
- `lib/screens/settings_screen.dart` — Accessibility section (3 switches).
- `android/app/src/main/AndroidManifest.xml` — `<queries>` block for
  tel/sms/mailto/geo/https (Android 11+ package visibility); cleartext
  moved to the DEBUG manifest only.
- Plugins added: `speech_to_text`, `flutter_tts`, `permission_handler`.

## Full-project fix round (branch `assistant`)

- `server/knowledge.js` — bilingual app-knowledge base (16 topics:
  keywords/answers/steps ar+en), Arabic normalizer, `matchTopic`
  scorer, `replyFor`, `KB_PROMPT_TEXT`, `TOPIC_LIST`.
- `server/index.js` — `GET /assistant/topics`; KB-first routing in
  `POST /assistant/chat` (`source:'kb'` vs `'ai'`); full KB appended to
  the Gemini system prompt; `personal` allow-list sanitizer
  (`bloodGroup`/`lastDonation`/`openPledges`/`language`, never logged);
  trust proxy only in production/TRUST_PROXY; model fallback only on
  404+not-found.
- `lib/services/assistant_service.dart` — `AssistantReply` (text,
  source, topic), `AssistantTimeoutException` (504),
  `AssistantPersonalContext` (own-data wire block + `fromUser`),
  `reset()` on sign-out, 45 s client timeout, real locale + personal
  payload on `chat()`.
- `lib/services/blood_data_service.dart` — `isDonorEntry` on
  `BloodRequestModel` set ONLY by `_donorToResult`/`donorSubject`;
  search dispatch no longer uses `phone != null`.
- `lib/services/user_service.dart` — `updateField`/`updateRaw` return
  bool; `ensureProfileForSocialSignIn` distinguishes missing doc from
  read error; `listPledges(strict:)`.
- `lib/services/chat_service.dart` — WriteBatch message+conversation
  writes, block checks before send, `ConversationMarkers.exists`,
  `olderMessages` raw count, `unreadConversationsStream` orderBy.
- `lib/services/pledge_service.dart` / `thankyou_service.dart` /
  `donation_service.dart` / `leaderboard_service.dart` — open-only
  pledges, owner-never-pledges, create-only thanks, idempotent
  donation stamps.
- `lib/core/utils/audio_pipeline.dart` — base64 ceiling aligned with
  the 1,000,000-char messages rule; `ImagePipeline.compress` via
  `compute`; voice decode off-isolate + LRU in chat_screen.
- `test/assistant_service_test.dart` — HttpServer fake: status→exception
  mapping, cooldown, history, personal block, isDonorEntry dispatch.
- `lib/widgets/voice_player.dart` — toggle/play failure recovery.
- `lib/widgets/in_app_banner.dart` — `onDismissed` fires from dispose.
- `firestore.indexes.json` — bookings (bankId+date,
  bankId+userId+date), ratings (requestId+requestOwnerId),
  notifications (userId+read).
- `firestore.rules` — message-create block checks, tighter request/
  donor/notification field caps, conversation update field list,
  blocks read for missing docs, pledge create/arrival guards,
  volunteers mobile moved to owner-only subcollection.
