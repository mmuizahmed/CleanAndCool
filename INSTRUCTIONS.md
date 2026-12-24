# Start from the same Flutter project

Use Flutter stable with Dart 3.5+ and Git. The starter contains shared Dart code and feature placeholders. Local storage keeps a rehearsal usable without a network. Use demo images only. The MongoDB service is for this controlled demo. No production accounts or real payouts.

## Each contributor

Use a separate local checkout or a Codex environment connected to this repository. If it is already open, skip cloning. Replace ROLE with the branch in your private prompt. In an already-created feature branch, stay on it.

```sh
git clone https://github.com/mmuizahmed/CleanAndCool.git
cd CleanAndCool
git fetch origin
git switch -c ROLE origin/main
flutter --version
flutter pub get
flutter test
```

Install Flutter on the build laptop first if missing. A cloud agent without Flutter can still implement and write tests. It must tell the lead which checks were blocked. Only the lead commits the chosen pubspec.lock. Keep generated runner changes outside the repo.

## Launch without overwriting shared files

Use the checked-in package directly for analyzer and widget tests. For an Android or browser runner, create a sibling project once, then replace its generated lib and pubspec with this repo’s copies. Run these from the repo root. Repeat the copy after each merge.

**Windows PowerShell**

```powershell
flutter create --platforms=android,web --project-name clean_and_cool ../cc_runner
Copy-Item -Path ./lib,./pubspec.yaml -Destination ../cc_runner -Recurse -Force
Set-Location ../cc_runner
flutter pub get
flutter run -d chrome
```

**macOS or Linux**

```sh
flutter create --platforms=android,web --project-name clean_and_cool ../cc_runner
cp -R lib pubspec.yaml ../cc_runner/
cd ../cc_runner
flutter pub get
flutter run -d chrome
```

Use flutter devices and flutter run -d DEVICE_ID for Android. Add android.permission.INTERNET, ACCESS_COARSE_LOCATION and ACCESS_FINE_LOCATION as uses-permission entries above application in the runner’s android/app/src/main/AndroidManifest.xml. Use gallery and manual pin when GPS/camera is unavailable. Prefer a debug build on a device already working. Use HTTPS for remote service access. Do not weaken device-wide network settings. Keep the Chrome mobile viewport as a backup.

## Deliver

1. Stage only files you own by path. Use git diff --cached --stat and git diff --cached --check. Keep secrets and personal test media out.
2. Commit and push your own branch with git push -u origin HEAD. Open a PR to main with screenshots if available, tests run, limitations and a one-minute test path. Never push to main from a feature branch.
3. Lead reviews each diff, integrates one at a time, then runs flutter analyze and flutter test in the checkout. Recopy the merged lib into the runner, restart and rehearse docs/DEMO.md.
4. If a build breaks, isolate the failing PR, have its owner fix that branch and preserve the last running build. No force pushes. The last ten minutes belong to rehearsal.
