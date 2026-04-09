# Pathly App Store Launch Checklist

Assumption: public launch URLs will live on `https://pathly.app`. Update these if you use a different domain before submission.

## Binary and Product

- [x] Debug build passes
- [x] Release build passes
- [x] Turkish localization is bundled
- [x] Privacy manifest is bundled
- [x] Visible demo tooling is removed from the production settings experience
- [x] iPhone orientation is portrait-only
- [ ] Test on at least one real iPhone in English
- [ ] Test on at least one real iPhone in Turkish
- [ ] Verify onboarding, language switch, reset flow, plan generation, and session logging on-device

## App Store Connect

- [ ] Set primary category to `Education`
- [ ] Add app name, subtitle, keywords, and description
- [ ] Add localized metadata for English and Turkish
- [ ] Add required iPhone screenshots for the device classes you plan to support
- [ ] Add support URL
- [ ] Add privacy policy URL
- [ ] Complete App Privacy questionnaire
- [ ] Add review notes describing that the app works fully offline and does not require login

## Recommended Metadata

- App Name: `Pathly`
- Subtitle (EN): `Adaptive Study Planner`
- Subtitle (TR): `Uyarlanabilir Ders Planı`
- Category: `Education`
- Age Rating: likely `4+`
- App Privacy: likely `Data Not Collected`

Note: `Data Not Collected` is an inference from the current codebase because the app stores data locally, has no login flow, and no network SDKs were found. Reconfirm this in App Store Connect before submitting.

## Suggested URLs

- Support URL: `https://pathly.app/support`
- Privacy Policy URL: `https://pathly.app/privacy`

## Release Notes Template

### English

`Pathly is now ready with a faster setup flow, a more focused Today experience, and Turkish language support.`

### Turkish

`Pathly artık daha hızlı bir kurulum akışı, daha odaklı Bugün deneyimi ve Türkçe dil desteğiyle hazır.`

## Final Submission Pass

- [ ] App icon looks sharp on device and in App Store Connect
- [ ] No clipped text in Turkish
- [ ] No empty states feel broken or incomplete
- [ ] No debug/demo wording appears in the production build
- [ ] URLs in metadata are live and public
- [ ] Build uploaded through Archive / Organizer without warnings that need action
