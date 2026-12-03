# Mindset Fuel

A chat app that turns what you are facing into a fitting quote, a short AI insight and a personalized wallpaper for your phone.

Made by Solidev Electrosoft, a small product studio in India: https://solidevelectrosoft.com

> This repository is a showcase. The product code is private. Here you will find what the product does,
> how it is built, how our team works, and one small open-source sample module.

## Get the app

- App Store (iPhone and iPad): https://apps.apple.com/app/id6757799330

Mindset Fuel gives inspirational and informational content only. It is not a medical or therapeutic app.

## What it does

Based on the product source, November 2026. Features that are built for the next release but may not be in the
current App Store version yet are listed separately under "Coming in the next version".

**Chat**

- **Chat-first.** Describe a goal or a challenge. The reply arrives with a typing animation: a short insight, a matching quote and quick follow-up suggestions. The greeting adapts to the time of day.
- **Quotes matched by meaning.** Your message is compared by meaning, not keywords, with a curated quote library. If nothing in the library fits well, a language model writes a new quote instead.
- **Chats you can manage.** Several chats, search across chats, search inside a chat, and multi-select delete. History opens from the on-device cache first, then refreshes from the server.

**Wallpapers**

- **A portrait wallpaper for every quote.** A language model writes an image prompt from the meaning of the quote and an image model paints it. If the prompt step fails, a rotating set of seven style families keeps results varied.
- **Generation that survives the app.** Each wallpaper is a background job with live, staged progress ("finding the right words", "writing", "painting", "final touches") and a cancel button. A pending job resumes when the app reopens, failed jobs retry up to three times, and a push notification says when it is ready.
- **The quote is typeset on your device.** The generated image contains no text. You then choose the position or drag and pinch to place it, one of six fonts, five sizes, seven colors, a shadow and fit-to-screen.
- **Save, share, copy.** Save to your photo library, share, or copy the quote. On iPhone the app saves the wallpaper to Photos and walks you through "Use as Wallpaper".
- **Library.** A grid of every wallpaper you made, searchable by quote, author or category, with a collections view that groups them by category.

**Account**

- **Quick start.** A three-step first run: pick a goal, see a sample, sign in.
- **Sign in with Apple, Google, email or phone** (a code by SMS).
- **Profile.** Edit your profile, add a photo from the camera or gallery with cropping, and see how many chats and wallpapers you have and how many days you have been a member.
- **Light and dark themes.**

## Coming in the next version

Built in the development version for the next release. These may not be in the current App Store version yet.

- **Email verification and password reset** for email accounts.
- **Free and Premium plans.** The free plan has a daily and a monthly wallpaper limit and a usage screen. Premium, a monthly or yearly auto-renewing subscription, removes the limits and unlocks every font and color. Restore purchases and manage subscription are in the app.
- **Delete your account** from inside the app.
- **A "Share usage analytics" switch** in Profile.

## Architecture

```mermaid
flowchart LR
    subgraph Phone
        APP["Mobile app<br/>Flutter"]
        COMP["Wallpaper compositor<br/>quote typeset on device"]
        CACHE[("On-device cache<br/>chat history")]
    end

    subgraph Cloud["Cloud backend"]
        AUTH["Authentication<br/>Apple, Google, email, phone"]
        DB[("Document database<br/>per-user security rules")]
        FILES["File storage<br/>wallpapers, profile photos"]
        PUSH["Push messaging"]
        VEC["Vector index<br/>sentence embeddings of<br/>a curated quote library"]
        subgraph FN["Cloud functions"]
            CHAT["Chat endpoint (HTTPS)<br/>checks the user token,<br/>retrieves a quote, writes the reply"]
            WORKER["AI job worker<br/>event-triggered: quota check,<br/>progress, retries, cancel"]
            NOTIFY["Job-status notifier"]
            HOOK["Subscription webhook"]
            WIPE["Account-data deletion<br/>auth-event trigger"]
        end
    end

    LLM["Language model API"]
    IMG["Image generation API"]
    SUB["In-app subscription service"]

    APP --> AUTH
    APP <--> DB
    APP <--> CACHE
    APP -- "HTTPS + user token" --> CHAT
    CHAT --> VEC
    CHAT --> LLM
    APP -- "creates a job" --> DB
    DB -- "new job" --> WORKER
    WORKER --> LLM
    WORKER --> IMG
    WORKER --> FILES
    WORKER -- "progress, result" --> DB
    DB -- "live updates" --> APP
    DB -- "job finished or failed" --> NOTIFY
    NOTIFY --> PUSH
    PUSH --> APP
    FILES --> COMP
    COMP --> APP
    APP --> SUB
    SUB --> HOOK
    HOOK --> DB
    AUTH -- "account deleted" --> WIPE
    WIPE --> DB
    WIPE --> FILES
```

The diagram and the design rules below describe the development version, which includes pieces built for the next release
(subscriptions and in-app account deletion).

Design rules that run through the code:

- **No keys in the app.** The app holds no AI keys and never calls an AI provider; every AI call is made by cloud functions, where the keys are kept as server secrets.
- **The server decides, the app displays.** The daily and monthly limits are checked on the server, in the same database transaction that claims the job. The app only mirrors the counters for display, and the database rules make those records read-only to the app.
- **Every chat request is authenticated.** The chat endpoint verifies the signed-in user's token on each call.
- **Jobs, not long requests.** Wallpaper generation is a queued job (pending, in progress, completed, failed, cancelled or quota exceeded) that is claimed once, rate-limited and retried, so a slow generation never depends on the phone staying open.
- **The image model never writes text.** Images are generated without text and the quote is typeset on the device, so the spelling is always right and the style is editable.
- **Rules in the database.** Usage and subscription records cannot be written by the app at all, and anything the database rules do not allow is denied by default.

## Tech stack

| Layer | Technology | Version |
|---|---|---|
| Mobile | Flutter (pinned in CI and `.fvmrc`) | 3.29.2 |
| Mobile | Dart SDK | ^3.5.4 |
| Mobile | FlutterFire: core, auth, Firestore, storage, messaging, analytics, Crashlytics | core 3.6 |
| Mobile | google_sign_in, sign_in_with_apple | 6.2 / 6.1 |
| Mobile | purchases_flutter (RevenueCat, in-app subscriptions) | 8.11 |
| Mobile | async_wallpaper, gal, share_plus | 2.1 / 2.3 / 10.1 |
| Mobile | image_picker, image_cropper | 1.2 / 11.0 |
| Mobile | google_fonts | 6.2 |
| Mobile | flutter_local_notifications | 18.0 |
| Mobile | in_app_review | 2.0 |
| Mobile | country_code_picker, phone_numbers_parser | 3.0 / 8.3 |
| Backend | Cloud Functions for Firebase, Python (HTTPS endpoint, job worker), in a container | Python 3.13 |
| Backend | Cloud Functions for Firebase, Node.js (job notifications, subscription webhook, account-data deletion) | firebase-functions 4.5, Node 18 to 23 |
| Backend | Cloud Firestore with security rules; Cloud Storage; Cloud Messaging | - |
| Search | sentence-transformers (all-MiniLM-L6-v2) and FAISS (CPU) | 2.2+ / 1.7+ |
| AI | Anthropic Claude (text); Replicate-hosted image models (FLUX), selectable by configuration | - |
| Tests | flutter_test, integration_test (app); unittest (Python); node:test (Node) | - |
| Builds | GitHub Actions; fastlane to TestFlight; Firebase CLI deploys | - |

## How we build

Mindset Fuel is built by Solidev Electrosoft with an AI-assisted team. Each team member is an AI with one role:

- **Asha**, AI project manager
- **Arjun**, AI developer: picks up a ticket and opens a draft pull request
- **Kabir**, AI pull request reviewer
- **Meera**, AI tester
- **Naina**, AI growth lead

A person, Davinder, approves and merges every change. Nothing reaches production without that approval.

Every pull request to the app repository runs static analysis and the test suite in GitHub Actions.

Team activity: https://github.com/erdavinder2307/ai-team-stats

## Sample module

[`sample/`](sample/) holds one small, self-contained Dart module: a **daily pick**, a "one item a day" chooser.
Give it a list and it returns one item per calendar day: the same item all day, every item once per cycle in a new
order each cycle, and never the same item two days in a row. It is a pure function of the wall clock, with no storage and no timers,
so a phone that was suspended for days still shows the right item the moment it wakes, and it reports the exact
instant the next pick begins so an app can schedule a notification for it.
35 unit tests. Written fresh for this showcase; it is generic and is not product code.

```bash
cd sample
dart pub get
dart test
```

## License

The code in `sample/` is released under the [MIT License](LICENSE).
Mindset Fuel itself, its name, design and source code, is proprietary to Solidev Electrosoft and is not covered by this license.
