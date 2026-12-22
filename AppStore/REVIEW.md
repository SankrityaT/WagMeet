# App Review, guideline by guideline

Checked on 22 December 2026 against [Apple's guidelines](https://developer.apple.com/app-store/review/guidelines/), last updated 16 October 2026.
**Fine** means nothing to do. **Fixed** means it would have been a problem and isn't now. **You** means only you can do it.

## The four most likely reasons to be sent back

1. **A reviewer has one phone.** Walk buddies need two. The notes include a sample tag to scan, and need a short video of two iPhones. *(You: film it.)*
2. **No server.** Without one, sharing says it isn't ready, and Apple sends back features that don't work. An archive now stops and says so. *(You: Supabase.)*
3. **No privacy policy page or contact email.** The app shows both, and the archive stops without them. The pages are written and `tools/site.py` builds them. *(You: your details, then put them online.)*
4. **The name.** "Wag!" is a well-known dog walking app. Lots of apps start with "Wag" and Apple rarely minds by itself, but its owner could complain. *(You: ask the lawyer to check the trademark before you spend on the name.)*

Yolkling was sent back twice, first because the reviewer couldn't get in, then for more information. WagMeet has no sign-in, and the
notes in [LISTING.md](LISTING.md) answer all seven of the questions Apple asked last time. That field holds 4,000 characters and
quietly throws away anything longer, so ours is counted.

## Before you submit

| Apple asks | WagMeet |
|---|---|
| No crashes | **Fine.** Every push runs the app on iPhone, small iPhone, iPad and the newest Xcode. **You:** a real iPhone once. |
| Full access, and any sample codes | **Fixed.** `Review/scan-this-tag.png` is a dog to sniff, and a test makes sure it still opens. |
| Servers switched on | **You.** |
| Notes that explain anything unusual | **Fixed.** Rewritten, 4,000 characters or fewer. |

## 1. Safety

| | Apple asks | WagMeet |
|---|---|---|
| 1.1 | Nothing offensive, cruel, false or misleading | **Fine.** Drawn dogs, ready-made hellos. |
| 1.2 | Where people share things: a filter, a way to report, a way to block, and a contact | **Fixed.** Names are filtered twice. Report now asks why, works on a phone with no email app, and blocks in the same step. Everyone agrees to park rules, with no tolerance for abuse, before they can sniff. **You:** answer reports within a day. |
| 1.3 | Kids Category rules | **Fine.** Not in it, and the listing never says it's for children. |
| 1.4 | Nothing that could hurt someone | **Fine.** The paw check says to stop if it hurts. First hellos ends with "see a trainer". Shots are the owner's word, never advice. |
| 1.5 | An easy way to reach you, in the app and on the support page | **Fixed.** Get help shows the address and can copy it. **You:** the email, and put the page `tools/site.py` makes online. |
| 1.6 | Look after people's data | **Fine.** Sealed on the phone, saved with file protection, key in the keychain. |
| 1.7 | Crime reporting apps | Doesn't apply. |

## 2. Performance

| | Apple asks | WagMeet |
|---|---|---|
| 2.1 | Finished, working, no placeholders | **Fixed.** Archiving without the email, policy page or server stops with an explanation. |
| 2.2 | No betas or demos | **Fine.** |
| 2.3 | The listing matches the app | **Fixed.** "No location, ever" became "Never asks where you are", because friends do see the park name you type. |
| 2.3.1, 2.5.19 | Nothing hidden | **Fine.** The made-up pack used for testing isn't in the release build, and a check proves it. Finds that need winter or evening are explained in the app and the notes. |
| 2.3.2 | Say what costs extra | **Fine.** Nothing does. |
| 2.3.3, 2.3.4 | Screenshots and videos show the app in use | **Fixed.** Every phone and iPad in the pictures holds a photograph of the real app, taken by `tools/store.sh`. **You:** the widget one, from your own phone. |
| 2.3.5 | The right category | **Fine.** Lifestyle. |
| 2.3.6 | Honest age rating answers | **Fixed.** Every answer is in [LISTING.md](LISTING.md). |
| 2.3.7 | A unique name of 30 characters or fewer, no prices, no other people's names | **Fine.** Nothing else on the store turned up under WagMeet. |
| 2.3.8 | Icon and pictures suitable for a 4 year old | **Fine.** |
| 2.3.9 | Rights to everything shown, and no real people | **Fine.** Our own drawings, made-up dogs. |
| 2.3.10 | No other phones or stores | **Fine.** |
| 2.3.12 | What's New is specific | **Fine.** |
| 2.3.14 | Headers and search pictures follow the same rules | **Fine.** No prices, claims or web addresses. |
| 2.4.1 | Works on iPad | **Fine.** Its own layout, both ways round. |
| 2.4.2 | Easy on the battery | **Fine.** Nothing runs when it's closed. While open it looks once a minute. |
| 2.4.4 | Never asks for unrelated settings | **Fine.** |
| 2.5.1 | Public, current APIs, used as intended | **Fine.** iOS 26, no warnings. |
| 2.5.2 | Downloads no code | **Fine.** |
| 2.5.4 | Background use only for its purpose | **Fine.** There is none. |
| 2.5.5 | Works on IPv6 | **Fine.** Ordinary HTTPS to a named host. |
| 2.5.9 | Leaves the phone's own controls alone | **Fine.** |
| 2.5.13 | Face recognition | Doesn't apply. |
| 2.5.14 | Clear when recording | **Fine.** The camera only looks for tags, on a screen that shows what it sees. |
| 2.5.16 | Widgets belong to the app | **Fine.** They open the part of the app they show. |
| 2.5.18 | Ads | **Fine.** None. |

## 3. Business

| | Apple asks | WagMeet |
|---|---|---|
| 3.1 | Digital things are sold through Apple | **Fine.** Nothing is sold. |
| 3.1.1 | Codes can't unlock things | **Fine.** Scanning a tag adds a friend. The hat for a first friend is earned the same way by adding one from memory. |
| 3.2.2 | Never make people rate, share or invite | **Fine.** Apple's own rating question appears once, after five walks, and changes nothing. |

## 4. Design

| | Apple asks | WagMeet |
|---|---|---|
| 4.1 | Your own idea, name and icon | **Fine**, apart from the name question above. |
| 4.2 | More than a website, useful on its own | **Fine.** Everything but sharing works alone, offline. |
| 4.3 | Not one of many copies | **Fine.** |
| 4.4 | Extensions do something and carry no ads | **Fine.** |
| 4.5.3, 4.5.4 | Notifications and lock screen cards aren't required or used to advertise | **Fine.** Reminders you set yourself. |
| 4.5.6, 5.2.5 | No Apple emoji inside the app | **Fine.** |
| 4.7 | Mini apps and chatbots | Doesn't apply. |
| 4.8 | Sign in choices | **Fine.** No accounts. |
| 4.10 | Don't charge for the phone's own features | **Fine.** |

## 5. Legal

| | Apple asks | WagMeet |
|---|---|---|
| 5.1.1 (i) | A privacy policy on the store and in the app | **Fixed.** In Settings, and before sniffing. **You:** put the page `tools/site.py` makes online, and use the same address in both places. |
| 5.1.1 (ii) | Clear reasons for each permission | **Fixed.** Saving a card to Photos had no reason written, which closes the app when someone taps Save Image. |
| 5.1.1 (iii), (iv) | Ask for little, and cope with no | **Fine.** Without the camera you can still show your tag or add a dog from memory. |
| 5.1.1 (v) | Work without an account, and let people delete | **Fine.** Settings, Delete everything. |
| 5.1.1 (x) | Never insist on contact details | **Fine.** Never asked. |
| 5.1.2 | Ask before sharing, no tracking, no secret profiles | **Fine.** Each friend is a switch that starts off. |
| 5.1.3 | Health data | **Fine.** A dog's shots aren't a person's health data, and the owner chooses to say. |
| 5.1.4 | Children | **Fixed.** Meeting is 18 and over, checked with Apple. **You:** the lawyer on age laws where you launch. |
| 5.1.5 | Location | **Fine.** Never used. |
| 5.2 | Only your own work | **Fine.** Fonts are free to embed, and their licenses are in `docs`. |
| 5.3 | Contests and gambling | **Fine.** Finds are luck, but nothing can be bought or won. |
| 5.4, 5.5 | VPNs and device management | Doesn't apply. |
| 5.6 | Honest reviews and charts | **Fine.** Only Apple's rating question. |

## Outside the guidelines, but it still blocks an upload

| | WagMeet |
|---|---|
| Built with Xcode 26 or later | **Fine.** Checked with 26 and 27. |
| Age rating questions answered | **You.** Copy them from the listing. |
| Privacy manifest matches the App Privacy answers | **Fixed.** The host keeps request logs, so both now say so. |
| Encryption question | **Fine.** Apple's own encryption only, so it's exempt, and the build already says so. |
| Trader status, if you sell in the EU | **You.** |
| iPhone Duo screenshots | Needed from April 2027 for apps built with iOS 27.1 or later. |
