# Before launch

Things only you can do.

- [ ] Add your Apple team in Xcode. It sets up the App Group (`group.com.SankrityaT.WagMeet`) that the widgets read from.
- [ ] Make a Supabase project, switch on `pg_cron` (it empties old envelopes on a clock), apply `supabase/migrations`, and put its
      host and publishable key in `Config/Secrets.xcconfig`.
- [ ] Choose a contact email that somebody reads, and add it to the same file.
- [ ] Fill in and publish `PRIVACY-POLICY.md`, after a lawyer has read it.
- [ ] Ask the same lawyer which age laws apply to an 18+ app where you'll release it. Texas and others have their own.
- [ ] Set the App Store age rating to 18+, and answer App Privacy the way `LISTING.md` describes.
- [ ] Try it on two real iPhones: scan both ways, become walk buddies, share a walk, go quiet, block, and take a walk back
      with no signal.
- [ ] On a real iPhone: camera, haptics, reminders, the three widgets and the lock screen card.
- [ ] Take screenshots. `[photos]` in a commit message makes GitHub photograph every screen into the `shots` download.
