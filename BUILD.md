# Building & Running Iron Log

This machine only has the Command Line Tools installed, which can compile
Swift but cannot build or run an iOS app — you'll need the full Xcode app to
actually see Iron Log running. Here's how to get from this checkout to a
running app.

## 1. Install Xcode

Open the **App Store** app, search for **Xcode**, and install it (it's free,
but large — a few GB, budget 30–60 minutes depending on your connection).
Command Line Tools alone are not enough; the App Store install is required.

## 2. Open the project

Double-click `IronLog.xcodeproj` in this folder, or from Terminal:

```
open ~/iron-log/IronLog.xcodeproj
```

## 3. Set your signing team

1. In Xcode's left sidebar (the Project Navigator), click the top-level
   **IronLog** project icon, then select the **IronLog** target.
2. Go to the **Signing & Capabilities** tab.
3. Under **Team**, choose your personal Apple ID. If none is listed, click
   **Add an Account…** and sign in with any Apple ID — a **free** account is
   fine for everything built so far (nothing here requires a paid Apple
   Developer Program membership yet).

## 4. Run it

1. At the top of the Xcode window, pick a run destination: an iPhone
   Simulator (e.g. **iPhone 15**) is the easiest way to start — no physical
   device needed. To use your own iPhone instead, plug it in via cable and
   select it from the same menu (you may need to trust the computer on the
   phone and, on first run, trust the developer certificate under
   **Settings → General → VPN & Device Management** on the phone).
2. Press **⌘R** (or the ▶ Play button) to build and run.

The app is fully self-contained and offline — it seeds its own local data,
so it should run immediately with no further setup.

## 5. Regenerating the Xcode project

The project file (`IronLog.xcodeproj`) is generated, not hand-edited — it's
produced from `project.yml` by [XcodeGen](https://github.com/yonaskolb/XcodeGen),
which is bundled in this repo. If you (or a future Claude session) add or
remove Swift files and Xcode doesn't pick them up, regenerate with:

```
cd ~/iron-log
./.build-tools/xcodegen/bin/xcodegen generate --spec project.yml
```

This is safe to re-run any time; it just rebuilds the `.xcodeproj` from the
folder structure under `IronLog/`.

## 6. What's deferred (needs a paid developer account)

Two features are intentionally stubbed out because they require a **paid**
Apple Developer Program membership ($99/year) — Body composition auto-sync
via **HealthKit** and cross-device sync via **CloudKit**:

- **HealthKit**: Biometrics currently reads/writes through
  `IronLog/Biometrics/BiometricDataSource.swift`, backed by
  `MockBiometricDataSource.swift`. A real HealthKit-backed implementation can
  be swapped in later behind the same protocol.
- **CloudKit**: `IronLog/Persistence/PersistenceController.swift` has an
  `enableCloudKit` flag (currently `false`). Flipping it on and adding the
  iCloud entitlement enables sync — no Core Data model migration needed, the
  schema is already CloudKit-compatible.

Both are isolated behind clean seams, so enabling them later doesn't touch
the rest of the app.

## 7. Enabling AI plan regeneration (optional)

Settings changes (switching training program, adding equipment, logging a
limitation) call out to a small server-side proxy that talks to the Claude
API — the API key must never live in the app itself. To enable it:

1. Deploy `iron-log-proxy/` (see its own `README.md` for deploy steps —
   it's set up for Vercel).
2. Set the deployed URL as `baseURL` in
   `IronLog/Networking/ClaudeProxyClient.swift`.

Until this is configured, `baseURL` is `nil` and every proxy call is a
no-op — the app runs fully offline and all local changes still apply
immediately; you just won't get the AI-rebuilt plan text.
