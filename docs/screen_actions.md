# Combined notes

## Added in this branch

# Screen actions map

Input for the later backend/Firebase wiring task. It describes what each
visible field and tappable element is expected to do; it does not add features
that are not visible in the designs.

## Status legend

- **navigation done** — the link works today with named routes.
- **needs backend** — needs Firebase/API/device integration later.
- **needs validation** — needs form validation before continuing.
- **local UI only** — current state is local to the screen/widget.
- **pending screen** — the destination screen does not exist yet.

## Navigation graph (current)

```
Login ── Signup ──────────────► Sign Up
  │                                │
  ├── Forgot Password? ──────► Forget Password ── Send ──► Verification Code
  │                                                              │
  └── (Login / social = empty)                                   └── Verify = empty

Sign Up ── Sign Up ──► Profile Setup ── Next ──► Basic Information
                                                        │
                                                        ├── Next ──► Upload Your Image
                                                        └── Skip ──► Upload Your Image

Upload Your Image ── Skip / Home = empty (Home screen not built)

Blood Donar ── donor card ──► Profile Details
      └── back = pop; no incoming link yet (Home screen not built)

Profile Details ── incoming from Blood Donar / Search donor cards

Notification ── back = pop; no incoming link yet (Home screen not built)
       ├── rows (Blood Camp / Blood Request / Facebook live / Message request) = empty
       └── "click here" = empty

Create Request ── back = pop; no incoming link yet (Home screen not built)
       └── Get Started = empty (submit needs backend)

Search ── donor card ──► Profile Details (placeholder donor data)
  ├── bottom Home tab = empty (Home screen not built)
  ├── bottom Search tab = current screen
  └── bottom More tab = empty (More screen not built)
      blood-group chips / tags / request cards = empty (detail screens not built)
```

All named routes are defined in `lib/core/app_routes.dart`; the route table is
in `lib/core/app_router.dart`.

---

## Login

- Route: `/login` (`AppRoutes.login`)
- Code: `lib/screens/login_screen.dart`
- Entry point: app initial route.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Mobile | `LabeledTextField`, numeric, digits only, max 11 | 11-digit mobile number starting with `01` | Sign-in identifier; also mirrors the shared user mobile | needs validation, needs backend |
| Password | `LabeledTextField`, obscured | Account password | Sign-in credential | needs validation, needs backend |

The subtitle says "email address", but the field is Mobile. Kept as designed;
see design inconsistencies.

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()`; no-op on the root route | Return to the previous screen | navigation done |
| Forgot Password? | Opens Forget Password | Same | navigation done |
| Login | Empty callback | Sign in with mobile + password; on success open Home (not built) | needs backend |
| Facebook | Empty callback | Facebook sign-in | needs backend |
| Google | Empty callback | Google sign-in | needs backend |
| Signup | Opens Sign Up | Same | navigation done |

---

## Sign Up

- Route: `/sign-up` (`AppRoutes.signUp`)
- Code: `lib/screens/sign_up.dart`
- Entry point: Login → Signup.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Name | `LabeledTextField`, text | User's full name | Save to the user profile | needs validation, needs backend |
| Mobile Number | `LabeledTextField`, numeric, digits only, max 11 | 11-digit mobile number starting with `01` | Account identifier | needs validation, needs backend |
| Password | `LabeledTextField`, obscured | Password: > 6 characters, one capital, one digit, one special character | Account credential | needs validation, needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to Login | navigation done |
| Sign Up | Local validation → saves name/mobile to the shared provider → opens Profile Setup | Create the account, then continue to Profile Setup | navigation done (local only), needs backend |
| Facebook | Empty callback | Facebook sign-up | needs backend |
| Google | Empty callback | Google sign-up | needs backend |
| Login | `maybePop()` back to Login | Same | navigation done |

---

## Forget Password

- Route: `/forget-password` (`AppRoutes.forgetPassword`)
- Code: `lib/screens/forget_password.dart`
- Entry point: Login → Forgot Password?.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Mobile Number | `LabeledTextField`, numeric, digits only, max 11 | 11-digit registered mobile number | Send an OTP to this number | needs validation, needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to Login | navigation done |
| Send | Local validation → saves the number → opens Verification Code | Request an OTP, then open Verification Code | navigation done (local only), needs backend |

---

## Verification Code

- Route: `/verification-code` (`AppRoutes.verificationCode`)
- Code: `lib/screens/verification_code.dart`
- Entry point: Forget Password → Send.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Code box 1–5 | Five `TextField`s, numeric, one digit each | 5-digit OTP | Verify the code | needs backend |

Auto-advance on typing and backspace on an empty box are UI behavior only.

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to Forget Password | navigation done |
| Verify | Empty callback | Verify the OTP; on success open Reset Password (not built) or return to Login | needs backend, pending screen |
| Resend Code | Empty callback | Request a new OTP | needs backend |
| Resend timer text | Static "Resend code in 04:24" | Countdown timer before resend is allowed | local UI only |

---

## Profile Setup — Personal Information

- Route: `/profile-setup` (`AppRoutes.profileSetup`)
- Code: `lib/screens/profile_setup.dart`
- Entry point: Sign Up → Sign Up.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Your Name | `LabeledTextField`, compact, text | User's name | Save to profile | needs validation, needs backend |
| Mobile Number | `LabeledTextField`, compact, numeric, digits only, max 11 | 11-digit mobile number | Save to profile | needs validation, needs backend |
| Select Group | `LabeledDropdownField<String>` | Blood group from the placeholder catalogue | Save to profile | needs backend |
| Country | `LabeledDropdownField<String>` | Country from the placeholder catalogue | Save to profile | needs backend |
| City | `LabeledDropdownField<String>` | City filtered by the selected country | Save to profile | needs backend |

The Mobile Number hint is "User name" (kept from the design). See design
inconsistencies.

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to Sign Up | navigation done |
| Next | Local validation + required dropdowns → opens Basic Information | Save the profile step, then open Basic Information | navigation done (local only), needs backend |
| Dropdown items | Select a value and update the shared provider | Persist the selection | local UI only |

---

## Basic Information (Profile Setup step 2)

- Route: `/profile-basic-info` (`AppRoutes.profileBasicInfo`)
- Code: `lib/screens/profile_basic_info.dart`
- Entry point: Personal Information → Next.

### Fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Date of Birth | `LabeledTextField`, read-only + date picker | A date in the past | Save to profile | needs validation, needs backend |
| Your age | Computed text | Whole years from the date of birth | Display only | local UI only |
| Gender | `LabeledDropdownField<String>` | Gender from the placeholder catalogue | Save to profile | needs backend |
| I Want to donate blood | `LabeledDropdownField<String>` | Yes / No | Save to profile | needs backend |
| About yourself | `LabeledTextArea`, multiline | Short free-text description | Save to profile | needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to Personal Information | navigation done |
| Skip (header) | Opens Upload Your Image | Same | navigation done |
| Next | Enabled when date of birth + gender exist → opens Upload Your Image | Save the step, then open Upload Your Image | navigation done (local only), needs backend |
| Date field | Opens the date picker | Same, then persist | local UI only |

---

## Upload Your Image (Profile Setup step 3)

- Route: `/profile-photo` (`AppRoutes.profilePhoto`)
- Code: `lib/screens/profile_photo.dart`
- Entry point: Basic Information → Next / Skip.

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to Basic Information | navigation done |
| Skip (header) | Empty callback | Open Home (not built) | pending screen |
| Dashed upload box | Empty callback | Pick an image and upload it to storage | needs backend, local UI only |
| Home | Empty callback; pale disabled style | Open Home (not built) | pending screen |

No text fields on this screen.

---

## Profile Details (User Profile)

- Route: `/profile-details` (`AppRoutes.profileDetails`)
- Code: `lib/screens/profile_details.dart`
- Entry point: Blood Donar or Search → donor card (placeholder data). The Home
  / profile tab link is not built yet.

### Tabs

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| About | Local tab state; shows details, About text and social links | Same | local UI only |
| Create Ads | Local tab state; shows the sample blood-request card | Load the user's ads | needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()` | Return to the previous screen | navigation done |
| Chat Now | Empty callback | Open a chat with this user | needs backend, pending screen |
| Call | Empty callback | Open the phone dialer / start a call | needs backend |
| Facebook | Empty callback | Open the user's Facebook profile | needs backend |
| Twitter | Empty callback | Open the user's Twitter profile | needs backend |
| Telegram | Empty callback | Open the user's Telegram profile | needs backend |
| LinkedIn | Empty callback | Open the user's LinkedIn profile | needs backend |
| Ad card | Not tappable | No action defined in the design | local UI only |

### Displayed data

| Element | Source | Later action | Status |
|---|---|---|---|
| Name | `UserProvider.user.name` with a "Not set" fallback | Real profile data | needs backend |
| Blood line | `UserProvider.user.bloodGroup` with a fallback | Real profile data | needs backend |
| Age / Gender / City / Country / Mobile / Email rows | `UserProvider.user` with "Not set" fallbacks | Real profile data | needs backend |
| About User paragraph | `UserProvider.user.about` with a fallback | Real profile data | needs backend |
| Create Ads card | Design sample: `B+`, "Emergency B+ Blood Needed", "Hospital Name", "12 Feb 2022" | Real ads list | needs backend |

---

## Blood Donar (donor list)

- Route: `/blood-donors` (`AppRoutes.bloodDonors`)
- Code: `lib/screens/blood_donor.dart`
- Entry point: none yet. The Home / search screen that should open it is not
  built; the route is registered and ready.

### Text fields

None. The screen is a read-only list in this phase.

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()`; no-op on the root route | Return to the previous screen | navigation done |
| Select place / Dhaka | Empty callback | Open a location picker and reload donors for that place | pending screen |
| Donor card | Opens Profile Details (shared placeholder profile) | Open the selected donor's profile with that donor's data | navigation done (placeholder data), needs backend |
| B+ Blood filter | Empty callback | Open a blood-group filter and apply it to the list | pending screen |

### Displayed data

| Element | Source | Later action | Status |
|---|---|---|---|
| Place | Static `Dhaka` | Selected location from the user / picker | needs backend |
| Donor name, phone, blood group | Static sample list in `BloodDonorScreen` (`DonorModel`) | Real donor list from Firebase/API | needs backend |
| B+ Blood filter label | Static `B+ Blood` | Selected blood-group filter | needs backend |

The seventh name is only `Arlene` because the design hides the surname behind
the filter chip. The eighth card is a `Donor name` placeholder because only its
top edge is visible. Both are listed as unclear in the final report.

---

## Notification

- Route: `/notification` (`AppRoutes.notification`)
- Code: `lib/screens/notification_screen.dart`
- Entry point: none yet. The Home screen that should open it is not built; the
  route is registered and ready.

### Text fields

None. The screen is a read-only list in this phase.

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()`; no-op on the root route | Return to the previous screen | navigation done |
| Blood Camp row | Empty callback | Open the blood-camp details / event screen | needs backend, pending screen |
| Blood Request row | Empty callback | Open the blood-request details screen | needs backend, pending screen |
| Facebook live row | Empty callback | Open the live stream / event screen | needs backend, pending screen |
| Message request row | Empty callback | Open the chat thread with the sender | needs backend, pending screen |
| `click here` link | Empty callback | Open the reply screen for that message | needs backend, pending screen |

### Displayed data

| Element | Source | Later action | Status |
|---|---|---|---|
| Group labels | Static `Today`, `Yesterday` | Derived from notification timestamps | needs backend |
| Icons / colors | Static built-in icon placeholders (two glyphs unclear in the design) | Real notification category artwork | needs backend |
| Titles, subtitles, times | Static OCR-confirmed design strings, typos preserved | Real notification list from Firebase/API | needs backend |

---

## Inbox

- Route: `/inbox` (`AppRoutes.inbox`)
- Code: `lib/screens/inbox_screen.dart`
- Entry point: none yet. No existing screen links here; the route is registered
  and ready. No incoming navigation was added to keep old screens unchanged.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Search name | `InboxSearchField`, text, `TextInputType.text`, `TextInputAction.search`, autofill name | Search query; filter chat list by name | Filter the chat list (local or backend) | needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()`; no-op on the root route | Return to the previous screen | navigation done |
| Chat with admin row | Empty callback | Open the chat thread with admin | needs backend, pending screen |
| Jenny Wilson row | Empty callback | Open the chat thread with Jenny Wilson | needs backend, pending screen |
| Robert Fox row | Empty callback | Open the chat thread with Robert Fox | needs backend, pending screen |
| Blue dot after Jenny Wilson | Not tappable; plain `#08A9E6` dot; meaning unclear in the design | Unknown (online dot? verified badge?) | local UI only |
| Chat avatar | Not tappable; `ProfileAvatar` placeholder | Open the contact's profile | pending screen |

### Displayed data

| Element | Source | Later action | Status |
|---|---|---|---|
| Chats | Static sample list in `InboxScreen` (3 rows) | Real conversation list from backend | needs backend |
| Name / message / timestamp | Design sample strings (`saepe eveniet ut et voluptates`, `12:42 AM`, `Yesterday`) | Real chat data | needs backend |
| Avatar | `ProfileAvatar` placeholder; design photos are missing assets | Real user photos | needs backend |

---

## Create Request

- Route: `/create-request` (`AppRoutes.createRequest`)
- Code: `lib/screens/create_request.dart`
- Entry point: none yet. The Home / request entry that should open this form is
  not built; the route is registered and ready.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| post Title | `LabeledTextField`, compact, text | Short title for the blood request | Save into the request payload | needs validation, needs backend |
| Select Group | `LabeledDropdownField<String>` | Blood group from the existing placeholder catalogue | Save the required blood group | needs validation, needs backend |
| Amount of Request Blood | `LabeledTextField`, compact, numeric | Amount of blood needed | Save into the request payload | needs validation, needs backend |
| Date | `LabeledDropdownField<String>` | Date of the request (placeholder menu item only) | Open a date picker / save the date | needs validation, needs backend, pending screen |
| Hospital Name | `LabeledTextField`, compact, text | Hospital where blood is needed (hint says `Select Date`, kept from design) | Save into the request payload | needs validation, needs backend |
| Why do you need blood? | `LabeledTextArea`, multiline | Short reason text | Save into the request payload | needs validation, needs backend |
| Contact person Name | `LabeledTextField`, compact, text, name autofill | Contact person's name | Save into the request payload | needs validation, needs backend |
| Mobile number | `LabeledTextField`, compact, phone keyboard, phone autofill | Contact mobile number | Save into the request payload | needs validation, needs backend |
| Country | `LabeledDropdownField<String>` | Country from the existing placeholder catalogue | Save into the request payload | needs backend |
| City | `LabeledDropdownField<String>` | City from the existing placeholder catalogue (first country's list) | Save into the request payload | needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| Back arrow | `maybePop()`; no-op on the root route | Return to the previous screen | navigation done |
| Dropdown items | Placeholder menus open; `onChanged` is empty | Persist the chosen option; later use real lists | needs backend |
| Get Started | Empty callback | Validate the form, submit the request, then open the confirmation / Home screen | needs validation, needs backend, pending screen |

---

## Search

- Route: `/search` (`AppRoutes.search`)
- Code: `lib/screens/search_screen.dart`
- Entry point: none yet. The app's Home entry that should open Search is not
  built; the route is registered and ready.

### Text fields

| Field | Widget / type | Expected content | Later action | Status |
|---|---|---|---|---|
| Search Blood | `InboxSearchField`, text, `TextInputAction.search`, name autofill | Search term for blood / donors / requests | Filter the local lists or query the backend | needs backend |

### Buttons / tappables

| Element | Current behavior | Later action | Status |
|---|---|---|---|
| A+, B+, AB+, O+, A-, B-, AB-, O- chips | Empty callback | Filter results by the selected blood group | needs backend, pending screen |
| `#Baby`, `#01dman`, `#Urgents` tags | Empty callback | Open/filter by the selected tag | needs backend, pending screen |
| Emergency B+ Blood Need for oldman card | Empty callback | Open that blood-request detail | needs backend, pending screen |
| Blood Needed for oldman (B+) card | Empty callback | Open that blood-request detail | needs backend, pending screen |
| Cameron Williamson donor card | Opens Profile Details (placeholder donor data) | Open the selected donor's real profile | navigation done (placeholder data), needs backend |
| Home tab | Empty callback | Open Home | pending screen |
| Search tab | Empty callback (current screen) | Stay on / reset to Search | local UI only |
| More tab | Empty callback | Open More | pending screen |

### Displayed data

| Element | Source | Later action | Status |
|---|---|---|---|
| Blood groups / tags | Static design strings (tag `#01dman` is OCR-uncertain) | Real filter/tag catalogue | needs backend |
| Request cards | Static design samples | Real request list from backend | needs backend |
| Donor row | Static `DonorModel` (`Cameron Williamson`, `+8801818121212`, `B+`) | Real donor data | needs backend |

---

## Pending connections (no destination screen exists yet)

| From | Element | Expected destination |
|---|---|---|
| Login | Login button | Home (after successful sign-in) |
| Verification Code | Verify | Reset Password, or Login after reset |
| Upload Your Image | Skip | Home |
| Upload Your Image | Home | Home |
| Blood Donar | (incoming) | Home / search must open the donor list |
| Blood Donar | Select place | Location picker |
| Blood Donar | B+ Blood filter | Blood-group filter sheet / screen |
| Profile Details | (incoming) | Home / profile tab must open Profile Details |
| Profile Details | Chat Now | Chat screen |
| Notification | (incoming) | Home must open the notification list |
| Notification | Blood Camp row | Blood-camp details |
| Notification | Blood Request row | Blood-request details |
| Notification | Facebook live row | Live stream / event details |
| Notification | Message request row | Chat thread |
| Notification | `click here` | Message reply screen |
| Inbox | (incoming) | Home / chat hub must open the inbox |
| Inbox | Chat with admin row | Chat thread (admin) |
| Inbox | Jenny Wilson row | Chat thread (Jenny Wilson) |
| Inbox | Robert Fox row | Chat thread (Robert Fox) |
| Inbox | Chat avatar | Contact profile |
| Create Request | (incoming) | Home / request entry must open the form |
| Create Request | Date picker | Date-picker screen / dialog |
| Create Request | Get Started | Confirmation / Home after submitting the request |
| Search | (incoming) | Home must open Search |
| Search | Blood-group chips | Blood-group filter / results screen |
| Search | Tag pills | Tag results screen |
| Search | Request cards | Blood-request detail screen |
| Search | Home tab | Home |
| Search | More tab | More |


## Existing notes from the remote branch

# Screen actions map

Input for the later backend/Firebase wiring task. Intent only — nothing here is wired except navigation.

Status legend:
- **navigation done** — route is connected and working.
- **needs backend** — callback is intentionally empty until Firebase/API exists.
- **needs validation** — must validate before the backend call.

---

## 1. Splash
Code: `lib/screens/splash_screen.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Auto-advance timer | timer | After 3 s go to Welcome. | navigation done |
| Session check | — | If a user is already signed in, skip Welcome/Login and open the authenticated area. | navigation done (local `AuthSession`) |

No fields. No buttons.

---

## 2. Welcome / Onboarding
Code: `lib/screens/welcome_screen.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Page carousel | horizontal pages | 3 onboarding pages (Donate Blood / Save Lifes / Get Connect Community). | navigation done (page swipe) |
| Skip | text button | Go to Login. | navigation done |
| Next | button | Next page. | navigation done |
| Get Started | button (last page) | Go to Login. | navigation done |
| Page indicator dots | indicator | Reflect current page. | navigation done (visual only) |

No fields.

---

## 3. Login
Code: `lib/screens/login_screen.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Mobile field | numeric text field, max 11 digits | Registered mobile number. | needs validation + needs backend |
| Password field | obscured text field | Account password. | needs validation + needs backend |
| Forgot Password? | text button | Open Forget Password. | navigation done |
| Login | primary button | Validate mobile + password, open a local session, then go to Inbox with the back stack cleared. | local session done; real backend still needed |
| Facebook social button | tappable | Facebook sign-in. | needs backend |
| Google social button | tappable | Google sign-in. | needs backend |
| Signup link | text link | Open Sign Up. | navigation done |
| Back arrow | icon button | Pop the current route. | navigation done |

Existing local validation lives in `AuthFormController` / `AppValidators`; keep it and add server-side errors later.

---

## 4. Sign Up
Code: `lib/screens/sign_up.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Name field | text field | User's display name; saved to the profile. | needs validation + needs backend |
| Mobile Number field | numeric text field, max 11 digits | Account identifier. | needs validation + needs backend |
| Password field | obscured text field | Account password. | needs validation + needs backend |
| Sign Up | primary button | Validate name + mobile + password, open a local session, then go to Inbox with the back stack cleared. | local session done; real backend still needed |
| Facebook social button | tappable | Facebook sign-up. | needs backend |
| Google social button | tappable | Google sign-up. | needs backend |
| Login link | text link | Pop back to Login. | navigation done |
| Back arrow | icon button | Pop the current route. | navigation done |

Existing local validation lives in `AuthFormController` / `AppValidators`.

---

## 5. Forget Password
Code: `lib/screens/forget_password.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Mobile Number field | numeric text field, max 11 digits | Mobile number of the account to recover. | needs validation + needs backend |
| Send | primary button | Validate the number, request an OTP, then open Verification Code with the number. | navigation done; OTP request needs backend |
| Back arrow | icon button | Pop back to Login. | navigation done |

---

## 6. Verification Code
Code: `lib/screens/verification_code.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| OTP boxes (5) | numeric single-digit fields | 5-digit code sent to the phone number. | needs validation + needs backend |
| Resend code in 04:24 | static text | Countdown until resend is allowed. | needs backend/timer logic |
| Resend Code | text link | Request a new OTP. | needs backend |
| Verify | primary button | Verify the code, then continue to reset password / authenticated area. | needs backend (button callback is empty) |
| Back arrow | icon button | Pop back to Forget Password. | navigation done |

`phoneNumber` is passed through the route arguments from Forget Password.

---

## 7. Inbox
Code: `lib/screens/inbox_screen.dart`

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back arrow | icon button | Pop the current route. | navigation done |
| Search name | text field | Filter the conversation list by name. | needs backend (or local filtering later) |
| Chat with admin row | tappable list row | Open the admin chat thread. | navigation done; thread data still needs backend |
| Jenny Wilson row | tappable list row | Open the Jenny Wilson chat thread; clear the unread badge. | navigation done; unread state still needs backend |
| Robert Fox row | tappable list row | Open the Robert Fox chat thread. | navigation done; thread data still needs backend |
| Unread badge `1` | visual indicator | Comes from the unread count; cleared when the thread is opened. | needs backend |
| Times / message previews | text | Come from the conversation data. | needs backend |

The three rows and their data are currently hard-coded UI placeholders.

---

## 8. Work as volunteer
Code: `lib/screens/work_as_volunteer_screen.dart`
Route: `AppRoutes.workAsVolunteer` (`/work-as-volunteer`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toWorkAsVolunteer(context)` pushes it on top of the caller.

No text fields. The hero copy and the three volunteer rows are static UI.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop the current route. | navigation done |
| Join Now | primary-styled button | Submit a volunteer application, then show confirmation (no confirmation screen exists yet). | needs backend (callback empty) |
| Guy Hawkins row | static card | Shows volunteer name/role; photos are placeholders. No tap action visible in the design. | visual only |
| Kristin Watson row | static card | Shows volunteer name/role; photo placeholder. No tap action visible in the design. | visual only |
| Albert Flores row | static card | Shows volunteer name/role; photo placeholder. No tap action visible in the design. | visual only |
| Exported team illustration | image | Decorative asset in the red hero card; no action. | visual only |

Entry point: no existing screen has a menu/button that should open this screen, so no source screen was edited. When such a screen exists, call `AppRouter.toWorkAsVolunteer(context)`.

---

## 9. Chat
Code: `lib/screens/chat_screen.dart`
Route: `AppRoutes.chat` (`/chat`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toChat(context)`.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop back to the caller (Inbox). | navigation done |
| Contact title | text | Static contact name from the design. | visual only |
| Message bubbles | static text | Hard-coded design copy; real thread data needs backend. | needs backend |
| Message field | text field | Compose a reply. | needs backend (send callback empty) |
| Send button | icon button | Send the typed message. | needs backend (callback empty) |

Entry point: all three Inbox rows now call `AppRouter.toChat(context)`.

---

## 10. Tags
Code: `lib/screens/tags_screen.dart`
Route: `AppRoutes.tags` (`/tags`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toTags(context)`.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop the current route. | navigation done |
| Tag cards | static cards | Show tag name and request count. No tap affordance is visible in the design. | visual only |

Entry point: no existing screen links to this screen yet.

---

## 11. Tag
Code: `lib/screens/tag_detail_screen.dart`
Route: `AppRoutes.tagDetail` (`/tag-detail`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toTagDetail(context)`.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop the current route. | navigation done |
| Detail cards | static cards | Show request title, hospital and date. No tap affordance is visible. | visual only |

Entry point: no existing screen links to this screen yet.

---

## 12. FAQ
Code: `lib/screens/faq_screen.dart`
Route: `AppRoutes.faq` (`/faq`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toFaq(context)`.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop the current route. | navigation done |
| FAQ entries | static text | Hard-coded design copy; no expand/collapse affordance is visible. | visual only |

Entry point: no existing screen links to this screen yet.

---

## 13. Blog
Code: `lib/screens/blog_screen.dart`
Route: `AppRoutes.blog` (`/blog`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toBlog(context)`.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop the current route. | navigation done |
| Search field | text field | Search blog topics. | needs backend/local filtering (callback empty) |
| Featured card | static card | Hard-coded title/date over an image placeholder. | visual only |
| Article rows | static cards | Hard-coded titles/dates over image placeholders; no tap affordance is visible. | visual only |

Entry point: no existing screen links to this screen yet.

---

## 14. Settings
Code: `lib/screens/settings_screen.dart`
Route: `AppRoutes.settings` (`/settings`), built by `AppRouter.onGenerateRoute`; helper `AppRouter.toSettings(context)`.

| Element | Type | Expected content / intent | Status |
| --- | --- | --- | --- |
| Back chevron | icon button | Pop the current route. | navigation done |
| Language row | 48 px row | Open language settings (screen not supplied). | needs destination screen (callback empty) |
| Country row | 48 px row | Open country settings (screen not supplied). | needs destination screen (callback empty) |
| Mood row | 48 px row | Open mood settings (screen not supplied). | needs destination screen (callback empty) |
| notification Received row | 48 px row | Open notification settings (screen not supplied). | needs destination screen (callback empty) |
| Privacy Policy row | 48 px row | Open privacy policy (screen not supplied). | needs destination screen (callback empty) |
| Rate US row | 48 px row | Open rating flow (screen not supplied). | needs destination screen (callback empty) |
| Share App row | 48 px row | Open share flow (not in this UI-only stage). | needs backend (callback empty) |
| Delete Account row | 48 px row | Open account deletion (screen not supplied). | needs backend (callback empty) |
| Logout row | 48 px row | End the local session (backend auth later). | needs backend (callback empty) |

Entry point: no existing screen links to this screen yet.

