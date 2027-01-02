# Hagemashi

Hagemashi (励まし, Japanese for "encouragement") is an iPhone and iPad app that offers encouragement for hard moments, in your own words.

## How it works

1. **Choose how you're feeling.** Start with the ready-made emotions, or add your own.
2. **See something from your collection.** When a feeling is positive, Hagemashi offers to save the moment instead. Save encouraging words, accomplishments, memories, values, sources of happiness and things you're grateful for, with photos if you like.
3. **Say whether it helped.** Hagemashi learns what helps with each emotion and shows it first more often.
4. **Finish when you're ready.** A short closing screen leaves you with the words that helped most.

Daily check-ins can remind you to pause, at times you choose.

## Privacy

There's no account, and Hagemashi doesn't send your entries, photos or ratings anywhere. They're stored in the app on your device, so deleting the app deletes them too.

## Finding support

Hagemashi isn't a substitute for professional care or a crisis service. If you or someone else is in immediate danger, call your local emergency number. To talk to someone, visit [Find A Helpline](https://findahelpline.com), which is also linked in the app.

## Running the app

You'll need a Mac with Xcode 27 and an iPhone, iPad or simulator running iOS or iPadOS 27 or later.

1. Clone this repository and open `Hagemashi.xcodeproj` in Xcode.
2. To use a physical device, choose your own team and a unique bundle identifier under **Signing & Capabilities**.
3. Choose a device or simulator, then click **Run**.

The app is built with SwiftUI and SwiftData, with no third-party dependencies. The learning uses Thompson sampling, in [`Helpfulness.swift`](Hagemashi/Helpfulness.swift).
