# App texts: languages and glossary

The app speaks English (`app_en.arb`, the template), Amharic (`app_am.arb`),
Tigrinya (`app_ti.arb`) and Afaan Oromoo (`app_om.arb`). `flutter gen-l10n`
(run by `flutter pub get` / build, `generate: true`) writes `lib/l10n/gen/`.

**Before a release, a native speaker should review Tigrinya and Oromo.**
Amharic was written with common Ethiopian app wording; Tigrinya and Oromo
follow the same terms below, so a reviewer can fix a term once and search
for it everywhere.

## Adding or changing a text

1. Add the key to `app_en.arb` with an `@key` description (and
   `placeholders` for `{values}`), then the same key in the three others.
2. Use ICU for counts: `{count, plural, =1{…} other{…}}`. Never build a
   sentence by joining pieces: word order differs between the languages.
3. In widgets: `context.l10n.key`. Without a `BuildContext` (controllers,
   validators, models): `appL10n.key`.
4. Server messages are English: wrap them in `serverText(...)` so other
   languages show our own words instead.
5. `test/l10n_test.dart` fails when a language misses a key or a placeholder.

## Not translated

- The brand: Friends ጨዋታ / Friends Chewata.
- Karta card ranks (A, 2–10, J, Q, K), amounts and "ETB" (Telebirr and the
  banks use them too), phone numbers, invite codes.
- What people or the admin write: chat, player names, announcements,
  admin-named stakes.
- Flutter's own built-in widget words (back tooltip, copy/paste) in Tigrinya
  and Oromo: Flutter has no data for them, so those few come in English.

## Key terms

| English | አማርኛ | ትግርኛ | Afaan Oromoo |
|---|---|---|---|
| Wallet | ቦርሳ | ቦርሳ | Waalleetii |
| Deposit / Withdraw | ገንዘብ አስገባ / ገንዘብ አውጣ | ገንዘብ ኣእቱ / ገንዘብ ኣውጽእ | Galchi / Baasi |
| Balance | ቀሪ ሂሳብ | ዘሎ ሕሳብ | Haftee |
| Stake | መጠን | መጠን | Qabsiisa |
| Side stake | የጎን ውርርድ | ናይ ጎኒ ውርርድ | Qabsiisa cinaa |
| Prize / Winner gets | ሽልማት / አሸናፊው ያገኛል | ሽልማት / ዝዓወተ ይረክብ | Badhaasa / Mo'ataan argata |
| Player / Opponent | ተጫዋች / ተቃዋሚ | ተጻዋታይ / ተቓዋሚ | Taphataa / Morkataa |
| I'm ready | ዝግጁ ነኝ | ድሉው እየ | Qophaa'eera |
| Room / Table | ክፍል / ጠረጴዛ | ክፍሊ / ጠረጴዛ | Kutaa / Minjaala |
| Round | ዙር | ዙር | Marsaa |
| Practice | ልምምድ | ልምምድ | Shaakala |
| Rematch | ድጋሚ ግጥሚያ | ዳግማይ ግጥም | Irra deebii |
| Resign | አቋርጥ | ኣቋርጽ | Dhiisi |
| Token (Ludo) / piece (Dama) | ጠጠር | ጠጠር | Saafa |
| Dice | ዳይስ | ዳይስ | Daayisii |
| Send home (capture, Ludo) | መመለስ | ምምላስ | Deebisuu |
| Capture (Dama) | መብላት | ምብላዕ | Nyaachuu |
| Dealer / Chooser (Karta) | አከፋፋይ / መራጭ | ኣከፋፋሊ / መራጺ | Raabsaa / Filataa |
| Call a stake / I'm in / Out | መጠን ጥራ / ገብቻለሁ / ውጣ | መጠን ጸውዕ / ኣለኹ / ውጻእ | Qabsiisa waami / Jira / Ba'i |
| Shuffle | ቀይጥ | ሕወስ | Maki |
| Sign in / Create account | ግባ / መለያ ፍጠር | እቶ / ሕሳብ ፍጠር | Seeni / Herrega uumi |
| Password | የይለፍ ቃል | ቃል ምሕላፍ | Jecha icciitii |

Game types keep the names players know in Amharic (እግረኛ, ታንከኛ,
መመለስ ያለበት…); English gets descriptive names ("Forward captures",
"Send home"…), Tigrinya and Oromo their own.
