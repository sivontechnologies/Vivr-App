class AppConstants {
  // App info
  static const String appName = 'Vivr';
  static const String tagline = 'Beyond the swipe.';
  static const String subTagline = 'Live the vibe. 100% selfie-verified connections.';
  static const String sivonCredit = 'A Product of Sivon Technologies';

  // Supabase — replace with your actual keys
  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

  // Assets
  static const String logoPath = 'assets/images/logo.png';
  static const String faviconPath = 'assets/images/favicon.png';

  // Durations
  static const int splashDuration = 1800;       // ms
  static const int logoFadeInDuration = 800;    // ms
  static const int authSlideUpDuration = 500;   // ms
  static const int shimmerDuration = 4000;      // ms

  // Phone auth
  static const String defaultCountryCode = '+91';
  static const String defaultCountryIso = 'IN';
  static const int otpLength = 6;
  static const int otpTimeoutSeconds = 60;

  // Legal
  static const String termsUrl = 'https://vivr.in/terms';
  static const String privacyUrl = 'https://vivr.in/privacy';
}
