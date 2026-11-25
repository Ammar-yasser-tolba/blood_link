/// Named routes used by the app.
class AppRoutes {
  AppRoutes._();

  // Onboarding / auth
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signUp = '/sign-up';
  static const String forgetPassword = '/forget-password';

  /// Alias kept for the content-flow navigation helpers.
  static const String forgotPassword = forgetPassword;
  static const String verificationCode = '/verification-code';

  // Profile setup and user profile
  static const String profileSetup = '/profile-setup';
  static const String profileBasicInfo = '/profile-basic-info';
  static const String profilePhoto = '/profile-photo';
  static const String profileDetails = '/profile-details';

  // Donor, request and feed screens
  static const String bloodDonors = '/blood-donors';
  static const String createRequest = '/create-request';
  static const String search = '/search';

  // Messaging / notifications
  static const String inbox = '/inbox';
  static const String notification = '/notification';
  static const String chat = '/chat';

  // Content screens
  static const String workAsVolunteer = '/work-as-volunteer';
  static const String tags = '/tags';
  static const String tagDetail = '/tag-detail';
  static const String faq = '/faq';
  static const String blog = '/blog';
  static const String settings = '/settings';
  static const String allScreensFlow = '/all-screens';
}
