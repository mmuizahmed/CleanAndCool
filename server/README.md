# MongoDB rehearsal API

For a single supervised adult demo on one trusted computer. Node 22+ and a running MongoDB database are required. From the server directory run:

```sh
npm install
npm test
node -e "require('fs').copyFileSync('.env.example','.env',require('fs').constants.COPYFILE_EXCL)"
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

Put the generated value in the local `.env` as `DEMO_TOKEN`. Set `MONGODB_URI` including the demo database name. Never commit that file. Run `npm start` and check `http://127.0.0.1:8787/health`. For a USB Android demo run `adb reverse tcp:8787 tcp:8787` and allow loopback HTTP only in the debug build. Flutter web should use localhost. No public hosting.

- Send `Authorization: Bearer <demo token>` on every API request, with `Content-Type: application/json` for writes. Keep MongoDB and Gemini credentials exclusively on the server.
- GET `/api/demo` returns `{"version":0,"state":null}` initially. PUT `/api/demo` with that version and the full `Store.snapshot()` as state. A successful write returns the next version and normalized state. One document, max 6 MiB per request. Preserve the active local user on restore. On 409, read again and review before replacing local edits. Never blindly replay or overwrite. Avoid uploading the change event triggered by restore.
- Optional POST `/api/analyze` with `{"photo":"<raw base64 JPEG>"}` returns `{"suggestion":"PET, cardboard"}` or an error with no labels. Set both `GEMINI_MODEL` (model ID only) and `GEMINI_API_KEY` to enable it. Only use clean, cropped, non-personal demonstration images without EXIF or personal details, max 1.5 million base64 characters. Never use AI as safety approval. On failure keep manual reporting enabled.
- The token gates access to the demo. Anyone with it can replace the whole snapshot. Roles, history and weighing are simulated. No production authentication, adversarial state-transition checks or reward payments. Use synthetic records only. Clear the demo database and local cache after judging.

The automated test uses a collection double and real loopback HTTP. To check live persistence, save a snapshot, restart Node and confirm GET returns the same version and receipt.

## Flutter round trip on a disposable database

Use a local MongoDB instance and the ignored `.env` described above. Keep the regular API stopped during this check. From the repository root, create a second ignored file named `server/.env.flutter.json` with only `API_BASE` set to `http://127.0.0.1:8787` and `DEMO_TOKEN` set to the same temporary value as the server. Never copy the MongoDB URI or Gemini configuration into that file.

In a first terminal, run the single-use test service. Choose a fresh numeric suffix for each pair of tests.

```sh
cd server
node --env-file=.env rehearsal.mjs cc_test_123456
```

In a second terminal, at the repository root, run the save phase.

```sh
flutter test --dart-define-from-file=server/.env.flutter.json --dart-define=REHEARSAL_PHASE=save test/integration/live_demo.dart
```

Restart the test service with the same database name, then run the restore phase.

```sh
flutter test --dart-define-from-file=server/.env.flutter.json --dart-define=REHEARSAL_PHASE=restore test/integration/live_demo.dart
```

The service closes after the successful write or read. Restore checks the stale-write conflict, accented landmark, rejected grams, active user and 190 XP receipt. Remove the disposable database after testing.

## Rehearsal controls

Start the regular service with `npm start` in this directory. From the sibling runner described in [the setup guide](../INSTRUCTIONS.md), add `--dart-define-from-file=PATH_TO_THE_PRIVATE_JSON` to `flutter run -d chrome`. Only run this build on the trusted rehearsal computer. Omit the flag for local-only mode.

Tap the avatar in Map or Profile for Save demo and Restore demo. Both are explicit actions. The v1 service saves the reports and bag ledger. Safety stops, verification-day streak history and site rechecks are device-only and stay associated with matching reports when restoring. Reset clears the device copy. Temporary Circle reactions and notes stay in the current session.
