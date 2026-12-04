/// Splash, sign-in and pairing strings.
abstract final class AuthStrings {
  static const signInSubtitle = 'Sign in to monitor and control your board';
  static const email = 'Email';
  static const password = 'Password';
  static const showPassword = 'Show password';
  static const hidePassword = 'Hide password';
  static const signIn = 'Sign in';
  static const createAccount = 'Create account';
  static const confirmPassword = 'Confirm password';
  static const forgotPassword = 'Forgot password?';
  static const resetPasswordTitle = 'Reset password';
  static const resetPasswordSubtitle =
      'Enter your account email and we will send a password reset link.';
  static const sendResetLink = 'Send reset link';
  static const resetLinkSent =
      'If an account exists for that email, a reset link has been sent.';
  static const emailEmpty = 'Enter your email.';
  static const emailInvalid = 'Enter a valid email.';
  static const passwordEmpty = 'Enter your password.';
  static const passwordTooShort = 'Password must be at least 8 characters.';
  static const passwordMismatch = 'Passwords do not match.';
  static const wrongCredentials = 'Email or password is incorrect.';
  static const sessionEnded = 'Your session has ended. Please sign in again.';
  static const demoHint = 'Demo: any email, password demo1234';

  static const pairTitle = 'Pair your board';
  static const pairBody =
      "Enter the pairing code shown during the board's Wi-Fi set-up.";
  static const pairingCode = 'Pairing code';
  static const pairButton = 'Pair board';
  static const wifiHelpLink = 'Need help connecting the board to Wi-Fi?';
  static const codeShape = 'The code must be 6 to 12 letters or digits.';
  static const codeUnknown = 'That code was not recognised.';
  static const pairDemoHint = 'Demo: any 6 to 12 letters or digits';

  static const notifyTitle = 'Get outage alerts';
  static const notifyBody =
      'Allow notifications so you are told when mains power is lost or '
      'restored.';
  static const notifyAllow = 'Allow';
  static const notifyNotNow = 'Not now';

  static const tagline = 'Four-socket energy monitor and relay control';
  static const ownerAccount = 'Owner account';
  static const securityNote = 'Encrypted TLS session · Owner access only';
  static const pairStepLabel = 'Hardware setup';
  static const pairCodeFormatHint = '6–12 letters or digits from board setup';
  static const wifiHelpSubtitle = 'Step-by-step board connection guide';

  static const setupTitle = 'Preparing your board';
  static const setupSubtitle =
      'Verifying live connection and confirmed socket states';
  static const setupStepLink = 'Linking extension board';
  static const setupStepSockets = 'Syncing sockets 1 to 4';
  static const setupStepMains = 'Reading live mains supply';
  static const setupReady = 'Board ready';
}
