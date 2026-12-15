# App Review notes (App Store Connect · "Notes") · Habinson (iOS)

Paste the block below into App Store Connect > App Review Information > Notes. Keep it under 4,000 characters: the block is about 3,800 (hand count, revised 11/12/2026), so check the counter in App Store Connect before saving.

Revised on 11/12/2026 (D35). Applies to the iOS build **without** `--dart-define=SORBOS=false`, which includes the optional Drinks mode (Tragos). The age rating must say 18+ with "Alcohol, Tobacco or Drug Use or References: Frequent" (`docs/store/CUESTIONARIOS_EDAD.md`). If the backup build with `SORBOS=false` is sent instead, use the backup notes at the end of this file.

```
Habinson is a compilation of ten party games for groups who play together on a single iPhone: Horse Race (card race), The Infiltrator (social deduction), Whose Is It? (anonymous secrets), Crazy Numbers (real-world figures), Trivia, Geography, Alphabet, Who's Most Likely To, Would You Rather and Never Have I Ever. The app UI and content are in Spanish. Four of the games keep no score at all; the drinking option is one optional setting, not the core of the app.

No account, no login
- No sign-up and no demo account needed. All features are available from the first launch.

Network and data
- All content is bundled with the app. The games work fully offline.
- The only network use is opening the Privacy Policy and Support pages in the external browser.
- No analytics, no ads, no tracking, no third-party SDKs that collect data. Player names and settings are stored only on the device.
- No in-app purchases, no subscriptions, no real-money gambling. Horse Race "bets" are picks of a card suit; points have no monetary value and cannot be bought or redeemed.

Age rating
- The app is rated 18+, with Alcohol declared as Frequent.
- First launch shows a one-time screen: "+18 · Play responsibly", with no drinking text.

What is at stake (Settings > "Qué hay en juego")
- Puntos (Points): no alcohol. Players add and subtract points on their honour. The only mode on the home screen until someone confirms they are 18+.
- Tragos (Drinks): optional, 18+ only. Offered in Settings; on the home screen only after the 18+ confirmation. Choosing it shows the dialog "Solo para mayores de 18" (only if everyone present is 18 or older) with two buttons: "Tengo 18 o más" (I am 18 or older) and "Seguir sin +18" (continue without 18+, which keeps Points and the Daring level off). Players can switch back to Points at any time.
- In Drinks mode one drink is defined as one sip, not a glass ("Un trago es un sorbo, no un vaso"). Water is always offered as an alternative, next to every amount and in the same size and colour ("3 tragos o agua" = "3 sips or water").
- In Drinks mode, moderation messages appear when it is turned on ("One drink is one sip and water always counts. If you drink, don't drive."), next to each bet ("Play at your own pace. Nobody keeps count of anybody."), in the help and in Credits.
- A non-blocking suggestion to pause with water appears when a player gets 10 or more sips in one round.
- No alcohol brands, no images of drinks, no speed or endurance challenges.
- Horse Race has an optional rule where a correct pick is worth double the stake. In Drinks mode, water remains the alternative for every sip.

Optional mature content
- Card games and The Infiltrator have three content levels: Mild (Suave), Spicy (Picante: flirting, exes and jealousy, nothing sexual) and Daring (Atrevido: suggestive innuendo, never explicit; no described sexual acts, no nudity).
- Daring is OFF by default and requires the same 18+ confirmation.

How to test
1. Launch the app and tap "Entendido" on the welcome screen. The home screen offers only Points.
2. Open Settings (gear icon) and, under "Qué hay en juego", tap "Tragos". The 18+ dialog appears. Tap "Tengo 18 o más". A short moderation notice appears and Drinks becomes the active mode. (Turning on "Atrevido" in a card game does the same.)
3. Open "Carrera de caballos" to see bets in sips, the water alternative and the moderation line.
4. Open "Yo nunca" and tap "Atrevido" under "NIVEL" to include Daring cards (no second dialog).
5. On the home screen or in Settings, tap "Puntos" to play without alcohol.
The 18+ confirmation is stored once on the device. To see the dialog again, delete and reinstall the app.

Attribution
- Some Trivia questions come from Open Trivia DB (opentdb.com), CC BY-SA 4.0, translated and adapted to Spanish. Credited in Settings > Créditos.

Contact
- habinthegreat@gmail.com
```

## Before submitting

- Check that the build was compiled **without** `SORBOS=false`: on a fresh install the home screen offers only "Puntos", and Settings > "Qué hay en juego" must offer "Tragos" and "Puntos". After tapping "Tengo 18 o más", the home screen must offer both.
- Change the age rating answers, the description (`docs/store/ficha_es_ios.md`) and these notes at the same time (COMPLIANCE #16).
- Screenshots in Points mode only (see "Qué NO mostrar" in `docs/store/ficha_es_ios.md`).
- If Apple raises guideline 4.3(b) ("drinking games") or 1.4.3, reply once, briefly: the app is a compilation of party games; Drinks is an optional, age-gated setting with water always offered and moderation messages; Points is available to everyone. Do not resubmit several times in a row (D35). If it is rejected again, send the backup build.

## Backup notes (only for the build with `SORBOS=false`)

Replace the "Age rating" and "What is at stake" sections of the block with:

```
Age rating
- The app is rated 18+ because of the optional Daring content level. There is no drinking mode and no drinking content in this build.
- First launch shows a one-time screen: "+18 · Play responsibly · Nobody is obliged to do anything".

What is at stake (home screen and Settings > "Qué hay en juego")
- Puntos (Points), the only mode: players add and subtract points on their honour. Points have no monetary value.
```

In "How to test", remove steps 2, 3 and 5 and keep step 4 (Daring shows the 18+ dialog there). The age rating questionnaire must then say Alcohol: None.
