# App Store listing, WagMeet 2.0

Paste each block into the field with the same name. The numbers are its length and Apple's limit.

**Don't submit the paragraph "Say when you're heading out", or the picture "See who's heading out", until a server is connected
and two phones have shared a walk.** Everything else works on one phone today.

## App Name (23 of 30)
The words here count most in search, and "dog walk" is what people type.
```
WagMeet: Dog Walk Diary
```

## Subtitle (29 of 30)
Six new search words, none repeated from the name.
```
Draw your pup, meet park pals
```

## Promotional Text (114 of 170)
You can change this any time without a review.
```
Stay out ten minutes and your dog brings something home. A good stick. One sock. Once in a while, the golden ball.
```

## Keywords (99 of 100)
Not checked against real search numbers, which only your Apple Ads account shows. Nothing repeats the name or subtitle, because
Apple counts a word once and joins words up across all three fields ("dog" + "journal", "pet" + "diary").
```
puppy,pet,tracker,journal,reminder,calendar,cozy,game,collect,treasure,widget,friend,playdate,leash
```

## Description (1,546 of 4,000)
```
Stay out ten minutes and your dog brings something home. A good stick. One sock, never two. Once in a while, the golden ball.

DRAW YOUR DOG
Pick a breed or mix your own: ears, tail, coat, markings, collar. Your dog wags, blinks, pants and trots.

WALK, AND SEE WHAT COMES BACK
There are 36 finds in six sets. Some only turn up after dark, some only in winter, and a few are rare. Walks, friends and finished sets earn hats, glasses and scarves. Nothing is for sale.

KNOW EVERY DOG AT THE PARK
Swap tags with a dog you've just met, phone to phone. WagMeet remembers their name, what they love, whether they need space, whether their human says the shots are up to date, and what that human is called, because everyone forgets.

SAY WHEN YOU'RE HEADING OUT
Pick which friends can see your walks. They see that you're going, what you call the park and roughly when. It disappears when you're home.

KEEP A WALK DIARY
A calendar of every walk, reminders in your dog's own words, three widgets and a lock screen card.

LOOK AFTER THOSE PAWS
A seven second check for hot pavement, a guide to first hellos, and a reminder when shots are due.

PRIVATE ON PURPOSE
WagMeet never reads your phone's location. No strangers, no nearby list, no photos, no messages to moderate, no account, no ads and no tracking. Dogs join your pack only when you meet in person. Walks are sealed on your phone before they leave it, so our server can't read them.

Meeting other people through WagMeet is for adults. Your iPhone can confirm that without telling us your age.
```

## What's New (78 of 4,000)
For the first version on the store.
```
The very first WagMeet. Draw your dog, go for a walk, and see what comes home.
```

## Web addresses
| Field | Value |
|---|---|
| Support URL | [YOUR SITE]/support, made by `tools/site.py`. |
| Marketing URL | [YOUR SITE], if you like. Optional. |
| Privacy Policy URL | [YOUR SITE]/privacy, made by `tools/site.py`. Exactly the same address as `WAG_PRIVACY_PAGE`. |
| Copyright | 2026 [YOUR NAME OR COMPANY] |

## Category
Lifestyle. Second: Health & Fitness.

## Screenshots

Run `tools/store.sh` on a Mac with Google Chrome. It photographs the real app on an iPhone and an iPad, puts the photographs in the
frames, and leaves everything in `Screenshots/ready` at the size each field wants. Upload them in number order: the ten run from
morning to night in one long park, and a very long dog walks through the first three, so out of order they stop joining up.

| Field | Folder | Size |
|---|---|---|
| iPhone 6.9" | `iphone`, ten | 1320 × 2868 |
| iPad 13" | `ipad`, five | 2064 × 2752 |
| Custom product pages | `pages`, five each | 1320 × 2868 |

One photograph has to come from you, because widgets live on a Home Screen. On an iPhone Pro Max, put the three widgets on an empty
page, take a screenshot, save it as `Screenshots/app/iphone/widgets.png` and run `tools/frames.py`. Until then that picture is left out.

| | Words | What it shows |
|---|---|---|
| 1 | Dog walks, with treasure | The park |
| 2 | Look what came home | A find |
| 3 | Collect all 36 finds | Finds |
| 4 | Remember every dog | The pack |
| 5 | See who's heading out | A walk with friends |
| 6 | Draw your own dog | The dog maker |
| 7 | Walks earn silly hats | Dress up |
| 8 | Keep a diary of every walk | Walks |
| 9 | A dog on your Home Screen | Widgets |
| 10 | Nobody can find you here | Safety |

## Custom product pages

Extra versions of your App Store page, up to 70. Each has its own screenshots and promotional text, and can take over in search
for the keywords you give it, so someone looking for a cozy game sees the finds first, and someone looking for a walk tracker
sees the diary. They need the app to be live, and the keywords have to come from the list above. Each one goes to a single page.

| Page | Keywords to give it | Opens the app at | Screenshots, in order |
|---|---|---|---|
| Cozy collecting | cozy, game, collect, treasure | `wagmeet://finds` | Finds, Brought home, Dress up, Draw your dog, Widgets |
| Walk habit | tracker, journal, reminder, calendar | `wagmeet://me` | Walk diary, Reminders, Brought home, Widgets, Safety |
| Dog park friends | friend, playdate, leash | `wagmeet://pack` | Sniff, The pack, A walk with friends, First hellos, Safety |
| New puppy | puppy | `wagmeet://me` | Draw your dog, First hellos, Paw check, Walk diary, Dress up |

Promotional text for each (170 at most):

- **Cozy collecting** (142): Stay out ten minutes and your dog brings something home. 36 things to collect, some only after dark, some only in winter. Nothing is for sale.
- **Walk habit** (113): A walk calendar that never tells you off. Reminders in your dog's own words, and a paw for every day you got out.
- **Dog park friends** (111): Remember every dog you meet, and what their human is called. Tell the friends you pick when you're heading out.
- **New puppy** (121): New puppy? Draw them, learn a good first hello, check the ground before paws do, and keep every walk from the very first.

## Header and search picture

New on iOS 27: a wide picture across the top of the page, and one in search results. Both are optional, and can be changed later
without a new version of the app. `tools/store.sh` makes these too, in `Screenshots/ready/wide`: `header.png` (3840 × 1646, kept free
of words) and `search.png` (3840 × 2560).

## A winter event

Once the app is live, an in-app event gets its own card on your page and in search, and Apple can feature it. This one is honest,
because the six winter finds really do go away in spring. Up to 31 days, and it can show up to 14 days before it starts, so
February 1 to 28 leaves time. Leave out countries where February is summer, because their park has no snow.

| Field | Text | Length |
|---|---|---|
| Name | Cold Days Treasure Hunt | 23 of 30 |
| Short description | Six finds that only turn up in winter. | 38 of 50 |
| Long description | Snowballs, a jingle bell and four more finds are out until the end of February. Walk ten minutes to bring one home. | 115 of 120 |
| Badge | Special Event | |
| Opens the app at | `wagmeet://finds` | |
| Pictures | `Screenshots/ready/event/card.png` (3840 × 2160) and `details.png` (2160 × 3840) | |

## Age rating

Answer these, then choose **18+** as the higher rating, because meeting people through WagMeet is for adults. Anyone younger who
opens it can still draw a dog, walk and collect. Sniffing and sharing stay shut.

| Question | Answer | Why |
|---|---|---|
| Parental Controls | No | |
| Age Assurance | Yes | Apple's Declared Age Range, before anyone can meet. |
| Unrestricted Web Access | No | |
| User-Generated Content | No | It means content spread widely. A tag goes to one phone, in person. |
| Social Media | No | No feed. |
| Messaging and Chat | Yes | Four ready-made hellos still count as talking to each other. |
| Shared Location | Yes | Never the phone's location, but friends see the park name you typed, so the careful answer is yes. |
| Advertising | No | |
| Every theme, violence, medical and gambling question | None or No | Finds are luck, but nothing can be bought, so they aren't loot boxes. |

## App Privacy

Tracking: No. One thing collected:

| Data | Linked to a person | Tracking | Why |
|---|---|---|---|
| Diagnostics, Other Diagnostic Data | No | No | App Functionality |

That is for the internet addresses in Supabase's own request logs, which it keeps for a while and you could read. It matches
`PrivacyInfo.xcprivacy`, so change both or neither. Nothing else counts: the pack, diary and finds never leave the phone, and a
shared walk is sealed before it does, so it is never stored in a form we can read. If your host keeps no logs at all, both can go
back to "Data Not Collected".

## Accessibility
Optional, but it shows on the page. Say yes to **Dark Interface, Differentiate Without Color Alone, Sufficient Contrast** and
**Reduced Motion**, which the app was built and tested for. Add **Larger Text, VoiceOver** and **Voice Control** once you've done a walk, a sniff
and a find with each on a real iPhone.

## Other questions
| | |
|---|---|
| Price | Free |
| Sign-in required | No |
| Encryption | Already answered in the app: only Apple's own, so it's exempt. |
| Third-party content | No |
| Release | Manually, so you choose the moment. |

## Notes for the reviewer (2,733 of 4,000)
Fill in the [BRACKETS] and count again. Over 4,000 characters the field quietly keeps the old text, so reload the page and look.
Attach `Review/scan-this-tag.png` and the video.
```
NO ACCOUNT AND NO SIGN-IN
Nothing to log in to. Open the app and all of it is there.

WHAT IT IS AND WHO IT'S FOR
For adults with a dog. You draw your dog and say when you're going out, and after a ten minute walk your dog brings something home to collect. It keeps a walk diary and remembers the dogs you meet at the park. Friends you've met in person can see when you're heading out.

AROUND THE APP IN THREE MINUTES
1. Start with yours > pick a breed > That's my dog > type a name > Next > Let's go.
2. Park: tap "brought you something" for a first find. Tap We're going, name a park, Save, We're going again, then We're home. Walks of ten minutes or more bring something back.
3. The tab with your dog's name: Dress up, Walks, Reminders, Share, Settings.
4. Sniff: Agree and continue. iOS asks about your age once (Declared Age Range, 18 and over). If it can't answer, the app asks.

SNIFFING NEEDS TWO PHONES, SO USE OUR SAMPLE
Open the attached scan-this-tag.png on another screen. In Sniff, tap "Sniff theirs", allow the camera and point it at the square. You'll meet Biscuit, a made-up dog. The attached video shows two iPhones sniffing each other and sharing a walk. [ATTACH VIDEO]

WHAT PEOPLE CAN SEND EACH OTHER (1.2)
Only once both have scanned each other's screen in person, and both have switched it on: that they're walking, the name they typed for the park, roughly when, and one of four ready-made hellos. No search, no feed, no public profiles, no photos, no typed messages.
- Filter: dog and park names are checked when typed and again when received.
- Report and block: open a dog's tag > three dots. A report asks why and blocks in the same step. Blocking is instant.
- Reports go to [EMAIL]. We answer within 24 hours.
- Everyone agrees to the park rules before their first sniff.

PERMISSIONS
Camera, only to scan a tag. Notifications, only for reminders the person sets, created on the phone. Add to Photos, only when someone taps Save Image on a card they made. The app never asks for location.

SERVICES
One: our own server, hosted by Supabase at [HOST]. It holds a sealed walk note for up to 16 hours so a friend's phone can collect it, and can't read it. No analytics, ads, AI or other companies. All encryption is Apple's own (CryptoKit and HTTPS).

THINGS THAT CHANGE BY THEMSELVES
The park follows the clock and the season. Some finds only turn up after 5 in the evening or in winter, and their empty tiles say so.

NOTHING ELSE TO DECLARE
Free, no purchases. The same in every country. Not a regulated product, and shots on a tag are only what the owner says. All drawings are ours. Fonts are under the SIL Open Font License.

TESTED ON
[iPhone model and iOS version], [iPad model and iPadOS version]
```
