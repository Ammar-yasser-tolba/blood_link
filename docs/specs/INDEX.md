# Screens index

| Screen | One line | Code file |
| --- | --- | --- |
| Login | Welcome title, Mobile + Password, Login, OR social row, Signup link. | `lib/screens/login_screen.dart` |
| Sign Up | Create an account, Name + Mobile + Password, Sign Up, OR social row, Login link. | `lib/screens/sign_up.dart` |
| Forget Password | Mobile field, Send button pinned bottom, opens Verification Code. | `lib/screens/forget_password.dart` |
| Verification Code | OTP 5 boxes, resend timer text, Resend Code link, Verify button. | `lib/screens/verification_code.dart` |
| Home | Header with avatar/search, promo banner, Activity As grid, blood groups, recently viewed, contribution tiles, recent posts, bottom nav. | `lib/screens/home/home_screen.dart` |
| Profile Setup 1 | Name, mobile, blood group, country, city; Next enabled when complete. | `lib/screens/profile_setup/profile_setup_step1_screen.dart` |
| Profile Setup 2 | Date of birth picker + age, gender, donate preference, about; optional with Skip. | `lib/screens/profile_setup/profile_setup_step2_screen.dart` |
| Profile Setup 3 | Avatar upload dashed box placeholder; Home button. | `lib/screens/profile_setup/profile_setup_step3_screen.dart` |
| Donate Us | Red donation info card with blood-drop art, contact lines, and four donor cards. | `lib/screens/donate_us_screen.dart` |
| Country | Centred title, search field, four radio country options, pinned red Next button. | `lib/screens/country_screen.dart` |
| Delete Account | Dimmed Settings list behind a white confirmation dialog with Yes/No buttons. | `lib/screens/delete_account_screen.dart` |
| Logout | Dimmed Settings list behind a white confirmation dialog with Cancel/Logout buttons. | `lib/screens/logout_screen.dart` |

Note: individual spec files for the first eight screens were not written because their design images were not available in the repository during earlier sessions. The Donate Us spec is `docs/specs/donate_us.md`; the Country spec is `docs/specs/country.md`.
