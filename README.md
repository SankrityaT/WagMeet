# WagMeet

You know every dog at the park. WagMeet remembers them, and tells your friends when you're heading out.

- **Park**: a living park showing which friends are out. One tap says you're going, and always names exactly who can see it.
- **Pack**: every dog you've met, peeking over the fence. Add dogs from memory too.
- **Sniff**: two phones scan each other's tags, screen to camera. No server, no account.
- **Tags**: each dog becomes a tag you can tilt and flip.
- **For the walk**: a diary, a hot pavement check, a guide to first hellos, and a yellow ribbon for dogs who need space.

No location, no strangers, no photos, no typing to each other. How that works: [docs/PRIVACY.md](docs/PRIVACY.md).

## Run it

Open `WagMeet.xcodeproj` in Xcode 26 or later and press Run. It works straight away on the phone alone. To run on a real iPhone, copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig` and add your team.

To share walks between phones, apply `supabase/migrations` to a Supabase project and add its host and publishable key to the same file.

## Where things are

| | |
|---|---|
| `Packages/WagKit/Sources/WagCore` | Every rule about who sees what, storage, pairing and sealing. No UI. |
| `Packages/WagKit/Sources/DogKit` | The drawn dogs and how they move. |
| `WagMeet` | The app. |
| `supabase` | The server: three functions that pass sealed envelopes. |
| `tools/screens.sh` | Photographs every screen on several simulators. |

```sh
swift test --package-path Packages/WagKit
cd supabase/tests && npm ci && npm test
```

Fonts: Bagel Fat One and Figtree, both under the SIL Open Font License (`docs/OFL-*.txt`).
