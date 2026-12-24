# Clean & Cool • Working agreement for Codex

Read INSTRUCTIONS.md, docs/MVP.md, docs/UI.md, docs/CONTRACT.md and docs/DEMO.md. Inspect lib/main.dart, lib/core/store.dart and your feature before writing. Follow the assigned role prompt. The goal is one coherent Flutter Material 3 phone app with a Node + MongoDB demo service. Preserve the checked-in shell and working changes. Never generate a second app in the checkout.

## Parallel work

- Work on one feature branch. Check git status, remotes and upstream before editing. Never reset a contributor’s work, force push, commit credentials or merge on behalf of the lead.
- Keep changes inside your feature directory and its matching test directory. One integration lead owns main.dart, core, server, dependencies, lockfiles and platform runners. No feature may edit another feature. Use the Store API, never write its maps directly. Coordinate necessary contract changes through the lead.
- When asked to delegate and support exists, give one agent UI and another tests or logic in separate files. Assign a read-only review if useful. Keep a single parent responsible for consistency, running checks and the final diff. If delegation is unavailable, do those steps sequentially. Keep shipping while agents work.
- All pages keep the existing named store and go arguments. The parent owns navigation, SafeArea, app bar and theme. Use go(0..3) for tab switches. Reuse AppColors. One primary action per screen. Use real accessible controls, scroll and keyboard handling.
- This is an adult, single-device rehearsal. Demo identity switching is not authorization. Use controlled props. Never label simulations as live, ship credentials, expose a real user, treat AI as a safety authority or reward a photo. Keep MongoDB and Gemini keys server-only.
- Implement the smallest connected path before polish. No repo-wide reformat, migration, generated platform files, dependency upgrade or new state framework. If another screen is unfinished, exercise yours by arranging Store state in a test. Do not create a parallel data source.

## Exit criteria

Run flutter pub get, format only owned paths with dart format, analyze, test your feature and run the shared suite. Check a small Android viewport, denied permissions where relevant, empty state, error and repeated taps. Inspect the staged diff. Report actual pass/fail/blocked checks with the exact blocker. Deliver the branch, concise commit and PR summary with reproduction steps. No unsupported claims about features, data, deployment or tests.
