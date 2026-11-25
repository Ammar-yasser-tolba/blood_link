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

