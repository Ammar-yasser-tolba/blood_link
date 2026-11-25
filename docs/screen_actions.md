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

