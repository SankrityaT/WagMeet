# How WagMeet keeps people safe

The rule behind every decision: **the safest thing to do with somebody's information is never to have it.**

## What other people can learn about you

| Who | What they can see |
|---|---|
| A stranger | Nothing. There is no search, no nearby list, no map, no public profile. |
| Someone who photographs your tag | A dog's name, drawing and likes. Not your walks: you would have to sniff them back and switch them on. |
| A dog you sniffed | The same tag. Walks are off until you turn them on for that dog. |
| A walk buddy | That you are going, what you call the park, and the time to the nearest quarter hour. Gone when the walk ends, four hours at most. |
| Someone looking at your phone | Your Home Screen shows your own dog, which days you got out and the last thing it found. The lock screen shows your dog, when the walk ends and how many friends can see it. Never a friend's name, a park, or where anyone is. |
| Someone you send a picture to | The drawing and a few words: your dog's, or what it found. No tag to scan, no park, no date, nothing about you. |
| Us, the server | Sealed envelopes of identical size at addresses that change daily, plus the internet address and time of the request. Not the dog, the park, or who it is for. |

## Promises, and where the code keeps them

| Promise | Kept by |
|---|---|
| No location | The app has no location permission text and never imports CoreLocation. |
| No strangers | A friend with a key can only be made from a scanned tag (`Wag.meet`). |
| Nobody watches unseen | Quiet hides both ways (`Wag.setQuiet`), and sharing is chosen dog by dog. |
| No abuse by message | There is no text field between people. Hellos are a fixed list (`WalkNote.Hello`). |
| Names are checked twice | When typed and again when received (`NameFilter`, `DogTag.cleaned`). |
| Remembered dogs stay put | A dog without a key is skipped by everything that sends (`Postie.send`). |
| The server cannot read walks | Curve25519 and ChaCha20-Poly1305, keys made on the phones (`Channel`). |
| No history | One envelope per box, replaced each time and deleted (`supabase/migrations`). The diary keeps the day, not the time, on this phone only. It leaves only if you export it yourself. |
| Nobody is written down without you | The diary never fills in who was there. You tap whoever came, if you want to. |
| People's names stay with you | "Bean's human is Priya" is a note on your phone. It is in no tag and no envelope (`aPersonsNameNeverTravels`). |
| Widgets know very little | They read one small file (`Glance`) that has your dog, seven yes or no days and one find. No friends, parks or times are ever written to it. |
| Nobody is told more than the owner said | Shots are a month and a year the owner typed (`Shots`). Friends see whose word it is, and that WagMeet hasn't checked. |
| Reminders are the phone's own | Local notifications, in the dog's words. Nothing is sent, and there is no push token. |
| Nothing pushes you to walk | No streaks, no scores against other people, nothing for sale. A quiet day costs you nothing. |
| Adults only for meeting | Apple's Declared Age Range. We keep yes or no, never an age. Declining counts as no. |
| Everyone agrees to the same rules | Nobody can sniff before agreeing to the park rules (`GrownUpGate`, `RulesView`). |
| Someone unpleasant can be stopped | Report says why, goes to a person, and blocks them at the same time (`ReportSheet`). |
| Leaving is easy | Forget, block, or delete everything, which also empties waiting envelopes. |

The sharing, blocking, quiet, naming, storage, diary and server rules are tested in `Packages/WagKit/Tests` and `supabase/tests`.

## Why there are no ID checks and no scores

Airbnb checks IDs because strangers book strangers. Here nobody can be found, and a dog only joins your pack when two
people stand next to each other and scan. That is the check.

- **No IDs or selfies.** The safest pile of driver's licenses is the one that was never collected. Apple answers the one
  question we need, whether someone is 18, without telling us who they are.
- **No score for a person, shown or hidden.** Rating the people at your own park starts feuds, and a secret score is a
  judgement nobody can see or argue with. The tag has facts instead: when you met, and how often you've walked together.
- **Dogs get the owner's word, not a badge.** Shots are shown as what the owner says. "Verified" would be a promise we
  can't keep.

**This changes the day strangers can find each other in WagMeet.** Before that ships it would need a real identity check
that hands us a yes or no and never the document, people who read reports, a way to appeal, and a lawyer.

## What this does not do

- It cannot stop someone you made a walk buddy from telling other people.
- Whoever hosts the server sees internet addresses while passing requests on. Keep log retention as short as the host allows.
- A photo of a tag can be scanned by someone you never met. They get a dog's name and drawing, no more.
- With no signal, a walk you already shared can't be taken back until you're online or it runs out. The app says so rather than pretending.
- The pack, finds and diary are in your iPhone's own backup, so they survive a new phone. The key is not, so friends must be sniffed again.
- An exported diary is an ordinary file. Once you send it somewhere, WagMeet can't take it back.
- What a dog brings home depends on the season, and the season is worked out from the phone's date and region setting. Neither is where you are.
- If Apple cannot answer the age question on a device, the app falls back to asking.
- This is a design, not legal advice. Have a lawyer read the privacy policy and age rules before launch.

What is left to do before launch is in [AppStore/CHECKLIST.md](../AppStore/CHECKLIST.md).
