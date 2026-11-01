# Screen actions map

Input for the later Firebase wiring task. Intent only; no backend is added in this phase.

Status legend:
- **navigation done** — wired in Phase 2.
- **needs backend** — callback intentionally empty; later task supplies auth/data/API work.
- **needs validation** — later task may add field-level validation beyond the existing UI behavior.
- **waiting for screen** — destination does not exist yet; callback intentionally empty.

## Login (`lib/screens/login_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Mobile | Text field | digits, numeric keypad | sign-in identifier; send to auth provider | needs backend / needs validation |
| Password | Text field | obscured text | sign-in secret | needs backend / needs validation |
| Login | Button | — | sign in with mobile + password, then replace stack with Home (currently only local validation navigates) | needs backend |
| Forgot Password? | Link | — | open Verification Code flow | navigation done |
| OR Login with Facebook / Google | Social buttons | — | third-party sign-in | needs backend |
| Signup | Bottom link | — | open Sign Up | navigation done |
| Back arrow | Icon button | — | pop to previous screen | navigation done |

## Sign Up (`lib/screens/sign_up.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Name | Text field | full name | saved to new user profile | needs backend / needs validation |
| Mobile Number | Text field | digits | account identifier / OTP target | needs backend / needs validation |
| Password | Text field | obscured text | account secret | needs backend / needs validation |
| Sign Up | Button | — | create account then open Profile Setup step 1 (currently only local validation navigates) | needs backend |
| OR login with Facebook / Google | Social buttons | — | third-party sign-up | needs backend |
| Login | Bottom link | — | pop back to Login | navigation done |
| Back arrow | Icon button | — | pop to previous screen | navigation done |

## Forget Password (`lib/screens/forget_password.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Mobile Number | Text field | digits | account to send OTP to | needs backend / needs validation |
| Send | Button | — | request OTP, pass phone number to Verification Code | navigation done (OTP request itself needs backend) |
| Back arrow | Icon button | — | pop back to Login | navigation done |

## Verification Code (`lib/screens/verification_code.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| 5 OTP boxes | Text fields | 5 digits | submitted with phone number to verify/reset password | needs backend / needs validation |
| Resend code in 04:24 | Static text | — | live countdown once OTP service exists | needs backend |
| Resend Code | Link | — | request a new OTP | needs backend |
| Verify | Button | — | verify OTP then continue to password reset/Login | needs backend |
| Back arrow | Icon button | — | pop back to Forget Password | navigation done |

## Home (`lib/screens/home/home_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Search field | Text field | query text | search donors/posts; no Search screen exists yet | waiting for screen |
| Messages icon | Icon button | — | open messages inbox; no screen exists yet | waiting for screen |
| Notifications icon | Icon button | — | open notifications; no screen exists yet | waiting for screen |
| Profile avatar | Icon button | — | open Profile Setup step 1 | navigation done |
| Promo banner | Tappable card | — | open promotion detail; no screen exists yet | waiting for screen |
| Blood Donor / Blood Recepent / Create Post / Activity cards | Tappable cards | — | open matching activity flow; no screens exist yet | waiting for screen |
| Blood group chips (8) | Tappable chips | A+, A-, B+, B-, AB+, AB-, O+, O- | filter/search by group; no screen exists yet | waiting for screen |
| Recently Viewed cards (2) | Tappable cards | post title/hospital/date | open post detail; no screen exists yet | waiting for screen |
| Our Contribution tiles (6) | Static tiles | counts/labels | load live contribution counts | needs backend |
| Recent Post cards (3) | Tappable cards | article title/image | open article; no screen exists yet | waiting for screen |
| Bottom nav Home | Tab | — | stay/return to Home | navigation done |
| Bottom nav Search | Tab | — | open dedicated Search screen; none exists | waiting for screen |
| Bottom nav More | Tab | — | open Donate Us (chosen destination; see report note) | navigation done |

## Profile Setup step 1 (`lib/screens/profile_setup/profile_setup_step1_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Your Name | Text field | user name | saved to `UserProvider` now; persist to account later | needs backend / needs validation |
| Mobile Number | Text field | digits | saved to `UserProvider` now; persist/verify later | needs backend / needs validation |
| Select Group | Dropdown | blood group | saved to profile | needs backend |
| Country | Dropdown | placeholder list item | saved to profile | needs backend |
| City | Dropdown | placeholder list item | saved to profile | needs backend |
| Next | Button | — | open Profile Setup step 2 when form is complete | navigation done |
| Back arrow | Icon button | — | pop to previous screen | navigation done |

## Profile Setup step 2 (`lib/screens/profile_setup/profile_setup_step2_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Date of Birth | Picker field | selected date, formatted | saved to `UserProvider`; persist later | needs backend |
| Gender | Dropdown | placeholder list item | saved to profile | needs backend |
| I Want to donate blood | Dropdown | Yes / No | saved to profile | needs backend |
| About yourself | Multiline text field | free text | saved to profile | needs backend |
| Next | Button | — | open Profile Setup step 3 when basic info is complete | navigation done |
| Skip | Link | — | open Profile Setup step 3 | navigation done |
| Back arrow | Icon button | — | pop to previous screen | navigation done |

## Profile Setup step 3 (`lib/screens/profile_setup/profile_setup_step3_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Upload your profile photo | Dashed tappable box | image file | pick and upload image; no picker dependency added | needs backend |
| Home | Button | — | clear setup stack and open Home | navigation done |
| Skip | Link | — | clear setup stack and open Home | navigation done |
| Back arrow | Icon button | — | pop to previous screen | navigation done |

## Donate Us (`lib/screens/donate_us_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Back arrow | Icon button | — | pop back to Home | navigation done |
| Email row (`Info@mail.com`) | Tappable row | email address | open mail client (`mailto:`) once URL handling is available | waiting for plugin / backend |
| Phone row (`+88123456789`) | Tappable row | phone number | open dialer (`tel:`) once URL handling is available | waiting for plugin / backend |
| Ronald Richards card | Tappable card | name + `Call : +88123 456 79` | open donor detail or dialer; no donor screen exists | needs backend / waiting for screen |
| Theresa Webb card | Tappable card | name + phone | same as above | needs backend / waiting for screen |
| Kathryn Murphy card | Tappable card | name + phone | same as above | needs backend / waiting for screen |
| Marvin McKinney card | Tappable card | name + phone | same as above | needs backend / waiting for screen |

## Country (`lib/screens/country_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Search field | Text field | country query | filter the four country options; no field controller exists yet | needs validation |
| United States / Bangladesh / India / Canada | Radio rows | one selection | persist selected country to the caller/profile | needs backend |
| Back arrow | Icon button | — | pop to previous screen | navigation done |
| Next | Button | — | return to the previous screen with the chosen country (no shared selection state in this phase) | navigation done |

## Delete Account (`lib/screens/delete_account_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Back arrow | Icon button | — | pop to previous screen | navigation done |
| Language row | Tappable row | — | open language settings; no screen exists | waiting for screen |
| Country row | Tappable row | — | open Country selection | navigation done |
| Mood row / trailing switch | Tappable row | placeholder control | save mood preference | needs backend |
| Share App row | Tappable row | — | share link once platform channel exists | waiting for plugin / backend |
| Delete Account row | Tappable row | — | open this confirmation (already visible in design) | navigation done |
| Logout row | Tappable row | — | open Logout confirmation | navigation done |
| Yes (outlined) | Dialog button | — | delete the account via auth backend, then return to Login | needs backend |
| No (solid red) | Dialog button | — | dismiss confirmation / pop to previous screen | navigation done |

## Logout (`lib/screens/logout_screen.dart`)

| Element | Type | Expected content | What it will need later | Status |
| --- | --- | --- | --- | --- |
| Back arrow | Icon button | — | pop to previous screen | navigation done |
| Language row | Tappable row | — | open language settings; no screen exists | waiting for screen |
| Country row | Tappable row | — | open Country selection | navigation done |
| Mood row / trailing switch | Tappable row | placeholder control | save mood preference | needs backend |
| Share App row | Tappable row | — | share link once platform channel exists | waiting for plugin / backend |
| Delete Account row | Tappable row | — | open Delete Account confirmation | navigation done |
| Logout row | Tappable row | — | open this confirmation (already visible in design) | navigation done |
| Cancel (outlined) | Dialog button | — | dismiss confirmation / pop to previous screen | navigation done |
| Logout (solid red) | Dialog button | — | clear session then return to Login | needs backend |

Note: neither design shows an entry point into the Settings page itself; both screens are reachable by their named routes (`/delete-account`, `/logout`) and their internal actions are wired. No new UI entry point was invented.
