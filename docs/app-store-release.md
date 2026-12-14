# App Store release checklist

## iOS 1.1 (5), local candidate

The December 14 comic artwork uses the full **Trivia Round Builder** name in the [product page header](../Screenshots/AppStore/Artwork/2026-12-14/Comic/trivia-header-3840x1646.png) and [search results image](../Screenshots/AppStore/Artwork/2026-12-14/Comic/trivia-search-1920x1280.png). The [mascot icon](../Screenshots/AppStore/Artwork/2026-12-14/Comic/trivia-icon-1024.png) is in the app target and was verified in the signed debug build installed on the iPhone 17 Pro. All three exports are opaque sRGB PNGs. The artwork is local. Check the placement previews in App Store Connect before publishing.

Build 5 adds a spring for each new question card, a brief gold burst on correct answers, and animated Pass & Play handoffs and score reveals. Three and five correct answers in a row earn a badge without changing the score. Solo players can retry missed questions offline from the scorecard. The practice score stays separate from the original result and history.

All 39 core tests passed. On a physical iPhone 17 Pro with iOS 27.3 RC (24C65), build 5 passed a live Pass & Play game through the share sheet and a live solo round through missed-question practice and return to the original scorecard. The new motion respects Reduce Motion in code. A separate device walkthrough with Reduce Motion enabled is pending.

App Store Connect still has build 4 selected in the unsubmitted draft.

## iOS 1.1 (4)

Build 4 is selected in the 1.1 draft with automatic release enabled. App Store Connect shows **Add for Review**. The draft uses the cream and cobalt header, an icon adapted from the header’s quiz phone, five new screenshots per device, and a build 4 reviewer attachment. [App Store Connect draft](https://appstoreconnect.apple.com/apps/6843516404/distribution/ios/version/inflight)

Build 4 uses cream and ivory in Light Mode and deep navy in Dark Mode, with cobalt controls, teal accents, sage correct-answer feedback, and gold progress. The launch and welcome artwork use the same quiz phone as the app icon.

- **Dark Mode:** Physical iPhone 17 Pro, iOS 27.3 RC (24C65). The live Pass & Play flow passed through the handoff, answer feedback, scorecard, and system share sheet. [Screenshots](../Screenshots/AppStore/1.1-4/iPhone-17-Pro)
- **Light Mode:** 13-inch iPad Pro (M5) simulator, iPadOS 27.0 (24A434). The same flow passed after retrying the live service request. [Screenshots](../Screenshots/AppStore/1.1-4/iPad-Pro-13-inch)
- **App Review video:** The attached Dark Mode walkthrough shows the home menu and Pass & Play through the scorecard on the physical iPhone.

## iOS 1.1 (3)

Build 3 was uploaded, processed, and selected in the 1.1 draft on December 14, 2026. The draft is **Prepare for Submission**, with automatic release selected and **Add for Review** available. The release was built from the working tree based on commit `75d3fe4`, with local 1.1 source, assets, and version settings. Xcode 27.2 exported the signed App Store IPA. [App Store Connect draft](https://appstoreconnect.apple.com/apps/6843516404/distribution/ios/version/inflight)

Version 1.1 adds Pass & Play, review of missed solo questions, local round history and personal bests, sharing from either scorecard, optional answer haptics in the home menu, and a clay artwork theme, app icon, launch screen, and first-run welcome.

| Check | Result |
| --- | --- |
| Swift core tests | 36 passed. |
| Physical iPhone 17 Pro | iOS 27.3 RC (24C65). Build 3 passed first launch, home menu, live Pass & Play handoff and answer flow, final scorecard, and native share sheet. |
| 13-inch iPad Pro (M5) simulator | iPadOS 27.0 (24A434). Build 3 passed the same walkthrough from welcome through the share sheet. |
| Store screenshots | Five new screenshots saved in each draft slot. [iPhone](../Screenshots/AppStore/1.1-3/iPhone-17-Pro) · [iPad](../Screenshots/AppStore/1.1-3/iPad-Pro-13-inch) |
| Reviewer attachment | The saved 51-second physical iPhone walkthrough shows launch, welcome, the home menu, and a live Pass & Play game through the scorecard. The saved notes name the hardware, OS, and build and give solo and Pass & Play steps. |

Device QA verified the haptics control in the menu. The UI runner cannot measure vibration. Dedicated VoiceOver, large text, narrow iPad windows, and network recovery checks were outside this walkthrough.

## iOS 1.0 (2)

Trivia Round Builder uses bundle ID `GetRight.Trivia.StefanBayne` and SKU `trivia-ios`. App Store Connect processed build 2 on December 9, 2026. Build 2 is attached to version 1.0, with five current iPhone screenshots, five current iPad screenshots, updated listing copy, and updated review notes. App Store Connect shows **Ready for Distribution** for version 1.0 with build 2. App Review is complete and automatic release is selected. The build 1 submission was removed. [App Store Connect version](https://appstoreconnect.apple.com/apps/6843516404/distribution/ios/version/deliverable)

Release source is commit `1eea10a` on `master`. The signed App Store IPA exported with Xcode 27.2 and the iOS 27.2 SDK. Its bundle includes `PrivacyInfo.xcprivacy` and targets iPhone and iPad. The legacy cartoon artwork was removed.

- Start Quick Play from the home card or build a round by topic, difficulty, format, and length.
- See the correct answer after each question and the score at the end. Replay with the same settings or edit the round.
- Find the optional practice question under **Help → How to play**.
- If Open Trivia DB limits requests, the retry screen shows when to try again.

## Build and review checks

- Archive version 1.0 (2) from the release source commit. Check distribution signing, export compliance, `PrivacyInfo.xcprivacy`, and removal of the legacy `TandJ` artwork.
- Run a live round and check the optional practice question, answer feedback, scorecard, and replay on the physical iPhone. Verify iPad layout, large text, VoiceOver, Reduce Motion, and recovery for unavailable settings or a slow connection.
- Keep the build 2 screenshots in the version draft. The new sets replace the build 1 screenshots. [Apple screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- The published App Privacy label reads **Data Not Collected**. The support and privacy policy links in App Store Connect resolve to the renamed public repository. [App Privacy](https://appstoreconnect.apple.com/apps/6843516404/distribution/privacy)
- The lavender header is saved in the draft. The deck and checkmark are fully visible in Apple's iPhone and iPad previews. [Header PNG](../Screenshots/AppStore/1.0-2/trivia-product-page-header.png)
- The previous reply to Apple under Guideline 2.1 showed build 1. The new build 2 walkthrough is saved under **App Review Information → Attachment**, and the **Notes** identify the build, device, and OS.
- The existing release draft uses automatic release after approval. Verify the draft and attached recording before adding the version for review. [Apple submission steps](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/)

## Build 2 QA

| Check | Result |
| --- | --- |
| Swift core tests | 22 passed |
| Physical iPhone 17 Pro | iOS 27.3 beta 3 (24C5058a). Installed and launched build 2. Passed practice, a live three-question round, answer feedback, scorecard, and editing the completed round. |
| 13-inch iPad Pro (M5) simulator | iPadOS 26.5. Passed the same flow in portrait. At the largest Dynamic Type size in landscape, the builder scrolled to the length presets and updated the summary after selecting 20 questions. |
| Current listing screenshots | Captured and inspected five screens per device. [iPhone](../Screenshots/AppStore/1.0-2/iPhone-17-Pro) · [iPad](../Screenshots/AppStore/1.0-2/iPad-Pro-13-inch) |
| Still to check | VoiceOver, Reduce Motion, iPad narrow windows, and recovery for unavailable settings or a network failure. |

The attached `Trivia-Round-Builder-App-Review-iPhone-iPad-1.0-2.mp4` shows build 2 on both device sizes. The first 49 seconds show a physical iPhone 17 Pro running iOS 27.3 RC (24C65). At 0:49, the 13-inch iPad Pro (M5) simulator walkthrough begins on iPadOS 26.5. Both clips show launch, the practice question, round setup, live answer feedback, and the scorecard. Apple listed iOS 27.2.1 as the latest public release at capture time. [Apple software releases](https://support.apple.com/en-us/100100) · [iOS 27.3 RC](https://developer.apple.com/news/releases/release-20261207g/)

## Store description draft

Start a 10-question quiz from Quick Play or build a round around a topic you want to explore. Choose 1 to 50 questions, pick a difficulty, and play multiple choice, true or false, or a mix of both.

See the correct answer after each question and your score at the end. Play again with the same settings or change your round. The optional practice question under Help works offline. Live rounds use Open Trivia DB and need an internet connection.

## App Review notes draft

Trivia Round Builder is a free general-knowledge game for people who want to play a quiz or customize it by topic, length, difficulty, and format. The app requires no account, credentials, or sample files.

From launch, tap **Quick Play** for a 10-question mixed round. To try a shorter round, tap **Build a round**, enter **3** for the question count, tap **Done** on the keyboard, and tap **Start round**. Choose an answer, tap **Next question**, and tap **See results** after the final answer to open the scorecard. Open **Help → How to play** for an offline practice question.

Live rounds require an internet connection. Open Trivia DB supplies the topics and questions over HTTPS. Its API data is available under Creative Commons Attribution-ShareAlike 4.0. The source and license are linked under **Help → About Trivia**. If the service limits requests, the app shows a countdown until retry is available.

The initial store release is configured for the United States. Gameplay and question selection do not vary by region. The app has no user submissions, subscriptions, or in-app purchases.

[Open Trivia DB configuration and license](https://opentdb.com/api_config.php) · [Support](https://github.com/GetRighhttt/Trivia-Round-Builder/blob/master/docs/support.md) · [Privacy policy](https://github.com/GetRighhttt/Trivia-Round-Builder/blob/master/docs/privacy-policy.md)
