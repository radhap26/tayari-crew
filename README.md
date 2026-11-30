# Tayari Crew — Kenya Airways crew mobility & delay-prediction app (Flutter + Firebase, iPhone)

**Features:** Google sign-in (+ email backup) · Dashboard (next flight, on-time / delayed / delay-risk counts) · bottom navigation ·
Schedule (Upcoming / **New updates** / **Previous**) · KQ flight delay predictions · Notifications for predicted and confirmed
on-time / delay · Cloud Firestore (live, real-time).

## What is tested and what is not — read first
| Part | Status |
|---|---|
| All Dart files | Pass a Dart **syntax** parse (0 errors). **Not compiled** (no Flutter SDK where this was written) → expect to fix a few small compile errors on first build; send them to Claude. |
| Firebase / Google sign-in / iPhone install | **Not run by the author** — follows the official FlutterFire flow; the iOS config steps below are where most problems happen. |
| Real push notifications when the app is closed | **Not included.** Needs a paid Apple Developer account (APNs key) + FCM. This app shows live **in-app** alerts (banner + Alerts tab + badge) driven by Firestore real-time listeners. |

## Timeline (be realistic)
Xcode download 30–90 min · first iPhone build 10–25 min · Firebase setup 20 min. **Start step 1 immediately.**

---
## 1. Start now: Xcode (needed to put any app on an iPhone)
App Store → search **Xcode** → Get. (~10 GB+.) Keep going with step 2 while it downloads.

## 2. Install tools (Terminal)
```bash
# Homebrew: skip if `brew --version` works (else install from https://brew.sh)
brew install --cask flutter
brew install cocoapods
brew install node
npm install -g firebase-tools
dart pub global activate flutterfire_cli
echo 'export PATH="$PATH":"$HOME/.pub-cache/bin"' >> ~/.zshrc && source ~/.zshrc
```
After Xcode finishes installing:
```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
sudo xcodebuild -license accept
flutter doctor        # Flutter, Xcode, CocoaPods must be OK. Android/Chrome warnings can be ignored.
```

## 3. Firebase console (https://console.firebase.google.com)
1. **Add project** → name it `tayari-crew` (disable Analytics, it is not needed).
2. **Build → Authentication → Get started → Sign-in method**: enable **Google** (choose your email as support email) **and Email/Password**.
   > Enable Google **before** step 5, otherwise the iOS config file will not contain the Google client ID.
3. **Build → Firestore Database → Create database** → any region → start in **production mode**.
4. Firestore → **Rules** tab → replace everything with the contents of `firestore.rules` → **Publish**.

## 4. Create the Flutter project and drop in the code
Unzip this folder into `~/projects` (so you have `~/projects/tayari_crew`), then:
```bash
cd ~/projects
flutter create --org com.radha.tayari --project-name tayari_crew --platforms=ios tayari_crew_app
cd tayari_crew_app
cp -R ../tayari_crew/lib/. lib/
cp ../tayari_crew/pubspec.yaml pubspec.yaml
rm -f test/widget_test.dart
flutter pub get
grep -m1 PRODUCT_BUNDLE_IDENTIFIER ios/Runner.xcodeproj/project.pbxproj     # note your bundle id
```

## 5. Connect Firebase + iOS settings
```bash
firebase login
flutterfire configure --platforms=ios      # pick your tayari-crew project; it registers the iOS app and writes lib/firebase_options.dart
```
Then:
1. Check `ios/Runner/GoogleService-Info.plist` exists. Find the Google URL scheme:
   ```bash
   grep -A1 REVERSED_CLIENT_ID ios/Runner/GoogleService-Info.plist
   ```
   If that prints nothing, the file was created before Google sign-in was enabled: in Firebase console → Project settings → your iOS app → download `GoogleService-Info.plist` again and replace the file.
2. Open `ios/Runner/Info.plist` in VS Code and paste item **1)** from `ios_snippets/Info.plist.additions.xml` just before the last `</dict>`, replacing the placeholder with your REVERSED_CLIENT_ID value.
3. Open `ios/Podfile` and make sure the first lines say `platform :ios, '13.0'` (uncomment/edit it; a higher number such as 15.0 is also fine).

## 6. Xcode signing + iPhone preparation
1. `open ios/Runner.xcworkspace` → click **Runner** (blue icon) → target **Runner** → **Signing & Capabilities** → tick *Automatically manage signing* → **Team**: Xcode → Settings → Accounts → add your Apple ID → choose *Personal Team*.
   (If it says the bundle id is unavailable, change it to something unique, then rerun `flutterfire configure --platforms=ios` and redo the URL scheme in step 5.)
2. iPhone: connect with a **data** USB cable → tap **Trust** on the phone.
3. iPhone: Settings → Privacy & Security → **Developer Mode → On** (phone restarts) → confirm after restart.

## 7. Run on the iPhone
```bash
flutter devices                       # find your iPhone id
flutter run -d <your-iphone-id>       # first build is slow (CocoaPods + Firebase) – be patient
```
First launch only: iPhone → Settings → General → **VPN & Device Management** → your Apple ID → **Trust**, then run again.
Before the defence build a standalone copy: `flutter run -d <id> --release`.

## 8. Test every feature (also your demo script)
1. Login screen → **Continue with Google** (or email → *Create account*).
2. Dashboard is empty → **Load sample KQ schedule**. You now see: counts (On time / Delay risk / Delayed), Next flight card, Upcoming list.
3. **Schedule** tab → *Upcoming* · *New updates* · *Previous*.
4. **Predictions** tab → delay % per upcoming flight, with reasons and the data source.
5. **Profile → Demo controls** → choose KQ202 → **Predict delay**: a banner drops down live, Alerts tab badge appears, Home shows *Delay predicted 82%*.
6. **Confirm delay +45** → "Delay confirmed" banner, chip becomes *Delayed +45 min*, Schedule → New updates gets "KQ202 retimed".
7. **Confirm on time** → green *On time*.
8. Show Cloud Firestore in the browser: change a flight's `status` field → the phone updates instantly (real-time sync).

## 9. Mirror the iPhone for the defence (QuickTime, built into the Mac)
Connect + unlock the iPhone → QuickTime Player → **File → New Movie Recording** → click the **▾** next to the record button → Camera: **your iPhone** → share *that QuickTime window* in the meeting (keep your camera on).
Before the call: iPhone Auto-Lock → Never, charge both devices, Mac set not to sleep, close other apps, rehearse once.

## 10. Optional: connect the real ML model (Random Forest from the earlier backend)
1. Start the backend (earlier `ml_service` folder, venv active): `python -m uvicorn main:app --host 0.0.0.0 --port 8000`
2. Phone and Mac on the same Wi-Fi (if the venue Wi-Fi blocks devices, turn on the iPhone **Personal Hotspot** and join the Mac to it).
3. Mac IP: `ipconfig getifaddr en0`
4. Paste item **2)** from `ios_snippets/Info.plist.additions.xml` into `Info.plist` too.
5. Run: `flutter run -d <id> --dart-define=ML_URL=http://<mac-ip>:8000`
6. Predictions tab now shows **Run ML model now**: it sends each upcoming flight to the model, saves the result to Firestore and raises a notification if the risk crosses 65%. Cards then say *Source: ML model (Random Forest)*.

## 11. Plan B if the iPhone build will not work in time
Web app in the iPhone's Safari (not native — say so): `flutter create --platforms=web .` → `flutterfire configure --platforms=ios,web` →
`flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080` → open `http://<mac-ip>:8080` in Safari → sign in with **email** (Google web login needs extra setup). Mirror with QuickTime as above.

## 12. Troubleshooting
* `flutterfire: command not found` → run the `export PATH...` line from step 2 again.
* Pod / CocoaPods errors → `cd ios && pod repo update && pod install`, then run again. A "minimum deployment target" message → raise `platform :ios` in the Podfile.
* "No valid code signing" / "Failed to register bundle identifier" → step 6.1.
* App installs but will not open ("Untrusted developer") → step 7 trust setting.
* Google button crashes/does nothing → URL scheme missing or wrong (5.1–5.2), or the plist lacks CLIENT_ID (redownload after enabling Google).
* Dashboard shows "Firestore permission denied" → publish the rules (3.4) and make sure you are signed in.
* `keychain-error` appears only on the iOS *simulator*; use the real phone.
* Any Dart compile error → copy the full red text and send it to Claude.

## 13. What to say honestly at the defence
* The sample flights, updates and notifications are **illustrative sample data**; the Predictions screen labels each prediction's source (*Sample data / Demo control / ML model*).
* "Demo controls" simulate Operations Control and the prediction engine for a live demonstration.
* Alerts are **in-app and real-time** (Firestore listeners). True background push needs an Apple Developer Program account + APNs/FCM (next step).
* Firestore rules are prototype-level (any signed-in user can write flights/notifications); production needs role-based rules.
* The ML model in the earlier backend is trained on **synthetic** data until real BTS data is processed.
