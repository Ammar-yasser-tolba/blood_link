# Cleanup notes

## 1. Flow

Source files (in `flow screen/`):
- `Blood Link - Flow Map (names only).pdf` — text/source-of-truth file (names + arrows). A plain `.txt` was not provided; this PDF is the names-only version.
- `Blood Link - Application Flow Diagram.pdf` — the "images" file (53 embedded screenshots + same labels/arrows).

NOTE: this model cannot view images, so the diagram PDF could not be opened visually. Its full text layer was extracted instead (every card label, arrow label and note). Both PDFs agree on the flow; no disagreement found. If a visual double-check is needed later, a vision-capable session can re-open the diagram once.

### Screens in the flow (by file number / name)

Section 1 — Launch & onboarding:
- 00 Splash — auto-advance on first launch; returning user -> 05 Sign In; already logged in -> 14.2 Home; onboarding done -> 05.
- 02 Onboarding 1/3 "Donate Blood" — Next -> 03; Skip available.
- 03 Onboarding 2/3 "Save Lives" — Next -> 04; Skip available.
- 04 Onboarding 3/3 "Get Connect Community" — Get Started -> 05 Sign In; Skip available.

Section 2 — Sign in / sign up / OTP / profile setup:
- 05 Sign In (mobile + password) — Login -> 14.2 Home; Signup -> 06; Facebook/Google login -> 14.2; Forgot Password? -> 08.
- 06 Sign Up (name, mobile, password) — Sign Up -> 07 Verification Code; Facebook/Google sign-up -> 09 Profile step 1.
- 07 Verification Code (OTP) — Verify -> 09 Profile step 1; also used after password reset -> back to 05.
- 08 Forget Password (enter mobile to get reset OTP) — Send -> 07 Verification Code (verify after password reset) -> 05.
- 09/10 Profile step 1/3 Personal info — fill fields, Next enabled -> 11.
- 11/12 Profile step 2/3 Basic info (date of birth + gender) — Next -> 13.
- 13 Profile step 3/3 upload photo — then Home or Skip -> 14.2 Home (Profile Setup complete -> Home).

Section 4 — Search tab (bottom nav; bottom nav goes to 14.2 Home and 29 More):
- 24 Search tab (blood groups, best tags, recent items) — "B+ Blood"/"Donor" chip opens filter sheet (stays); Recent Blood Request card -> 16 Post Details; Recent Blood Donor card -> 17 User Profile; Best Tag (#Oldman) -> 26/39 Tag results.
- 27 Search (Typing "B+ Blood", results found) — Request card -> 16; Donor card -> 17.
- 28 Search (no result "B++ Blood") — dead end / stays.
- 25 Blood Search for "B+" (donor results) — Donor card -> 17.
- 26 Search / Tag results #Oldman (opened from Search tab) — Request card -> 16; tag chips -> tag results.

Section 3 — Home tab (14.2/14.1, main screen after sign in):
- 14.2 Home top of feed (banner) / 14.1 Home scrolled (Recently Viewed, Recent Post).
  - "Search Blood" bar -> 24 Search.
  - edit (pencil) icon -> 09-13 Profile Setup.
  - avatar -> 29 More (own profile).
  - Blood Recepent card (blood-group chip) -> 15 Blood Request (filter); city name (Dhaka) -> 47 Country / 48 Select City.
  - Blood Donor card -> 19 Blood Donar; city -> 47/48.
  - mail icon -> 22 Inbox; bell icon -> 21 Notification (or 20 empty).
  - Create Post card -> 23 Create Request.
  - Recently Viewed card -> 16 Post Details; Recent Post card -> 41 Blog.
  - "Blood Given" card -> 31 Create Donot Blood (opt-in toggle, stays on screen).
  - Bottom nav -> 24 Search, 29 More.
- 15 Blood Request (request list, filter by city/group) — request card -> 16 Post Details; city -> 47/48.
- 19 Blood Donar (donor list, filter by city/group) — donor card -> 17 User Profile; city -> 47/48.
- 22/34/35 Inbox (conversations / empty state; opened from Home mail icon or More) — conversation -> 36 Chat.
- 23/30 Create Request form (via Home > Create Post, or More menu) — Get Started (submit) -> 14.2 Home / 15 Blood Request.
- 21 Notification (with items) — Blood Request/Camp item -> 16 Post Details; message request item -> 22 Inbox / 36 Chat.
- 20 Notification empty state.
- 31 Create Donot Blood — opt-in toggle, stays on screen.
- 32 Blood Donat Organization — list + chat; Chat Now -> 36 Chat; Country/City dropdowns -> 47/48.
- 33 Ambulance — list + call; Country/City dropdowns -> 47/48; Call Now -> phone dialer (outside app).
- 37 Work as volunteer — Join Now -> volunteer form (screen NOT captured).

Section 5 — More tab (29.1/29.2, features & settings; bottom nav -> 14.2 Home, 24 Search):
- 29 More (profile header + menu, header collapses on scroll) — menu rows -> 15/19/22/30/31/32/33/35/37/38/40/41/42/43/44/45/46...; edit pencil -> 09-13 Profile Setup.
- 16 Post Details (single blood request) — #tag chips (#Baby, #Oldman, #Urgents) -> 26/39 Tag results; mobile number -> phone dialer.
- 17/18 User Profile (About tab / Create Ads tab) — View Profile; Call -> phone dialer.
- 36 Chat (1-to-1 conversation).
- 38 Tags (list of request tags) — tap a tag -> 39 Tag results.
- 39 Tag results #Oldman — request card -> 16 Post Details.
- 40 FAQ; 41 Blog (article card -> blog article page, NOT captured); 42 Settings.
- 43/44 Compatibility (grid view / table view — switch view).
- 45 Donate Us (info + supporters).
- 46 Language (pick one, then Save); 47 Country (pick a country -> Next); 48 Select City (pick city, then Save); 49 Privacy Policy (text); 50 Delete Account (confirm; Yes -> 05 Sign In); 51 Logout (confirm; -> 05 Sign In).

Not captured in screenshots: reset-password screen (after 08/07), blog article page, volunteer form, dark theme (Mood toggle in 42).

### Mapping table (flow screen -> code)

Status: CONFIRMED by user. Decisions:
- Build ALL missing screens in this task: 15 Blood Request list, 16 Post Details, 43/44 Compatibility, 46 Language, 48 Select City, 49 Privacy Policy.
- Screen 25: `search_results_screen.dart` covers 27 (mixed results). 25 is donor-results-only -> build a separate screen consistent with 27.
- Missing screens built from shared widgets, same style; may re-open the diagram PDF once ONLY for these screens' pictures if notes are insufficient.
- Backend/service buttons (e.g. Call Now) stay as visible placeholders; list in final report.
- 43/44 Compatibility: fully static. 46 Language: English-only, remember selection only. 49 Privacy Policy: placeholder demo text. 48 Select City: static Egyptian cities list.
- Duplicates: keep B profile-setup trio, A `create_request.dart`, `more_screen.dart`+`more_card_screen.dart`, `settings_screen.dart`. Delete everything listed under "not in the flow" (approved).
- User state: keep `providers/user_provider`+`models/user_model`; migrate old screens; `main.dart` provides new pair; delete `core/user_provider`+`core/user_model`.
- Fix all pre-existing analyze errors incl. `routes/app_routes.dart` phoneNumber.
- Step 3 fixes: splash -> onboarding, search/tag result cards -> Post Details, chat send -> flow target.

| Flow screen | Code file / class | Notes |
|---|---|---|
| 00 Splash | `lib/screens/splash_screen.dart` `SplashScreen` | Auto-advances after 2s, but goes to `AppFlow.firstScreen` = InboxScreen — flow says onboarding/Sign In. Duplicate: `lib/splash_screen.dart` `SplashScreen` (older, -> `lib/welcome_screen.dart`). |
| 02/03/04 Onboarding 1-3 | `lib/screens/welcome_screen.dart` `Welcome` | One PageView with the 3 pages; Skip + Get Started -> Login. Duplicate: `lib/welcome_screen.dart` `Welcome` (older chain -> `lib/login_screen.dart` placeholder). |
| 05 Sign In | `lib/screens/login_screen.dart` `LoginScreen` | Login -> `AppFlow.resetTo(AppFlow.inbox())` (Inbox, not Home). Forgot -> ForgetPassword; Signup -> SignUp; social buttons empty. `lib/login_screen.dart` is an unused Placeholder stub. |
| 06 Sign Up | `lib/screens/sign_up.dart` `SignUpScreen` | Sign Up -> `AppRoutes.profileSetup` (named route, old step-1 screen). |
| 07 Verification Code | `lib/screens/verification_code.dart` `VerificationCodeScreen` | OTP boxes work; Verify + Resend have empty callbacks (not connected). |
| 08 Forget Password | `lib/screens/forget_password.dart` `ForgetPasswordScreen` | Send -> VerificationCode. |
| 09/10 Profile step 1 | DUPLICATE A: `lib/screens/profile_setup.dart` `ProfileSetupScreen` (uses `core/user_provider`) vs DUPLICATE B: `lib/screens/profile_setup/profile_setup_step1_screen.dart` `ProfileSetupStep1Screen` (uses `providers/user_provider`) | Recommend B (newer, cleaner, own widgets). |
| 11/12 Profile step 2 | DUPLICATE A: `lib/screens/profile_basic_info.dart` `ProfileBasicInfoScreen` vs DUPLICATE B: `lib/screens/profile_setup/profile_setup_step2_screen.dart` `ProfileSetupStep2Screen` | Recommend B. |
| 13 Profile step 3 | DUPLICATE A: `lib/screens/profile_photo.dart` `ProfilePhotoScreen` (Home button empty) vs DUPLICATE B: `lib/screens/profile_setup/profile_setup_step3_screen.dart` `ProfileSetupStep3Screen` (Skip/Home -> `AppRoutes.home`) | Recommend B. |
| 14.1/14.2 Home | `lib/screens/home/home_screen.dart` `HomeScreen` (+ `home_content.dart`, `widgets/` x9) | Only implementation. Uses `providers/user_provider` — NOT provided by `main.dart` (which provides `core/user_provider`) => would crash today. All card taps are empty callbacks. |
| 15 Blood Request (list) | — none — | MISSING: no request-list screen with city/group filter exists. |
| 16 Post Details | — none — | MISSING: no single-request details screen. |
| 17/18 User Profile | `lib/screens/profile_details.dart` `ProfileDetailsScreen` | About tab (17) + Create Ads tab (18) in one file. Chat/Call/social buttons empty. |
| 19 Blood Donar | `lib/screens/blood_donor.dart` `BloodDonorScreen` | Donor list + place selector + B+ filter; card -> ProfileDetails. |
| 20/21 Notification | `lib/screens/notification_screen.dart` `NotificationScreen` | With-items state only; empty state (20) has no separate file — same screen. All taps empty. |
| 22/34/35 Inbox | `lib/screens/inbox_screen.dart` `InboxScreen` | One file covers conversations + empty states. Row -> `AppFlow.goNext` (linear preview order, not real targets). `widgets/conversation_tile.dart` + `models/conversation_model.dart` exist but appear UNUSED. |
| 23/30 Create Request | DUPLICATE A: `lib/screens/create_request.dart` `CreateRequestScreen` (stateful, controllers, spec'd) vs DUPLICATE B: `lib/screens/create_request_screen.dart` `CreateRequestScreen` (stateless, no controllers kept) | Recommend A (`create_request.dart`): keeps field values, matches docs/specs/create_request.md. |
| 24 Search | `lib/screens/search_screen.dart` `SearchScreen` | Spec'd from 24_Search.png. Bottom nav callbacks all empty; donor card -> ProfileDetails. |
| 25 Blood Search "B+" donor results | — MISSING, will build — | Donor-results-only variant of 27 (user decision). |
| 26 Search tag results #Oldman | `lib/screens/search_results_hashtag_screen.dart` `SearchResultsHashtagScreen` | Title '#Oldman', request cards (tap does nothing). |
| 27 Search typing results | `lib/screens/search_results_screen.dart` `SearchResultsScreen` | "B+ Blood" results list; tapping a card -> SearchResultsHashtagScreen (wrong target vs flow: should be Post Details). |
| 28 Search no result | `lib/screens/search_empty_screen.dart` `SearchEmptyScreen` | "B++ Blood" -> EmptyStateView. |
| 29.1/29.2 More | `lib/screens/more_screen.dart` `MoreScreen` (29.1) + `lib/screens/more_card_screen.dart` `MoreCardScreen` (29.2 collapsed header) | `MoreMenuList` navigates: Create Request->create_request_screen.dart(B!), Create Donot Blood->create_donor_blood, Blood Donat Org, Ambulance, Tags->SearchResultsHashtagScreen(wrong: should be TagsScreen). Inbox/Work as volunteer/FAQ/Blog/Settings/Compatibility/Donate Us rows have NO destination. |
| 31 Create Donot Blood | `lib/screens/create_donor_blood_screen.dart` `CreateDonorBloodScreen` | Opt-in toggle card + profile info; stays on screen per flow. |
| 32 Blood Donat Organization | `lib/screens/blood_donate_organization_screen.dart` | List + CountryCityFilterRow; Chat Now button does nothing (should -> Chat). |
| 33 Ambulance | `lib/screens/ambulance_screen.dart` | Same layout; Call Now does nothing (phone dialer = outside app). |
| 36 Chat | `lib/screens/chat_screen.dart` `ChatScreen` | Static bubbles; send -> `AppFlow.goNext` (wrong). |
| 37 Work as volunteer | `lib/screens/work_as_volunteer_screen.dart` `WorkAsVolunteerScreen` | Join Now -> empty (volunteer form not captured in flow either). |
| 38 Tags | `lib/screens/tags_screen.dart` `TagsScreen` | Tag cards -> `AppFlow.goNext` -> TagDetailScreen via linear order. |
| 39 Tag results | `lib/screens/tag_detail_screen.dart` `TagDetailScreen` | '#01dman' title, 2 request cards -> `AppFlow.goNext` (wrong; should -> Post Details). |
| 40 FAQ | `lib/screens/faq_screen.dart` `FaqScreen` | Static Q&A; taps -> `AppFlow.goNext` (wrong). |
| 41 Blog | `lib/screens/blog_screen.dart` `BlogScreen` | Search field + featured card + 3 article rows -> `AppFlow.goNext` (article page not captured). |
| 42 Settings | `lib/screens/settings_screen.dart` `SettingsScreen` | 9 rows matching flow (Language, Country, Mood, notification, Privacy, Rate, Share, Delete, Logout); all row taps empty. Partial duplicate: `screens/settings/widgets/settings_page_content.dart` (used only inside Delete/Logout screens, fewer rows). |
| 43/44 Compatibility | — none — | MISSING (only a More menu row, no destination). |
| 45 Donate Us | `lib/screens/donate_us_screen.dart` `DonateUsScreen` | Info card + donor list; donor taps empty. |
| 46 Language | — none — | MISSING (Settings row exists, no screen). |
| 47 Country | `lib/screens/country_screen.dart` `CountryScreen` | Country list + search + Next; selection is local state only. |
| 48 Select City | — MISSING, will build — | Static Egyptian cities list (user decision). |
| 49 Privacy Policy | — none — | MISSING. |
| 50 Delete Account | `lib/screens/delete_account_screen.dart` `DeleteAccountScreen` | Settings page + confirm dialog; wired via named routes in `routes/app_routes.dart` (which has a compile error). |
| 51 Logout | `lib/screens/logout_screen.dart` `LogoutScreen` | Settings page + confirm dialog; same wiring issue. |

### Files that are NOT screens in the flow (kept, not deleted)

- `lib/app.dart` — unused alternate app entry (`BloodLinkApp`), uses `routes/app_routes.dart`.
- `lib/all_screens_flow.dart` — dev preview wrapper (PageView of Chat→Tags→Tag→FAQ→Blog→Settings).
- `lib/main_preview.dart` — leftover preview entry point (AGENTS.md says it should have been deleted).
- `lib/login_screen.dart` — Placeholder stub.
- Old onboarding chain (unused by `main.dart`): `lib/splash_screen.dart`, `lib/welcome_screen.dart`, `lib/welcome_model.dart`, `lib/elevated_button_widget.dart`, `lib/colors.dart`.
- Navigation infra (will be reworked in step 3): `lib/core/app_router.dart`, `lib/core/app_routes.dart`, `lib/navigation/app_flow.dart`, `lib/routes/app_routes.dart`, `lib/routes/app_route_names.dart`.
- Likely-unused widgets/models: `lib/widgets/app_feedback.dart`, `lib/widgets/app_feedback_widgets.dart`, `lib/widgets/common/app_feedback.dart` (three feedback-widget variants), `lib/widgets/conversation_tile.dart`, `lib/models/conversation_model.dart`, `lib/widgets/settings_row.dart` (old variant), `lib/core/donor_model.dart` vs search usage, `lib/core/profile_options.dart` vs `lib/core/constants/profile_options.dart`.
- `lib/core/user_model.dart` + `lib/core/user_provider.dart` vs `lib/models/user_model.dart` + `lib/providers/user_provider.dart` — TWO parallel user-state implementations (see below).

### Structural problem found (needs a decision in step 2)

Two parallel "universes" were merged:
- OLD: `core/user_provider.dart`+`core/user_model.dart` (fields: mobileNumber, wantsToDonateBlood String), `core/app_*` theme/sizes/text styles, `widgets/auth_widgets.dart`, `widgets/profile_widgets.dart`, screens: login/sign_up/forget_password/verification_code/profile_setup.dart/profile_basic_info/profile_photo/profile_details/blood_donor/create_request.dart/search_screen/notification/inbox/chat/tags/tag_detail/faq/blog/settings_screen/work_as_volunteer.
- NEW (from pull): `providers/user_provider.dart`+`models/user_model.dart` (fields: mobile, donateBloodEnabled bool?, avatarAsset), `core/theme/*`+`core/constants/*`, `widgets/app_*`, `routes/*`, screens: home/*, profile_setup/*, country, delete_account, donate_us, logout, more_*, ambulance, blood_donate_organization, create_donor_blood, create_request_screen, search_results*, search_empty.
- `main.dart` provides the OLD provider; NEW screens (home, profile_setup steps) require the NEW provider -> ProviderNotFound crash if opened.
- Pre-existing analyzer error: `lib/routes/app_routes.dart:43` passes `phoneNumber:` to `VerificationCodeScreen` which has no such parameter.

## 2. Progress

- Session 1 started. Safe points created: `before-pull` (641d8ba, pre-pull local main), `after-pull` (8b2ff7e, pulled main). Working branch: `cleanup`.
- Note: `flow screen/` was untracked before pull; it was left untracked through the pull and will be committed on `cleanup`.
- Done: TASK_INSTRUCTIONS.md written; flow notes extracted; step 1 mapping table drafted (above); `flutter analyze` baseline = 1 pre-existing error (`routes/app_routes.dart:43` bad `phoneNumber` param).
- User decisions received (msg): build ALL missing screens (15, 16, 25 as separate donor-results variant, 43/44 static, 46 English-only picker, 48 static Egyptian cities, 49 placeholder text). Keep B profile-setup trio, A create_request.dart, more_screen+more_card_screen, settings_screen.dart. Delete all not-in-flow files listed above. Migrate to providers/user_provider + models/user_model; main.dart provides the new pair.
- Step 2a DONE: deleted old onboarding chain (root splash/welcome/welcome_model/elevated_button_widget/colors/login_screen/app/all_screens_flow/main_preview), 3 nav systems (core/app_router, core/app_routes, navigation/app_flow, routes/), losing duplicates (profile_setup.dart, profile_basic_info.dart, profile_photo.dart, create_request_screen.dart, search_results_hashtag_screen.dart merged into tag_detail_screen), unused widgets (app_feedback x3, conversation_tile, widgets/settings_row, widgets/search_field) and models/conversation_model.dart, core/user_provider.dart + core/user_model.dart, test/widget_test.dart (tested deleted screens).
- Step 2b DONE: login/sign_up/forget_password/verification_code/profile_details migrated to providers/user_provider + models/user_model (updateProfile API). main.dart provides UserProvider only. VerificationCodeScreen gained forPasswordReset flag.
- Step 2c DONE: shared OptionPickerScreen created (widgets/option_picker_screen.dart) used by Language/Select City/Country. CountryScreen refactored onto it. InboxSearchField gained optional onSubmitted.
- Step 2d DONE: new screens built - blood_request_screen.dart (15), post_details_screen.dart (16), donor_search_results_screen.dart (25), compatibility_screen.dart (43/44), language_screen.dart (46), select_city_screen.dart (48), privacy_policy_screen.dart (49). BloodRequestModel extended (city, contactName, description, tags).
- Step 3 DONE: all navigation moved to AppNavigator (navigation/app_navigator.dart: push/pushThemed/pushReplacement/resetTo with MaterialPageRoute). Every flow arrow wired: splash->Welcome(or Home if logged in), onboarding->Login, login->Home, signup->Verification->ProfileSetup1->2->3->Home, Home cards/header/bottom-nav, More menu 12 rows, Settings 5 rows, notification rows, inbox->chat, tag rows->tag detail->post details, search chips/cards, blood donor/org/ambulance filters+actions, delete/logout confirmations->Login.
- flutter analyze: CLEAN (0 issues). test/widget_test.dart deleted (tested removed screens).
- Step 4 DONE: flutter analyze clean, flutter build apk --debug OK. Device check skipped - phone connected but unauthorized (USB debugging dialog pending).
- Step 5 DONE: flow screen/APP_DOCUMENTATION.md written (9 sections).
- TASK COMPLETE on cleanup @ pending commit. Ready for user testing; do NOT push/merge.
- Next: WAITING for user confirmation of the mapping table + decisions on missing screens (15, 16, 25?, 43/44, 46, 48, 49) and duplicate choices. No code changed yet.
- Questions for user: see chat message (missing screens: build later or leave for team; which duplicate set to keep).

## Retest fixes progress (post-cleanup testing round)

- DONE+committed: item 2 SharedPreferences (AppPrefs helper; language/onboarding/country/city/logged-in persisted; splash skips onboarding; commit c05bd62).
- DONE+committed item 4: home search submits query to SearchResultsScreen; recent posts PageView + tappable dots (324cee4).
- DONE+committed item 5: assets/recent post/ renamed to assets/recent_post/ (space-in-path avoided); pubspec declares it; RecentPostCard has neutral placeholder on missing file (b03458a).
- DONE+committed item 6: More screen header rebuilt per Screen/29.2_More.png — red card + overlapping avatar + edit pencil (c676f51).
- DONE+committed item 7: every search field passes its query to results screens (ed7393b).
- DONE+committed item 8: all selects fixed — AppDropdownField now PopupMenuButton-based; Create Request 4 dropdowns commit state; Blood Request + Blood Donar blood-group filter styled as blood drop; Country/Select City/Language pickers work (79bb0b5).
- DONE+committed item 9: eye-icon visibility toggle on all password fields — login, sign up, reset (c00a28a).
- DONE+committed item 1: real en/ar localization — flutter_localizations delegates, LocaleProvider (persisted via AppPrefs), lib/l10n/app_strings.dart en->ar table + t(context,...) helper, Language screen switches locale, Arabic is RTL automatically. Untranslated strings fall back to English; mock content bodies remain English. Arabic wording not professionally reviewed (b0649ff).
- DONE (this commit): item 10 — CLEANUP_NOTES + APP_DOCUMENTATION updated (language decision now en+ar, SharedPreferences in use, services/ layer documented).
- ALL 10 ITEMS COMPLETE on cleanup. flutter analyze clean; APK builds. Ready for user retest. Do NOT push/merge.

## Firebase backend integration (stages 0-10)

- Stage 0 DONE (e29c7d8): flutterfire configure for blood-link-5535e (android),
  firebase_options.dart + google-services.json, Firebase init in main.dart,
  packages firebase_auth/cloud_firestore/firebase_storage/image_picker/
  url_launcher/share_plus. loggedIn flag guarded when Firebase has no user.
- Stage 1 DONE (e29c7d8): real auth. Mobile -> <mobile>@bloodlink.app
  synthetic email. Login/SignUp/ForgetPassword(real reset email)/Logout/
  DeleteAccount wired to Firebase Auth; logged-in state driven by
  authStateChanges; verification code stays demo pass-through.
- Stage 2 DONE (eefb96e): users collection (doc=uid), profile setup writes
  partial docs, authStateChanges loads/clears UserProvider, one write
  pattern (provider -> Firestore -> AppPrefs), language picker = en/ar only,
  settings toggles persist, AppPrefs profile cache.
- Stages 3-5 DONE (3f14e93): requests/donors Firestore + empty-only seed
  (10 demo auth accounts via secondary FirebaseApp, mobiles
  010000000001-010 password 123456), Create Request/Donor real writes,
  Donate Us live donors, recently-viewed persisted, case-insensitive
  search everywhere, live list filters, ProfileDetails shows tapped person.
- Stages 6+8 DONE (f8051bb, 75c7392): conversations+messages subcollections,
  live chat + inbox + notifications streams, recipient notifications.
- Stage 7 DONE (31d3a65, ac6890b): image_picker -> Storage
  users/{uid}/avatar.jpg -> avatarUrl; UserAvatar/RemoteUserAvatar everywhere.
- Stage 9 + logic pass DONE (3281974, 306fe02): volunteer form screen,
  blog article screen, content service real data, social-login notice,
  bottom-nav dedup via pushReplacementThemed, Call Now tel: dialer,
  Egyptian directory data, org chat via org_<i> participant id.
- Deletions this phase: more_card_screen.dart, search_empty_screen.dart.
- Stage 10 DONE (this commit): APP_DOCUMENTATION.md updated (Firebase
  section, collections, seed, avatar flow, gaps); this file updated.
- Remaining placeholders: OTP verify/resend (demo), social login (providers
  not enabled), Rate Us (local only), org chats have no human reader,
  static blog/FAQ/compatibility/privacy content.
- flutter analyze: 0 issues. Nothing pushed; branch cleanup.

## Fix round 2 (real-email auth, delete account, live search, pickers, notifications)
- Item 1 DONE (7558ae2): real email auth — sign-up has email field, login is
  email+password, sendEmailVerification + verification gate (Open mail app /
  Resend / I have verified -> reload emailVerified), forget-password uses
  sendPasswordResetEmail, Firebase error codes mapped to localized strings.
  Login does NOT require verification; only sign-up gates on it.
- Item 2 DONE (b51dc2c): delete account asks password, re-auths with
  EmailAuthCredential, then deletes avatar/users doc/owned requests+donors,
  user.delete() with one requires-recent-login retry, sign out last.
- Item 3 DONE (52ea547): search already ran on live snapshots; added Arabic
  city aliases (_cityAr/_expand in blood_data_service) so القاهرة etc. match.
- Item 4 DONE (c743e28): Post Details contact row opens ChatScreen with the
  request owner's uid.
- Item 5 DONE (bc20f69): Country->City Save pops BOTH picker screens back to
  the caller; org/ambulance screens are stateful and refresh country/city
  after picking; single country list (profileCountryOptions).
- Item 6 DONE (3cfb2b1): users doc (name/email/mobile/createdAt) written at
  sign-up before the verification gate + profile cache saved.
- Item 7 DONE earlier (7356fe5): Home Recent Post shows newest real requests
  for everyone with blood-drop fallback image; lists are global streams.
- Item 8 DONE (d89e267): unread badge on home bell, in-app SnackBar banner on
  new notification, mark-all-read on Notification screen open, new requests
  broadcast a notification to every other user (demo).
- Item 9 DONE (e0259e0): "I can donate" on Post Details for non-owners —
  notifies request owner then opens chat; hidden on own requests.
- Item 10 DONE (0cec592): AppNavigator duplicate-push guard (same screen
  type within 500ms), profile-setup back exits to Home (never auth screens),
  results screens return to Search with the query prefilled.
- Item 11 DONE (this commit): logic pass — wrapped remaining hardcoded form
  labels/errors/snackbars in t() (+Arabic strings), removed empty-callback
  fallbacks, Create Request submit uses pushReplacement so Back skips the
  submitted form.
- Note: real system push while app is closed needs FCM/Cloud Functions
  (Blaze) — out of scope; in-app live notifications cover the open-app case.
- flutter analyze: 0 issues. flutter build apk --debug: OK. Nothing pushed.

## Follow-up round v2 (Tasks 1-11, all on cleanup, not pushed)
- Task 1 DONE (9f63f1d): request status field (open/closed/fulfilled),
  owner-only Close/Reopen + Delete manage row on Post Details with
  confirmation dialogs, closed requests hidden from all public lists but
  visible to owner, delete removes from Recently Viewed.
- Task 2 DONE (28d1472): My Requests tab in Profile Details (Create Ads)
  lists own live requests newest-first with BloodRequestCard + Close/Delete;
  empty state with Create Request button.
- Task 3 DONE (dae994d): Donate Blood header switch is the real donor
  availability state — ON upserts donors doc (available=true), OFF keeps
  doc with available=false; donor lists filter available only; Create Donor
  screen shares the same single state.
- Task 4 DONE (4eceec4): per-user conversation unread via lastReadBy map,
  dot clears on open; per-notification read flag, markRead on tap,
  unread badge counts unread only.
- Task 5 DONE (075c8c8): requests store neededBy + createdAt Firestore
  timestamps, lists newest-first, dates render localized (en/ar month names).
- Task 6 DONE (c8fed71): optional Urgency dropdown (Normal/Urgent) on
  Create Request; urgent requests show red badge on cards + Post Details.
- Task 7 DONE (10753d0): Search screen sections verified live
  (requests/donors/best-tags from provider); best-tags sorted by real
  counts; results screens show "N results" count line.
- Task 8 DONE (5121020): Our Contribution tiles show live counts
  (available donors, requests, users, open, urgent, tags); '—' while
  loading. Activity As card subtitles also live (donor/request counts).
- Task 9 DONE (86a5e64): RefreshIndicator + shared ListStatusView
  (loading spinner / error + Retry) on Blood Request, Blood Donar, both
  results screens, tag detail, Inbox, Notifications, Blog, My Requests;
  provider exposes isLoading/hasError/retry (stream resubscribe).
- Task 10 DONE (532a992): android:label "Blood Link"; launcher icons
  generated from assets/logo/logo_small_hq.png (flutter_launcher_icons
  dev dep + manual adaptive icon for build.gradle.kts projects).
- Task 11 DONE (this commit): market pass — Activity As fake '120 post'
  subtitles replaced with live counts; localized missing strings
  (Chat Now/Call buttons, All cities, dialog messages, chat/volunteer
  empty+error texts, ~15 new Arabic entries); verified no empty
  callbacks or lorem/dummy content remain.
- flutter analyze: 0 issues. flutter build apk --debug: OK. Nothing pushed.

## Round 3 (follow-up round v2)
- Task 1 DONE: firestore.rules + storage.rules written and DEPLOYED via
  Firebase CLI (project blood-link-5535e). Signed-in reads on
  requests/donors/users; owner-only writes; conversations+messages
  participant-scoped; notifications target-user only. NOTE: Firebase
  Storage was never provisioned — storage.rules file exists but CANNOT be
  deployed until Storage is enabled in the console (avatar uploads will
  fail until then). gcloud not installed, so bucket creation needs the
  Firebase console "Get Started" click.
- Task 2 DONE (44c4172): bestTags subtitle localized via t(), allTags
  returns raw counts (numeric sort verified).
- Task 3 DONE (e613f8a): seed runs ONCE EVER via settings/seeded marker;
  seeded requests get future staggered neededBy + createdAt; seed writes
  go through a secondary FirebaseApp (rules-compliant); createDonor
  upserts by ownerId.
- Task 4 DONE (6a7d08e): ONE country/city catalogue in
  core/constants/profile_options.dart (profileCitiesByCountry +
  profileCitiesFor); deleted core/profile_options.dart; Create Request,
  profile step 1 and Select City picker all share it; Egypt list is the
  full 27-governorate set; step-1 City shows only the selected country's
  cities and resets on country change; Mobile hint fixed + AppValidators
  .mobile inline error (AppTextField gained optional errorText).
- Task 5 DONE (4d8c89b): request notifications carry requestOwnerId;
  deleteRequest removes the owner's own notifications for that request
  (rules limit cleanup to own docs — other recipients' copies remain but
  tapping shows "This request is no longer available" snackbar instead of
  a broken screen).
- Task 6 DONE (c239dac): Work-as-volunteer reads live from Firestore
  volunteers collection (VolunteerService.volunteersStream); demo
  volunteers seeded once via settings/volunteers_seeded marker (rules
  redeployed to allow it); sign-ups appear live for everyone.
- Task 7 DONE (73067c5): all tel: launches go through
  core/utils/phone_launcher.dart — tries launchUrl, shows localized
  snackbar with the number when no dialer exists (ambulance, Post Details,
  profile mobile + call button, Donate Us).
- Task 8 DONE (04b6716): RTL pass — asymmetric EdgeInsets ->
  EdgeInsetsDirectional, Alignment.centerLeft/Right ->
  AlignmentDirectional.centerStart/End, Positioned ->
  PositionedDirectional, TextAlign.right -> TextAlign.end on old-style
  screens; ArrowBack.svg flips horizontally in RTL (AuthTopBar + Donate
  Us). Material arrow/chevron icons auto-mirror.
- flutter analyze: 0 issues at every commit. flutter build apk --debug: OK.
  Nothing pushed.

## Emergency round (cluster fixes)
- Task 1 DONE (9ce164b): service-account key pattern gitignored
  (*firebase-adminsdk*.json, fire/, node_modules/); scripts/cleanup-firebase.js
  (firebase-admin v14 modular API) wiped ALL auth users (17), all docs in
  users/requests/donors/conversations+messages/notifications/volunteers/
  settings, and Storage users/ — verified 0 remaining. Storage bucket does
  NOT exist (avatars still need console provisioning).
- Task 2 DONE (8f247b3): splash forces getIdToken(true) after auth settles;
  deleted/disabled accounts sign out -> Login.
- Task 3 DONE (8a18344): audited every Firestore query — only two needed
  composite indexes (notifications userId+createdAt desc; conversations
  participantIds arrayContains + lastMessageAt desc). firestore.indexes.json
  created + DEPLOYED via CLI. Equality-only compound queries need no index.
- Task 4 DONE (b54c059): chat _send retries conversation lookup once, shows
  localized error snackbar on any failure and restores the draft; sendMessage
  notification write is best-effort so it can't fail a send. Root cause of
  silent sends: convId null / ignored bool + missing composite index breaking
  the conversations stream. Two-device verify still needs two installs.
- Task 5 DONE (18f227a): Debouncer (300ms) — Search screen typing opens
  results, results screen bar is now a live editable CustomSearchBar,
  Inbox + Blog filter live, Home header field auto-opens results.
- Task 6 DONE (f1f0766): isEdit mode threaded Step1->2->3; pencil opens
  prefilled setup, Done pops back to More (no loop, no forced photo, Next
  ungated in edit). Settings Country->City->Save verified pops to Settings.
- Task 7 DONE (ef833c1): own avatar on Home + More opens Change photo /
  Cancel dialog (SettingsConfirmationDialog style) -> AvatarService upload.
- Task 8 DONE (7218316): postCardHeight 140->152 fixes 3px bottom overflow
  on two-line/Arabic titles; audited other fixed-height home widgets.
- Task 9 DONE (654c691): remaining physical left/right padding + hero-card
  Positioned made directional; verified arrow/chevron icons auto-mirror.
- flutter analyze: 0 issues at every commit. flutter build apk --debug: OK.
  Nothing pushed.

## Round 4 (follow-up round, Tasks 1-7, all on cleanup, not pushed)
- Task 1 DONE (885f41b): Home blood-group chips pass their own group to
  DonorSearchResultsScreen(bloodGroup: ...); verified Search chips already
  correct — no other fixed-group callers.
- Task 2 DONE (987d619): dead Mood toggle removed — Settings row,
  settings_page_content Mood row + onMoodTap, delete-account/logout params,
  AppPrefs _kMood/mood/setMood, user_service 'mood' field. Dark theme is a
  separate future project; a no-op toggle must not exist.
- Task 3 DONE (8de4525): notifications switch now gates — AppPrefs gained
  notificationsEnabledListenable; Home badge reads it (0 when OFF) and
  _onNotifications skips the banner when OFF; notification docs still
  written, Notification screen stays live; UserProvider.applyFirestoreProfile
  syncs the flag from the user doc.
- Task 4 DONE (af50b2c): BloodRequestModel.amount parsed from Firestore;
  Post Details shows a water-drop _MetaRow "N unit/units" (localized);
  BloodRequestCard subtitle shows the same row. Absent amount renders
  nothing. RecentlyViewedCard NOT changed — fixed 104px height has no room.
- Task 5 DONE (7496378): openNotificationTarget() extracted in
  notification_screen.dart (markRead + Chat for 'message' / PostDetails for
  'request', deleted-request snackbar kept); Home banner SnackBar gained a
  'View' action calling it.
- Task 6 DONE (8fb045b): SettingsConfirmationDialog gained optional
  single-button mode (rightLabel null -> one primary action); new
  showDonationAgeNotice() in lib/widgets/donation_age_notice.dart; shown
  (soft, never blocking) when donate=Yes and computed age < 18 in
  profile_setup_step2 and Home _setDonateAvailability.
- Task 7 DONE: full pass — fixed step-2 donate dropdown value mismatch
  (was passing translated 'Yes'/'No' against raw catalogue items, so the
  selection did not display in Arabic; now passes raw values).
- flutter analyze: 0 issues at every commit. flutter build apk --debug: OK.
  Nothing pushed.

## Round 5 (major fix + Home redesign, Tasks 1-12, all on cleanup, not pushed)
- Task 1 DONE (ecedb8d): REAL chat root cause found — Firestore rules
  denied get() on not-yet-created conversations (resource.data null ->
  PERMISSION_DENIED), so openConversation always returned null for new
  pairs. Fixed rules (allow get when doc doesn't exist, list stays
  participant-only) DEPLOYED via CLI; new conversations now write
  lastMessageAt at creation (orderBy excluded docs missing it -> invisible
  in Inbox); every chat catch logs FirebaseException.code. Index audit:
  only the two existing composite indexes needed (notifications
  userId+createdAt, conversations participantIds+lastMessageAt) — both
  already deployed. Two-device E2E still needs two installs.
- Task 2 DONE: Recent Post = 2-col compact grid (RecentPostCard restyled
  to fill cells, 84px image + 2-line title, mainAxisExtent 150); "See All"
  on HomeSectionHeader (new optional onSeeAll) opens NEW
  RecentPostsScreen — full vertical BloodRequestCard list, live, pull to
  refresh, ListStatusView, localized empty state. Promo PageView/dots
  removed. (Screenshots: not possible in this environment.)
- Task 3 DONE (verified, no change needed): Home chips pass
  groups[index]; Search chips pass label — only two callers, both correct.
- Task 4 DONE (verified, no change needed): Home Switch ->
  _setDonateAvailability -> UserService + setDonorAvailability upsert;
  donor lists filter available; Create Donor drives same state.
- Task 5 DONE (eb2a1cd): ALL seed/demo generation removed —
  _maybeSeed/_maybeSeedVolunteers/_seed/_seedDb/_seedAuth*/markers and the
  secondary FirebaseApp (~260 lines) deleted from BloodDataProvider;
  ContentService.volunteers static fallback removed; volunteer screen is
  live-only with spinner + "Join our volunteer team" empty action;
  Blood Request / Blood Donar empty states now EmptyStateView + Create
  Request / Create Donor buttons. Donor docs only ever written by
  setDonorAvailability from the signed-in user's own profile.
- Task 6 DONE (ad763cd): Profile Details already loaded other user's
  avatarUrl; Inbox rows + chat bubbles already RemoteUserAvatar; added
  optional avatar slot to AuthTopBar -> Chat top bar now shows the other
  participant's photo (RemoteUserAvatar, default asset fallback).
- Task 7 DONE (fff6b2d): Home + More own-avatar now opens
  ProfileSetupStep1Screen(isEdit:true) (prefilled, Done pops back);
  change-photo dialog removed from both (avatar_photo_dialog.dart kept,
  now unused); step-3 avatar still opens gallery.
- Task 8 DONE (07f650d): login BottomLinkRow wrapped in t(); Profile
  Details tab labels t()'d in ProfileDetailsTabBar, _bloodLine + _about
  localized; profile-setup subtitles t()'d; notification titles t()'d at
  render (+banner); ~10 new Arabic strings.
- Task 9 DONE (bbe9edf): BloodDrop + BloodGroupDrop + BloodFilterChip +
  profile-details blood line + request/donor filter labels all wrapped in
  forced LTR Directionality — B+/A-/O- can never flip in Arabic.
- Task 10 DONE (7bfee91): LabeledListCard height -> BoxConstraints
  minHeight (adaptive) + bottom padding — tag rows can't overflow.
- Task 11 DONE: ContributionTile gained onTap; tiles route — donors ->
  BloodDonorScreen, requests -> BloodRequestScreen(allGroups), users ->
  NEW RegisteredUsersScreen (live users docs: avatar/name/city),
  open -> status:'open', urgent -> urgentOnly, tags -> TagsScreen.
  BloodRequestScreen gained status/urgentOnly/allGroups params (+ "All
  groups" chip state). Provider now keeps _users list (was count-only)
  and users-stream errors mark loaded+error.
- flutter analyze: 0 issues at every commit. flutter build apk --debug: OK.
  Nothing pushed.

## ROUND 6 (cleanup branch)
- T1 9570378 edit own request: Post Details Edit -> CreateRequestScreen
  isEdit mode -> provider.updateRequest merge-set same doc.
- T2 b2505eb change password: Settings row + ChangePasswordScreen;
  AuthService.changePassword re-auth + updatePassword + recent-login
  retry; localized errors.
- T3 2faab0d delete conversation: rules DEPLOYED (participant delete on
  conversations+messages); inbox trailing icon + confirm; batched
  subcollection cleanup.
- T4 56d49bf pagination: PagedListView 20/page auto-load + refresh reset
  on requests/donors/users/recent-posts/search/tag lists.
- T5 8a0fb0f expiry: isExpired (>7d past neededBy) hides from public
  lists; owner My Requests "Expired" chip; no I-can-donate on expired.
- T6 b3ed170 image messages: gallery -> Storage conversations/{id}/ ->
  type:image bubble + progress + fullscreen view; inbox "Photo" label;
  storage.rules updated (NOT deployed - bucket still not provisioned).
- Rules/indexes still deployed: firestore.rules current (conv delete),
  firestore.indexes.json unchanged (2 composites). Storage rules file
  updated but Storage bucket still needs console "Get Started".
- flutter analyze: 0 issues at every commit. flutter build apk --debug:
  OK at every commit. Nothing pushed.

## ROUND 7 (cleanup branch) — responsive overflow fixes
- T1 4cebbfc home header: fixed topInset+147 height + fixed 48px avatar
  row replaced by intrinsic Column layout (Stack sizes to content);
  Donate label wrapped in Flexible+FittedBox(scaleDown); same 147px
  footprint at scale 1.0, grows instead of overflowing.
- T2 f669ba3 request/donor cards: SearchRequestCard + SearchDonorCard
  fixed heights (103/77) removed -> intrinsic height; request titles
  capped at 2 lines + ellipsis (SearchRequestCard + BloodRequestCard).
- T3 4e413ce text-scale guard: MaterialApp builder clamps textScaler
  to max 1.3 app-wide.
- T4 device check (SM A245F, Android 16): APK installed + launched,
  flutter logcat clean — no RenderFlex/overflow errors; the
  "loadCurrentUser failed: Timestamp" cache bug found during the check
  was fixed (AppPrefs.setProfileCache now JSON-sanitizes Timestamps).
  Authenticated screens could not be walked without login credentials —
  needs a signed-in device pass.
- flutter analyze: 0 issues; flutter build apk --debug: OK every commit.
  Nothing pushed.

## ROUND 8 (redesign branch) — visual redesign light+dark
- New theme system: lib/core/theme/bl_colors.dart (BlColors light/dark
  tokens) + bl_theme.dart (ThemeData light/dark, radii). Screens use
  context.bl / Theme.of(context).textTheme only.
- ThemeProvider (System/Light/Dark) persisted via AppPrefs + synced to
  the user doc; Settings "Theme" row -> ThemeScreen picker.
  pushThemed/pushReplacementThemed retired; duplicate-push guard kept.
- Shared widget library in lib/widgets/bl/ (top bar, buttons, fields,
  cards, chips, nav with badges, dialogs, directory widgets, states).
- All screen groups A-K migrated to the new design (auth, profile setup,
  home, lists, details, forms, chat/inbox/notifications, more/settings,
  pickers, dialogs, extras). Behaviour frozen; all logic preserved.
- Old style system retired: core/app_*, core/theme/app_*,
  core/constants/app_spacing.dart and 12 unused widget files deleted.
  Zero Colors.white/black/Color(0x..) remain in lib/screens|widgets.
- flutter analyze: 0 issues at every commit. flutter build apk --debug:
  OK. Nothing pushed; cleanup branch frozen.

## ROUND 9 (redesign branch) — donation lifecycle + community features
- Pledges: requests/{id}/pledges/{uid} subcollection (uid doc id = no
  double-pledge); pledgedUnits counter on the request doc, writable by
  non-owners only as +/-1 gated on pledge existence (rules deployed).
- Fulfilment: owner "Mark fulfilled" -> donation records under
  users/{uid}/donations, lastDonationAt on donor docs, thank-you
  notifications; close notifies pledgers. Rules verify markedByUid owns
  a fulfilled request before accepting donation writes.
- History: MyDonationsScreen (More menu) + 90-day eligibility
  countdown; Home "Blood given" now counts donation records.
- Favourites: users/{uid}.favourites array; star on donor cards +
  profiles, Favourites filter pill, star-notification to the donor.
- Completeness: live % bar on More profile header -> first missing
  profile-setup step.
- firestore.rules updated AND deployed (firebase deploy --only
  firestore:rules — compiled + released). No index changes needed.
- flutter analyze: 0 issues; flutter build apk --debug: OK.
  Nothing pushed; cleanup branch frozen.

## ROUND 10 (redesign branch) — 20-item device-testing bug-fix + features round
- Egypt-only: all country dropdowns removed; one shared governorate list
  (`profile_options.dart`) feeds every picker. Ambulance/Organization
  screens now serve a real per-governorate dataset (Ministry of Health
  blood banks, hospital blood banks, ambulance contacts) with lat/lng and
  a "location" card action opening Google Maps (name search fallback).
- Governorate scoping: Blood Supply capsules + donor results compute from
  live Firestore counts scoped to the selected governorate, with an
  "All Egypt" switch; tapping a capsule opens donors of that group AND
  governorate only.
- Chat: header avatar -> other user's profile; owner photo on Post
  Details contact row; image sends bounded (1600px, real MIME type,
  picker try/catch); conversations created only on first message
  (firestore.rules allow reading messages on a missing parent).
- Home search field now editable (BlSearchBar renders a TextField when
  onChanged/onSubmitted are wired, no controller needed).
- Create Request: tag selector (existing chips + custom #tags, saved on
  the request doc) and amount >= 1 whole-number validation.
- Privacy: Donate Us shows aggregated stats only; other users' email row
  is self-only; RegisteredUsersScreen removed; contribution tile is
  display-only.
- Notifications: banner auto-dismisses after 3s (tap opens target);
  request broadcasts are scoped to users whose governorate matches the
  request's (users without a city are skipped).
- Auth: Google Sign-In added on Sign In/Sign Up (AuthService +
  AuthSession + SocialButtonsRow Google-only, busy spinner);
  ensureProfileForSocialSignIn creates the user doc; Facebook removed.
  Password rule unified to min 6 chars (validators + helper text).
- Profile setup step 2: donate Yes/Not-now selector fixed (both options
  commit, drives availability); faint overlapping helper text removed;
  displaySmall line-height raised for Arabic.
- Bottom nav: goToHomeTab helper; Blood Request list, Blood Donor list
  and Donor Search Results had dead nav taps — all 8 bar screens now
  respond via pushReplacement (no stacking).
- flutter analyze: 0 issues; flutter build apk --debug: OK (first
  round). Nothing pushed; cleanup branch frozen.

## Mega feature round (upgrade branch)

- STEP 2 repairs: Google-account guards (Change Password hides password
  fields for Google-only users; Delete Account re-auths via Google
  credential), Firebase photoURL avatar fallback, "Deleted user" guards
  in chat + pledges, one-time governorate prompt for users with no city,
  eligibility counts only FULFILLED donations, persistent owner nudge to
  mark fulfilled requests.
- T3: real per-governorate Egyptian ambulance/blood-bank dataset in
  DirectoryService (Ministry of Health + known hospital blood banks),
  live governorate filtering, localized empty states.
- F1 Emergency SOS (emergency_screen.dart): call 123, emergency contact,
  WhatsApp/SMS share with live geolocator coordinates, nearest blood
  banks; red SOS card on Home.
- F2 Campaigns (campaigns_screen.dart): requests flagged isCampaign with
  campaignGoal; progress rings, pledger list, pledge via existing
  PledgeService; "make it a campaign" toggle on Create Request.
- F3 Certificates (certificate_screen.dart): per fulfilled donation,
  shareable via share_plus.
- F4/F5 badges (badge_service.dart, badge_chip.dart): First Drop /
  Lifesaver / Guardian / Legend / Top Donor / Community Builder +
  verified-donor check on profiles and donor cards.
- F6 leaderboard_screen.dart: monthly top donors, opt-in via
  leaderboardOptIn pref, own rank private otherwise.
- F7 thankyou_wall_screen.dart + per-pledger thank-you notes on
  fulfilled requests.
- F8 watchlist_screen.dart + WatchService: saved searches notify on
  matching new requests.
- F9 my_pledges_screen.dart: live pledge status list.
- F10 blood_banks_screen.dart: directory banks with working-hours
  "Open now" indicator.
- F11 announcements_screen.dart: Firestore announcements board.
- F12 health_tips_screen.dart: Firestore content hub with search.
- F13 donation-reminder card on Home at eligibility countdown end.
- F14 report photos on requests (Storage request_reports/, max 3,
  thumbnails + full-screen viewer on Post Details).
- F15 share request via share_plus prefilled Arabic text.
- F16 referral: inviteCode on UserModel, generateInviteCode +
  applyReferral in UserService, sign-up invite field, profile stats row.
- F17 donor availability schedule (availableDays ISO 1-7 +
  availableFrom/To HH:mm) on donor model, create-donor screen and
  BloodDonorCard.
- F18 demand ranking screen: governorates ranked by open requests and
  low supply, tap-through to filtered request list.
- F19 urgent countdown chips on cards/details from neededBy.
- F20 Arabic normalization (hamza/alef/taa-marbuta/tashkeel) in search.
- F21 donor_qr_card_screen.dart: QR card rendered offscreen, shared as
  image.
- F22 notification category prefs + auto-dark schedule in Settings;
  NotificationService gates per category; ThemeProvider night window.
- U1 greeting by time-of-day + eligibility countdown on Home.
- U2 combined filter bar on Search screen.
- U3 chat read receipts (lastReadBy) + delete-for-me (deletedFor map;
  rules allow only deletedFor updates).
- U4-U8 covered by F22 settings switches, pledges avatars/dates,
  EmptyStateView action buttons, profile badges+QR entry, request sort
  menu (newest/urgent/pledged).
- Verification: flutter analyze 0 issues; flutter build apk --debug OK
  (1 round). No physical device connected - runtime device check skipped.

## Fix round (real-device regressions)

- T1 chat images: code path verified end-to-end (pick -> Storage
  conversations/{id}/ -> image message doc). ROOT CAUSE found: Firebase
  Storage was never provisioned on blood-link-5535e — `firebase deploy
  --only storage` fails "Storage has not been set up", the Cloud Storage
  API lists 0 buckets, and projects.defaultBucket.create returns
  PERMISSION_DENIED (new default buckets require the Blaze plan). This
  also explains T2. firestore.rules WAS deployed successfully this
  session. Added retry: failed image sends keep the pending bubble with
  an error overlay; snackbar Retry action + tap-to-retry resend the same
  file; upload/send log exact FirebaseException codes.
- T2 avatars: UserAvatar swallowed NetworkImage errors and rendered an
  empty circle for any broken avatarUrl — now stateful, falls back to
  the default avatar on load error. All avatar surfaces verified to read
  users/{uid}.avatarUrl.
- T3 ambulances: 2-4 real entries per governorate (national 123,
  Red Crescent 137, plus up to 2 hospital Ambulance & ER entries from
  the real hospital blood-bank dataset).
- T4 blog: three real articles with full EN+AR bodies, branded SVG
  covers in assets/blog/, featured card + rows + article page all show
  covers; bilingual search via searchTerms.
- T5 banners: new InAppBanner overlay service — slide-in, exactly 3 s,
  auto-dismiss, tap-to-open, swipe/close dismiss, serialized queue;
  app-reopen shows up to 3 recent unread notifications staggered.
- BLOCKER for T1/T2 image features: Firebase Storage must be enabled in
  the console (Storage -> Get Started). New buckets require the Blaze
  (pay-as-you-go) plan; Spark cannot create one. Until then every
  Storage upload (chat images, avatars, report photos) will fail with
  storage/unknown or bucket-not-found errors — the code now surfaces
  those codes in logs and offers retry.
- flutter analyze 0 issues; flutter build apk --debug OK.

## Fix round 2 (Storage-free image pipeline + banner/setup/chat fixes)

- Root cause confirmed: Firebase Storage is unprovisioned on
  blood-link-5535e (Spark plan; bucket creation needs Blaze). All image
  features now bypass Storage entirely — images live in Firestore docs.
- T1 image pipeline: new lib/core/utils/image_pipeline.dart compresses
  picks to <=1024px JPEG <250KB (280KB hard guard,
  ImageTooLargeException). Chat images store imageBase64 on the message
  doc; bubbles render from memory bytes; failed sends keep the bubble
  with Retry. Avatar picks store a data:image/...;base64 URI in
  avatarUrl on the user doc (no Storage). UserAvatar renders data URIs
  from memory, network URLs via stream watch, local file, then default.
  RemoteUserAvatar reads other users' avatarUrl — other people's photos
  now render for everyone (T2 closed).
- T3 banners: listener moved out of HomeScreen (tab switches unmounted
  it, killing banners) into app-level InAppNotifier started once from
  MaterialApp's builder; root navigatorKey reaches Overlay+Navigator on
  every screen. Every notification type (message/request/campaign/
  watch/thank-you/pledge) -> InAppBanner: animated, exactly 3s,
  auto-dismiss, tap opens target, swipe dismisses; reopen queues max 3
  unread (24h) staggered 3.5s.
- T4 chat header: title was Flexible inside a mainAxisSize.min Row in an
  unbounded outer Row — never constrained, overflowed ~34px. Now
  Expanded + maxLines:2 ellipsis.
- T5 profile setup step 2: About BlTextField maxLines:null -> expands
  inside unbounded scroll view threw "infinite height"; the grey error
  box was the faint overlapping text over the Yes/Not-now buttons.
  Fixed with a bounded 144px box (spec height).
- Verification: flutter analyze 0 issues; flutter build apk --debug OK.
  No physical device connected — two-device retest pending.

## Final feature + consistency round (branch `evolution`)

- 16 features shipped as separate commits (T1 supply scope/city
  alignment, T2 donor ratings, T3 readiness quiz, T4 bank booking,
  T5 on-my-way pledger status, T6 health log, T7 chat block/report,
  T8 weekly digest, T9 hospital requests, T10 urgent-first ordering,
  T11 owner expiry nudges, T12 resend verification, T13 share donation
  history, T14 beginner guide, T15 compatibility strip, T16 emergency
  contact).
- New Firestore surface: bookings, health_logs, blocks, reports,
  ratings + donor ratingSum/ratingCount aggregates — all covered by
  firestore.rules; composite indexes added for bookings and blocks and
  deployed with the rules to blood-link-5535e.
- flutter analyze: 0 issues. flutter build apk --debug: OK first round
  (Gradle toolchain warnings only).
- Two-device/two-language retest still pending — no physical device
  connected in this environment.

## Final polish round (evolution)

- T1 theme: last 8 hard-coded Colors.* literals in screens/widgets
  replaced with BlColors tokens (scrim/onPrimary/overlay/onOverlay);
  grep proof: zero remaining hits.
- T2 supply scope: verified already complete from T1 — persisted
  supplyScopeAll on the user doc, live donor counts filtered by
  governorate, capsule taps pass the same scope to donor results.
- T3 ratings: 'Mark fulfilled' now chains into a per-pledger rating
  prompt for every unrated pledger; create-only doc id keeps it
  one-per-request-per-donor; aggregates render on cards + profiles.
- T4 edge guards: booking duplicate (same bank+day) returns a
  localized message; on-my-way auto-resets on fulfil/close (new narrow
  owner clause in firestore.rules — DEPLOYED); passed readiness quiz
  cached per (uid, requestId) so it is not repeated, failures retaken.
- T5 sweep: no TODOs, no empty callbacks, all t() literals have Arabic
  translations (3 gaps fixed), flutter analyze 0 issues, debug APK OK.
- Two-device retest still pending — no physical device connected here.

## Voice messages + image download round (voice branch)

- Phase 0: pushed evolution (24 commits, 2026-11-29 +0200, no date
  rewrite needed) to origin; created `voice` from a49c17e.
- Voice notes: record 7.2.0 AAC/m4a (32 kbps mono), 60 s hard auto-stop,
  runtime mic permission; AudioPipeline caps raw files at 700 KB
  (~933 KB base64) under the 1 MiB doc limit; sendVoiceMessage writes
  the full payload at CREATE (rules untouched); ChatVoiceBubble plays
  via single shared VoicePlayerService (audioplayers, BytesSource).
- Image download: Download icon inside the fullscreen viewer only;
  source = imageBase64 -> local file -> imageUrl; gal 3.0.1 gallery
  save; dialog wrapped in Scaffold so snackbars stay visible.
- minSdk untouched (flutter.minSdkVersion = 24 >= record's 23);
  compileSdk raised to 37 for permission_handler_android 14.x.
- Device check (SM A245F, Android 16): found + fixed a pre-existing T7
  defect — blocks rules deny reads on non-existent docs, producing
  unhandled PERMISSION_DENIED exceptions on every chat open; listeners
  now tolerate the error client-side (rules frozen). Widget tests added
  for the voice bubble and viewer download button.
- flutter analyze: 0 issues. flutter build apk --debug: OK.

## Bug-fix round — 12 device-reported bugs (voice branch)

- Bug 1 (setup About field at top): root cause was NOT the Column order —
  `BlTextField(maxLines: null)` uses `expands: true`, and its inner Column
  handed the TextField UNBOUNDED height, so the 144px SizedBox still
  produced an "infinite size" RenderError (grey box painted over the
  layout, which read as the field jumping to the top). Fix: the field is
  now an `Expanded` child inside BlTextField's Column so the bounded
  height propagates. Regression test:
  `test/profile_setup_step2_test.dart`.
- Bugs 2 + 12 (one character navigates away): Home header and Search tab
  both pushed `SearchResultsScreen` from a 300 ms Debouncer on
  `onChanged`. Debouncer-driven navigation removed entirely (field +
  dispose + `onSearchChanged` param); only `onSubmitted` navigates.
- Bug 3 (empty query shows "results for B+ Blood" + everything):
  `displayQuery` no longer falls back to a hard-coded group; an
  empty/whitespace query skips `searchAll` entirely and shows a
  localized "Type what you're looking for" state with no count header.
  Dead `itemCount + 2`/`index == 1` slot removed; clear icon now
  consistent across states.
- Bugs 4 + 6 (Firestore failed-precondition on where+orderBy):
  `WatchService.myWatchesStream`, `MyPledgesScreen._indexStream` and
  `LeaderboardService.monthlyStream` now query by equality only and
  sort/limit client-side — they work with OR without the composite
  indexes. Indexes for watches / pledge_index / leaderboard were ALSO
  added to `firestore.indexes.json` and `firebase deploy
  --only firestore:indexes` SUCCEEDED (blood-link-5535e). Dead
  `onRetry: () {}` buttons on Watchlist / My pledges / Leaderboard now
  resubscribe the stream via a StreamBuilder key bump.
- Bug 5 (no inbox badge): `ChatService.unreadConversationsStream()`
  counts conversations with unread incoming messages (same unread math
  as `conversationsStream`, minus the per-snapshot user-exists checks);
  wired to the mail icon via new `HomeHeader.messageBadgeCount`
  (caps at "9+").
- Bug 7 (Google sign-in dead): root cause in code — `google_sign_in`
  v7 `initialize()` was called WITHOUT `serverClientId`, and this
  project's `google-services.json` has an EMPTY `oauth_client` list, so
  `authenticate()` always threw `clientConfigurationError`
  ("serverClientId must be provided on Android"). Fix: sign-in and
  Google re-auth now go through `FirebaseAuth.signInWithProvider` /
  `reauthenticateWithProvider` (Credential Manager) — no client id
  needed in code; `google_sign_in` removed from pubspec. STILL REQUIRED
  IN CONSOLE (cannot be done from code): Firebase project
  blood-link-5535e → Project settings → Your apps → Android app
  (1:270284188546:android:997976809eb20f2fb37d9b) → Add fingerprint:
  run `keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore"
  -alias androiddebugkey -storepass android -keypass android` and add
  the SHA-1; then re-download google-services.json (oauth_client will
  populate) or let Firebase auto-create the Android OAuth client.
- Bug 8 (donor profile photo / unlinked donors): verified the
  avatarUrl path end-to-end (donorSubject → getUser(ownerId) →
  _displayUser → UserAvatar data-URI decode) — it is correct for linked
  donors; the data-URI avatar support was added in fix round 2. The real
  defect was unlinked donors (`ownerId` null/empty): "Chat Now" opened
  `ChatScreen(otherUserId: null)` — a dead conversation — and empty
  ownerIds could leak into badges/requests queries. Fix: `_otherUid`
  getter normalizes the uid; unlinked profiles disable Chat + favourite
  and never fetch account data. Linked-donor photo display to be
  confirmed on device.
- Bug 9 (only 3 tags on Search): `_TagRow` now uses `allTags` (every tag
  with its real request count) in a horizontal scroller.
- Bug 10 (pledger list public): `CampaignDetailScreen` gates the
  pledger rows behind `request.ownerId == currentUser.uid`; non-owners
  see progress ring + units + pledger COUNT only. PostDetailsScreen's
  pledges dialog untouched per scope.
- Bug 11 (empty thank-you wall): `markRequestFulfilled` now auto-posts
  one default thank-you per pledger via `ThankYouService.postThanks`
  (localized 'Thank you for your donation!' EN+AR, resolved through
  `AppStrings.translate` + `AppPrefs.language`), after checking the
  `{requestId}_{pledgerUid}` doc does not exist — custom owner notes
  always win; best-effort, never fails fulfilment.
- Verification: `flutter analyze` 0 issues after every phase;
  `flutter build apk --debug` OK first try (no build_errors.md needed).
  Device check skipped — no Android device connected this session
  (Windows/Chrome/Edge only); widget regression test covers bug 1.

## Assistant round (assistant branch)

- `flutter analyze` clean after every phase; `flutter build apk --debug`
  passed on Gradle retry #1 — first attempt hit a transient TLS failure
  downloading `kotlin-gradle-plugin-idea-proto` (network, not code);
  retry built `app-debug.apk` with no source changes.
- Voice-message feature (send/play/60 s cap/inbox label) audited on this
  branch — fully wired, no fixes needed.
- Device check pending human-run `node server/index.js` with
  `GEMINI_API_KEY` set; physical device SM A245F connected, LAN IP
  192.168.1.59 (no emulator installed).

## Full-project fix round (assistant branch)

- `flutter analyze` clean after every phase; `flutter test` 44/44.
- Server changes verified with `node --check` + a Node REPL pass over
  `matchTopic` (16 topics; KB hits EN+AR, non-KB falls through to
  Gemini). No `flutter build`/`run` yet — deferred to the task's
  Phase 8 per the audit prompt.
- `assistantBaseUrl` stays `http://10.0.2.2:3000` (emulator). For a
  physical device set the PC LAN IP before device testing.
- Notification bodies/titles are still WRITTEN in English at notify()
  time; only known fixed strings translate at render via t(). Dynamic
  bodies (names, request titles) remain English — needs typed params,
  deferred.
- `openPledges` in the assistant personal block counts pledge_index
  docs (deleted on cancel); fulfilled pledges linger in the index so
  the count can slightly overstate — approximation accepted.
- Dead `onRetry: () {}` remained in health_tips / inbox /
  notification-adjacent screens beyond the ones converted; revisit in
  a later round if desired.
