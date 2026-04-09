# Pathly Final Submission Pass

This is the fastest end-to-end pass to run right before you upload Pathly to App Store Connect.

Assumption: your public pages will be:

- `https://pathly.app/privacy`
- `https://pathly.app/support`

Update those URLs if your real domain is different.

## Last 15 Minutes

### 1. Open the production build

- Install the latest build on a real iPhone
- Launch the app fresh
- Confirm the app opens without placeholder or debug content

### 2. Run the 5-key smoke test

- Complete onboarding from scratch
- Create at least one subject and topic
- Generate the first plan
- Log one study session
- Change the app language to Turkish and back to English

### 3. Check visual quality

- No clipped Turkish text
- No broken empty states
- No obvious spacing issues on smaller iPhones
- App icon looks sharp on the Home Screen

### 4. Check Settings

- Language switch works
- Reset confirmation appears correctly
- Reset returns the app to onboarding

### 5. Check metadata before upload

- App name is `Pathly`
- Subtitle is filled
- Support URL is live
- Privacy policy URL is live
- English screenshots are uploaded
- Turkish screenshots are uploaded if you localize the store listing
- App Privacy answers are complete

### 6. Archive and upload

- Product > Archive
- Validate archive
- Upload to App Store Connect
- Fix any upload warning that is not clearly safe to ignore

## Suggested Review Notes

Use something close to this in App Review notes:

`Pathly is an offline-first study planner for students. The app does not require account creation or sign-in. All user-entered study data is stored locally on-device. Core flows to review: onboarding, creating subjects/topics, generating a plan, logging a study session, switching app language between English and Turkish, and resetting local data from Settings.`

## Stop-Ship Checklist

Do not submit if any of these are still true:

- A debug or demo label appears in the production build
- Turkish text is visibly cut off
- The privacy policy URL is not public
- The support URL is not public
- The first-run onboarding can be bypassed into an empty broken state
- The app crashes after reset or language change

## After Upload

- Wait for processing to finish in App Store Connect
- Fill `What’s New`
- Double-check screenshots on the product page preview
- Re-read the App Privacy form one more time before submission

## Recommended “What’s New”

### English

`Pathly is launching with a faster setup flow, a more focused Today experience, adaptive planning improvements, and Turkish language support.`

### Turkish

`Pathly; daha hızlı kurulum akışı, daha odaklı Bugün deneyimi, gelişmiş uyarlanabilir planlama ve Türkçe dil desteğiyle yayında.`
