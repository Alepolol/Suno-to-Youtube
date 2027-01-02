// OptiRender web's privacy policy and terms. Written in plain words, like
// the Android app's policy (store/privacy-policy.html). Alif reviews any
// change here before it goes live: these speak for his business.
export const LEGAL_UPDATED = '3 January 2027';

// True until Alif has read and approved them: the pages exist but are
// hidden from Google and not linked from the site yet.
export const DRAFT = false; // approved by Alif on 1 Jan 2027

const WHO = 'OptiRender is made by Optimist Creative Studio (SSM 202503224923 / 003764406-D), 177 Jalan Che Mahmud, Kampung Kepayang, Sungai Raia, 31300 Ipoh, Perak, Malaysia. Contact: alif@optimistcreative.studio';

export const LEGAL = [
  {
    slug: 'privacy',
    title: 'Privacy policy',
    description: 'How OptiRender on the web handles your data: your songs and pictures never leave your device.',
    summary: 'OptiRender makes your video inside your own browser. Your songs, pictures, lyrics and videos are never uploaded. If you buy Pro, we keep your email and your subscription details, and a payment company (Stripe) handles the payment. We count how often each step is used, without knowing who used it.',
    sections: [
      ['Who we are', [WHO]],
      ['Your songs, pictures, lyrics and videos', [
        'The site opens only the files you pick, and uses them only to make your video, inside your browser on your device. They are not sent to us or anyone else.',
        'While you pay for Pro, your song, pictures and choices are kept in your browser\'s own storage, so they are still there when you come back from the payment page. They are removed as soon as they are put back.',
      ]],
      ['What stays in your browser', [
        'Your Pro key, how many free videos you have made today, and your style choices are kept in your browser. Clearing your browser\'s site data removes them.',
      ]],
      ['If you buy Pro', [
        'We keep: your email address (for your receipt, and to find your subscription if you lose your Pro key), your plan, your Pro key, when your Pro time ends, whether renewal is on, and the payment and customer numbers the payment company gives us.',
        'Payments are handled by Stripe. You type your card details on Stripe\'s own page, not ours. We never see or keep your card number. Stripe\'s own privacy policy applies to what you give them. Some earlier payments were handled by CHIP (Chip In Asia), in the same way.',
        'Your email is sent to the payment company for your payment and receipt.',
        'We keep subscription records while your subscription is active, and afterwards as long as we need them for accounting, tax and refunds.',
      ]],
      ['Hosting', [
        'The site runs on Cloudflare. Like any website host, Cloudflare handles your IP address and basic details of each request to deliver the page and keep it safe. Subscription records are stored in a Cloudflare database.',
        'The Get it on Google Play badge is loaded from Google, so Google can see your IP address when the page shows it.',
      ]],
      ['How we count visits and steps', [
        'We count how many times each step is used, such as the page being opened, a video finishing or failing, or the Pro screen being opened. Each count is only the name of the step and the word "web". We keep only daily totals, with no name, email, ID or IP address, and nothing about your song, pictures or lyrics. To block floods of fake counts, Cloudflare checks your IP address for a moment. We don\'t store it.',
        'We also use Cloudflare Web Analytics to see totals such as how many visits a page gets, from which countries, which sites people come from, and which browsers they use. It doesn\'t use cookies.',
      ]],
      ['What we don\'t do', [
        'No ads, no following you across other sites, and no selling or sharing your data for marketing.',
      ]],
      ['If you email us', [
        'We receive your email address and whatever you write or attach, and use them only to help you. Ask us any time and we will delete your messages.',
      ]],
      ['Children', [
        'OptiRender is not made for children under 13, and we don\'t knowingly collect data from them.',
      ]],
      ['Your choices', [
        'You can stop Pro renewing any time: tap the i button at the top of the site, then Stop renewing. To see, correct or delete the data we hold about you, email us.',
      ]],
      ['Changes', [
        'If this policy changes, we will update it here with a new date at the top.',
      ]],
    ],
  },
  {
    slug: 'terms',
    title: 'Terms of service',
    description: 'The terms for using OptiRender on the web and for OptiRender Pro.',
    summary: 'OptiRender turns your song and cover into a video in your browser. These terms cover using the site and buying Pro.',
    sections: [
      ['Who we are', [WHO]],
      ['Using OptiRender', [
        'OptiRender is free to use, with up to 3 free videos a day. The video is made on your own device, so how fast it is depends on your device and browser.',
        'You must have the right to use the songs, pictures and lyrics you put into your videos. If you made your song with an AI service such as Suno, follow that service\'s own rules on how you may use it. You are responsible for the videos you make and where you post them.',
        'Don\'t use OptiRender to break the law or to harm the site, for example by trying to get Pro without paying.',
      ]],
      ['OptiRender Pro', [
        'Pro costs RM5.49 for 31 days (monthly), RM53.99 for 366 days (yearly), or RM99.90 paid once for lifetime Pro. The price is shown before you pay.',
        'Monthly and yearly Pro are paid by card and renew by themselves every 31 or 366 days, at the price you signed up for, until you stop them. Plans bought before 3 January 2027 were single payments and don\'t renew.',
        'Lifetime Pro is a single payment, by card or online banking (FPX) where the payment page offers it. It never renews, never charges you again and has no end date. It lasts for as long as OptiRender Pro is offered on the web.',
        'You can stop renewing any time: tap the i button at the top of the site, then Stop renewing. Pro stays on until the end of the time you have paid for.',
        'If a renewal payment fails, the payment provider may retry. Pro access ends when the last paid period expires if payment is not received.',
        'Your Pro key is your proof of Pro. Keep it safe and don\'t share it. If you lose it, email us from the address you paid with.',
        'Pro bought on the web works on the web. Pro in the Android app is bought separately on Google Play.',
      ]],
      ['Refunds', [
        'If you were charged by mistake or Pro doesn\'t work for you, email us within 14 days of the charge and we will sort it out, including a refund where it\'s fair. Your rights under Malaysian consumer law are not affected.',
      ]],
      ['The service', [
        'We work to keep OptiRender running and working well, but we can\'t promise it will always be available or free of mistakes. We may change or add features over time. If we ever stop Pro, we will refund any unused paid time.',
        'As far as the law allows, we are not responsible for indirect losses, or for losses above what you paid us in the last 12 months.',
      ]],
      ['Changes to these terms', [
        'If these terms change, we will update them here with a new date at the top. Price changes don\'t apply to a period you have already paid for.',
      ]],
      ['Law', [
        'These terms are governed by the laws of Malaysia.',
      ]],
    ],
  },
];
