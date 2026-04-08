# Pathly

Pathly is an offline-first iPhone study planner built with SwiftUI and SwiftData. The MVP includes onboarding, subject/topic/goal management, weekly availability, a deterministic planning engine, task lifecycle actions, automatic rescheduling, analytics, and demo data.

## Requirements

- Xcode 16+
- iOS 17+

## Run

1. Open [Pathly.xcodeproj](/Users/kaangullu/Desktop/Pathly/Pathly.xcodeproj) in Xcode.
2. Select the `Pathly` scheme.
3. Run on an iPhone simulator.

From Terminal, you can also build with:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project Pathly.xcodeproj \
  -scheme Pathly \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## MVP Notes

- Persistence is fully local via SwiftData.
- The planning engine generates today plus the next 7 days.
- Topic priority is based on weakness, urgency, recency, remaining work, missed-task history, and manual importance weight.
- Completing, partially completing, or skipping a task regenerates the future plan.
- Settings includes demo seeding, fresh plan generation, and a full reset path.
