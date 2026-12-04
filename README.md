<p align="center">
  <img src="docs/media/banner.jpg" alt="Mindset Fuel: turn what you are facing into a quote, an AI insight and a phone wallpaper" width="100%">
</p>

# Mindset Fuel

<p>
  <a href="https://apps.apple.com/app/id6757799330"><img alt="Download on the App Store" src="https://img.shields.io/badge/App_Store-Download-0D96F6?logo=apple&logoColor=white"></a>
  <img alt="iPhone and iPad" src="https://img.shields.io/badge/iPhone_%2B_iPad-000000?logo=apple&logoColor=white">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white">
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-DD2C00?logo=firebase&logoColor=white">
</p>

A chat app that turns what you are facing into a fitting quote, a short AI insight and a personalized wallpaper for your phone.

Made by Solidev Electrosoft, a small product studio in India: https://solidevelectrosoft.com

> This repository is a showcase. The product code is private. Here you will find what the product does,
> how it is built, how our team works, and one small open-source sample module.

## Get the app

- App Store (iPhone and iPad): https://apps.apple.com/app/id6757799330

Mindset Fuel gives inspirational and informational content only. It is not a medical or therapeutic app.

## Screenshots

Screenshots from the App Store listing.

<p align="center">
  <img src="docs/media/screenshots.jpg" alt="App screenshots" width="100%">
</p>

## What it does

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
- **Free and Premium plans.** Premium is a monthly or yearly auto-renewing in-app subscription that removes the free plan's wallpaper limits.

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
```

Design rule that runs through the code: the app holds no AI keys and never calls an AI provider directly; every AI call goes through the cloud functions, and wallpapers are queued background jobs, so a slow generation never depends on the phone staying open.

## Tech stack

| Layer | Technology |
|---|---|
| Mobile | Flutter and Dart |
| Mobile | FlutterFire: core, auth, Firestore, storage, messaging, analytics, Crashlytics |
| Mobile | google_sign_in, sign_in_with_apple |
| Mobile | purchases_flutter (RevenueCat, in-app subscriptions) |
| Mobile | async_wallpaper, gal, share_plus |
| Mobile | image_picker, image_cropper |
| Mobile | google_fonts, flutter_local_notifications, in_app_review |
| Mobile | country_code_picker, phone_numbers_parser |
| Backend | Cloud Functions for Firebase, Python (HTTPS endpoint, job worker), in a container |
| Backend | Cloud Functions for Firebase, Node.js (job notifications, subscription webhook) |
| Backend | Cloud Firestore with security rules; Cloud Storage; Cloud Messaging |
| Search | sentence-transformers (all-MiniLM-L6-v2) and FAISS (CPU) |
| AI | Anthropic Claude (text); Replicate-hosted image models (FLUX), selectable by configuration |
| Tests | flutter_test, integration_test (app); unittest (Python); node:test (Node) |
| Builds | GitHub Actions; fastlane to TestFlight; Firebase CLI deploys |

## How we build

Mindset Fuel is built by Solidev Electrosoft with an AI-assisted team. Each team member is an AI with one role:

- **Asha**, AI project manager
- **Arjun**, AI developer: picks up a ticket and opens a draft pull request
- **Kabir**, AI pull request reviewer
- **Meera**, AI tester
- **Naina**, AI growth lead

A person, Davinder, approves and merges every change. Nothing reaches production without that approval.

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
