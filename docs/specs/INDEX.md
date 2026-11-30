# Combined notes

## Added in this branch

# Screen specs index

Screens already built. Never rebuild a screen listed here.

| Screen | One-line summary | Code file |
|---|---|---|
| Login | Mobile + password, forgot-password link, social buttons, Sign Up link. | `lib/screens/login_screen.dart` |
| Sign Up | Name, mobile, password, social buttons, Login link. | `lib/screens/sign_up.dart` |
| Forget Password | Mobile number field + Send → Verification Code. | `lib/screens/forget_password.dart` |
| Verification Code | Five OTP boxes, resend timer text and Verify. | `lib/screens/verification_code.dart` |
| Personal Information (Profile Setup step 1) | Name, mobile, blood group, country, city with Next → Basic Information. | `lib/screens/profile_setup.dart` |
| Basic Information (Profile Setup step 2) | DOB + age, gender, donate-blood and about-yourself form with Skip and Next. | `lib/screens/profile_basic_info.dart` |
| Upload Your Image (Profile Setup step 3) | Dashed profile-photo upload area, 1MP note, Skip and disabled Home. | `lib/screens/profile_photo.dart` |
| Profile Details (User Profile) | Photo header, Chat/Call, About/Create Ads tabs: details card + About text + social icons (About) or blood-request ad card (Create Ads). | `lib/screens/profile_details.dart` |
| Blood Donar | Place selector + donor cards (name, B+ drop avatar, phone) + floating B+ Blood filter. | `lib/screens/blood_donor.dart` |
| Inbox | Search field + chat rows (avatar, name, message, timestamp); OCR-recovered, this model cannot view images. | `lib/screens/inbox_screen.dart` |
| Notification | Today/Yesterday grouped notification rows with coloured icons, titles, subtitles and times. | `lib/screens/notification_screen.dart` |
| Create Request | Ten-field blood request form (title, group, amount, date, hospital, reason, contact, mobile, country, city) with Get Started button. | `lib/screens/create_request.dart` |
| Search | Search field, blood-group drop chips, tag pills, recent request/donor cards and Home/Search/More bottom navigation. | `lib/screens/search_screen.dart` |

Specs exist for Basic Information (`docs/specs/profile_basic_info.md`), Upload Your Image (`docs/specs/profile_photo.md`, also `docs/screen_specs.md`), and Profile Details (`docs/specs/profile_details.md` for the About tab, `docs/specs/profile_details_create_ads.md` for the Create Ads tab). The other screens were built in earlier sessions and their source images are not in `Screen/`.

> Profile Details was listed here from an earlier session, but its code file was missing at the start of the 2026-11-24 session. It was recreated from the existing About spec and extended with the Create Ads state from its new spec; the source image for the About state was not reopened.

> 2026-11-26 session (earlier): `Screen/` contained only `17_User Profile.png`
> and `18_User Profile.png`, both already covered by the Profile Details screen
> above. No screen was rebuilt. Navigation was centralized in
> `lib/core/app_router.dart`; no code path in this table changed.

> 2026-11-26 session (later): `Screen/` contained `19_Blood Donar.png`, built as
> the Blood Donar screen (`docs/specs/blood_donor.md`). It is reachable from the
> route table; the Home screen that should link to it does not exist yet.

> 2026-11-26 continuation: `Screen/` still contains only `19_Blood Donar.png`,
> already listed above. No new screen was built; routes, specs and the action
> map were verified unchanged.

> 2026-11-26 (Notification session): `Screen/` contained `21_Notification.png`,
> built as the Notification screen (`docs/specs/notification.md`). The design
> image could not be displayed to this model, so its text and layout were
> recovered with OCR and pixel analysis and recorded in the spec.

> 2026-11-26 (Create Request session): `Screen/` contained
> `23_Create Request.png`, built as the Create Request screen
> (`docs/specs/create_request.md`, `lib/screens/create_request.dart`). The
> image could not be displayed to this model; text/layout were recovered with
> OCR and pixel analysis and recorded in the spec.

> 2026-11-26 (Search session): `Screen/` contained `24_Search.png`, built as
> the Search screen (`docs/specs/search.md`, `lib/screens/search_screen.dart`).
> As in the Inbox/Notification/Create Request sessions, the image could not be
> displayed to this model; text/layout were recovered with OCR and pixel
> analysis and recorded in the spec, including its uncertain labels.


## Existing notes from the remote branch

# Screen specs index

Screens already built. Do not rebuild a screen listed here.

| Screen | One line | Code file |
| --- | --- | --- |
| Inbox | Conversation list with header, search field, 3 chat rows and unread badge. | `lib/screens/inbox_screen.dart` |
| Work as volunteer | Red hero card with join CTA, illustration, intro copy and 3 volunteer rows. | `lib/screens/work_as_volunteer_screen.dart` |
| Chat | Chat with centred contact title, 5 message bubbles and a bottom composer. | `lib/screens/chat_screen.dart` |
| Tags | Four bordered tag cards with title and request-count subtitle. | `lib/screens/tags_screen.dart` |
| Tag | Tag detail with two red-icon cards, hospital name and date rows. | `lib/screens/tag_detail_screen.dart` |
| FAQ | Five numbered FAQ entries with 3-line answers and full-width dividers. | `lib/screens/faq_screen.dart` |
| Blog | Search field, featured image card and three thumbnail article rows. | `lib/screens/blog_screen.dart` |
| Settings | Nine pastel-icon setting rows with dividers and red accent icons. | `lib/screens/settings_screen.dart` |

## Pre-existing screens (built before this session)
| Screen | Code file |
| --- | --- |
| Splash | `lib/screens/splash_screen.dart` |
| Welcome / Onboarding | `lib/screens/welcome_screen.dart` |
| Login | `lib/screens/login_screen.dart` |
| Sign Up | `lib/screens/sign_up.dart` |
| Forget Password | `lib/screens/forget_password.dart` |
| Verification Code | `lib/screens/verification_code.dart` |
| Emergency SOS | `lib/screens/emergency_screen.dart` |
| Campaigns list + detail | `lib/screens/campaigns_screen.dart` |
| Donation certificate | `lib/screens/certificate_screen.dart` |
| Monthly leaderboard | `lib/screens/leaderboard_screen.dart` |
| Thank-you wall | `lib/screens/thankyou_wall_screen.dart` |
| Saved searches / watchlist | `lib/screens/watchlist_screen.dart` |
| My pledges | `lib/screens/my_pledges_screen.dart` |
| Blood banks directory | `lib/screens/blood_banks_screen.dart` |
| Announcements board | `lib/screens/announcements_screen.dart` |
| Health tips hub | `lib/screens/health_tips_screen.dart` |
| Demand ranking | `lib/screens/demand_ranking_screen.dart` |
| Donor QR card | `lib/screens/donor_qr_card_screen.dart` |
| Beginner guide | `lib/screens/guide_screen.dart` |
| Blocked users | `lib/screens/blocked_users_screen.dart` |
| Bank booking sheet | `lib/widgets/bank_booking_sheet.dart` |
| Health log dialog | `lib/widgets/health_log_dialog.dart` |
| User report dialog | `lib/widgets/user_report_dialog.dart` |
| Donation readiness quiz | `lib/widgets/donation_quiz_dialog.dart` |
| Weekly digest | `lib/services/weekly_digest_service.dart` |
| Chat voice messages + image download | `docs/specs/chat_voice.md` |

| AI health assistant chat + floating accessibility assistant | `docs/specs/assistant.md` |
