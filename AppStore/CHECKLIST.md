# Before launch

Things only you can do. Everything else is done, and [REVIEW.md](REVIEW.md) goes through Apple's rules one by one.

## Set it up

- [ ] Add your Apple team in Xcode. It sets up the App Group (`group.com.SankrityaT.WagMeet`) that the widgets read from, and the
      Declared Age Range capability.
- [ ] Make a Supabase project, switch on `pg_cron` (it empties old envelopes on a clock), and apply `supabase/migrations`.
- [ ] Publish the support and privacy pages. They're written: copy `Config/Site.example.txt` to `Config/Site.txt`, fill it in, run
      `tools/site.py`, and put the `site` folder on your website (or drop it onto Vercel or Netlify).
- [ ] Put the server's host and publishable key, the email and the policy's address in `Config/Secrets.xcconfig`. Xcode won't make an App
      Store copy without all four, and says which one is missing. (`WAG_SKIP_CHECKS = YES` gets past it for a private test.)

## Ask a lawyer

- [ ] To read the privacy policy.
- [ ] Which age laws apply to an 18+ app where you'll release it. Texas and others have their own. Starting in a few countries makes this smaller.
- [ ] Whether "WagMeet" is too close to "Wag!", the dog walking app.

## Try it for real

- [ ] On two iPhones: scan both ways, become walk buddies, share a walk, go quiet, report, block, and take a walk back with no signal.
      **Film this one.** Start recording before you open the app, and show the camera question, Report and Block. It goes to the reviewer.
- [ ] On one iPhone: camera, haptics, reminders, the three widgets, the lock screen card, and Save Image on a card.

## Send it

- [ ] Fill in App Store Connect from [LISTING.md](LISTING.md): the text, the age rating answers, App Privacy, and the reviewer's notes.
- [ ] Run `tools/store.sh` and upload the pictures, in number order. One needs a screenshot from your own iPhone ([how](LISTING.md#screenshots)).
- [ ] Attach `Review/scan-this-tag.png` and the video to the notes. Leave "Sign-in required" off.
- [ ] If you'll be in the EU, answer the trader question. As a trader, your address and phone number are shown on the page.
- [ ] Choose "Manually release this version".

## Once it's live

- [ ] Answer every report within a day. Apple expects it, and so do the park rules.
- [ ] Make the custom product pages in [LISTING.md](LISTING.md). They need the app to be live first. So does the winter event.
