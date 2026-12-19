/// ⚠️ THE TESTER SWITCH ⚠️
///
/// true  = closed-testing edition: every tester gets Pro free, and sees a
///         one-time "thank you" surprise.
/// false = normal edition: Pro is paid through Google Play.
///
/// MUST be set to false before sending the app to PRODUCTION, or everyone
/// gets Pro for free. The GitHub release notes shout a warning while this
/// is true, so it's hard to miss.
const kTesterEdition = false;
