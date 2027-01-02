/// The privacy policy, shown inside the app (works offline). Google Play
/// wants it here as well as on the store listing.
///
/// The public web page must say the same thing. If the app ever starts
/// sending or collecting anything, change both BEFORE releasing it.
const privacyUpdated = '3 January 2027';

const privacySummary =
    'OptiRender makes your videos on your phone. We don\'t collect your personal data, and we have no server '
    'that receives your songs, pictures or videos.';

/// (heading, text)
const privacySections = [
  (
    'Who we are',
    'OptiRender is made by Optimist Creative Studio (SSM 202503224923 / 003764406-D), '
        '177 Jalan Che Mahmud, Kampung Kepayang, Sungai Raia, 31300 Ipoh, Perak, Malaysia. '
        'Contact: alif@optimistcreative.studio',
  ),
  (
    'Your songs, pictures, videos and lyrics',
    'The app opens only the files you pick, and uses them only to make your video. This happens on your phone. '
        'Finished videos stay in the app\'s own storage (My videos) until you delete them. Uninstalling the app deletes '
        'that storage, but not copies you saved to your Gallery or shared.',
  ),
  (
    'What we collect',
    'We count how many times each step in the app is used, such as the app being opened, a video '
        'finishing or failing, or the Pro screen being opened. Each count is only the name of the step '
        'and the word "android". It has no name, email, phone ID or user ID, and nothing about your song, '
        'pictures or lyrics.\n\n'
        'We keep only daily totals, so we can\'t tell who did what. We use them to find and fix the places '
        'where people get stuck. There is no account to create, and the app has no ads.',
  ),
  (
    'What stays on your phone',
    'The app remembers small settings: your style choices, how many free videos you have used, and whether you have '
        'Pro. If backup is switched on in your phone, Android may include these settings in your own Google backup. '
        'Your songs, pictures and videos are left out of that backup. We can\'t see it.',
  ),
  (
    'When the app uses the internet',
    '1. Lyric timing. The first time you use AI lyric sync, the app downloads a speech model (about 75 MB) from '
        'Hugging Face. As with any download, Hugging Face can see your IP address. Your song and lyrics are not sent: '
        'the AI runs on your phone.\n\n'
        '2. OptiRender Pro. Google Play shows the prices, takes the payment and tells the app whether you have a '
        'subscription or lifetime Pro. We never see your card details. Google gives us order records, such as the order number, '
        'plan, price and country, so we can manage subscriptions and refunds.\n\n'
        '3. Counting steps. The counts described under "What we collect" are sent over a secure '
        'connection to our own server, which runs on Cloudflare. As with any internet connection, '
        'Cloudflare handles your IP address to receive the count and to block floods of fake ones. We '
        'don\'t store it.',
  ),
  (
    'Sharing your video',
    'A video leaves your phone only when you share it. It goes to the app you choose, such as YouTube, and that '
        'app\'s own privacy policy then applies.',
  ),
  (
    'Permissions',
    'Notifications: to show progress and tell you when a video is ready.\n'
        'Running in the background: to finish a video while you use other apps.\n'
        'Storage (Android 10 and older only): to save videos to your Gallery.\n\n'
        'The app does not ask for your camera, microphone, contacts or location.',
  ),
  (
    'If you email us',
    'We receive your email address and whatever you write or attach, and use them only to help you. Ask us any '
        'time and we will delete your messages.',
  ),
  (
    'Children',
    'OptiRender is not made for children under 13, and we don\'t knowingly collect data from them.',
  ),
  (
    'Your choices',
    'You can clear everything the app has stored in your phone\'s Settings, or by uninstalling it. You can manage or '
        'cancel Pro in Google Play. For anything else about your data, including a request to see or delete it, '
        'email us.',
  ),
  (
    'Changes',
    'If this policy changes, we will update it here and on our web page, with a new date at the top.',
  ),
];
