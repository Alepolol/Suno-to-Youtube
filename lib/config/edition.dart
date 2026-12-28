/// ⚠️ THE TESTER SWITCH ⚠️
///
/// true  = closed-testing edition: everyone who opens it gets Pro free for
///         life (it stays after they update to the paid edition), and sees
///         a one-time "thank you" surprise. Keep it true for every build on
///         the closed track, so people who join late get Pro too.
/// false = normal edition: Pro is paid through Google Play.
///
/// MUST be set to false before sending the app to PRODUCTION, or everyone
/// gets Pro for free. The GitHub release notes shout a warning while this
/// is true, so it's hard to miss.
const kTesterEdition = false;
