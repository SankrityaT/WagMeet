# WagMeet

You know every dog at the park. WagMeet remembers them, and shows your friends when you're heading out.

- **Park**: a living park that changes with the light and the season, and shows which friends are out. One tap says you're going, and always names exactly who can see it.
- **Pack**: every dog you've met, peeking over the fence. Add dogs from memory too.
- **Finds**: stay out ten minutes and your dog brings something home. 36 things in six sets, some only after dark or in winter.
- **Your dog**: drawn by you, dressed in clothes it earns, with a walk calendar, reminders in its own words, and a card to share.
- **Sniff**: two phones scan each other's tags, screen to camera. No server, no account.
- **Outside the app**: three widgets, and a lock screen card while you're out.
- **For the walk**: a hot pavement check, a guide to first hellos, and a yellow ribbon for dogs who need space.

It never reads your phone's location. No strangers, no photos, no typing to each other. How that works: [docs/PRIVACY.md](docs/PRIVACY.md).

## Run it

Open `WagMeet.xcodeproj` in Xcode 26 or later and press Run. It works right away on the phone alone. To run on a real iPhone, copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` and add your team. Xcode then sets up the App Group the widgets read from.

To share walks between phones, apply `supabase/migrations` to a Supabase project and add its host and publishable key to the same file.

## Where things are

| | |
|---|---|
| `Packages/WagKit/Sources/WagCore` | Every rule: who sees what, storage, pairing, sealing, finds and clothes. No UI. |
| `Packages/WagKit/Sources/DogKit` | The drawn dogs, finds and clothes, and how they move. |
| `WagMeet` | The app. `Core/Theme.swift` and `Shared/Frames.swift` hold the one system every screen is built from. |
| `WagMeetShared`, `WagMeetWidgets` | The park scenery, the widgets and the lock screen card. |
| `supabase` | The server: three functions that pass sealed envelopes. |
| `AppStore` | The listing, App Review guideline by guideline, the privacy policy draft, and what is left before launch. |
| `tools/screens.sh` | Photographs every screen on several simulators. |
| `tools/store.sh` | Makes every App Store picture from photographs of the real app. |
| `tools/site.py` | Makes the support and privacy pages Apple asks for, ready to put online. |
| `tools/store_check.sh` | Builds the copy Apple would get and checks it for what gets apps sent back. |

```sh
swift test --package-path Packages/WagKit
cd supabase/tests && npm ci && npm test
```

Fonts: Figtree in the app (`docs/OFL-Figtree.txt`), and Bagel Fat One for the headlines on the App Store and the web pages (`AppStore/Fonts`). Both are under the SIL Open Font License.
