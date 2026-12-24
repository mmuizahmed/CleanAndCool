# Integration contract • v1

The running starter is a single-device Flutter rehearsal. lib/core/store.dart is the authority for the local model. The server persists one versioned MongoDB snapshot for the demo. Flutter transport wiring belongs to integration. The server validates shapes and recalculates XP. This is not a multi-tenant production service or real authorization.

## Navigation and ownership

The root owns the four page constructors with named arguments Store store and ValueChanged<int> go. Use go(0) Explore, go(1) Report, go(2) My work, go(3) Rewards. The shell listens to Store via AnimatedBuilder. Never create a new Store in a tab. A modal may need its own listener. Use an existing reports row by id, re-read after await, and check mounted. Every operation returns a Future. Show a StateError message on a stale or invalid action.

| Resource | Writers | Readers |
| --- | --- | --- |
| hot, userId | Demo menu, Explore can pause | Every field action |
| Report evidence | Report | Explore and My work |
| Approval, claim, team, after photo | My work | Explore and Rewards |
| Bags, transfers and weights | Rewards | My work and receipt |
| Remote snapshot | Shell | One controlled rehearsal device |

## Records and transitions

- Top-level snapshot keys are hot (bool), userId (muiz or sara), reports and bags (arrays). Use store.snapshot() and await store.restore(state) only on a validated payload. Never add arbitrary fields to synchronized records. Store reset is local.
- Report keys: id, title, lat, lng, photo, note, ai, status, lead, members, after, createdAt. lat and lng are decimal numbers, members is a list of IDs, createdAt is UTC ISO 8601. photo and after are small raw base64 JPEG strings without URI prefixes. Empty strings mean no media on seeded entries. Never use a phone file path as shared media.
- report(title:, lat:, lng:, photo:, note:, ai:) returns a new id. A new report is pending. review(id,true) opens it. review(id,false) marks referred and unavailable to volunteers. claim(id) moves open to claimed, sets lead and first member. join(id) adds another volunteer once. done(id, afterPhoto) is lead-only and sets submitted. verifySite(id) sets verified. The demo reviewer is a simulated role. Verification concerns the site alone.
- Seed r1 is Café courtyard, open, 24.943 / 67.045. Reset starts hot with Muiz. Demo → End demo heat alert selects a separate cool scenario. Hot blocks claim, join, issue and done. Never imply that a real weather alert can be dismissed by volunteers.
- Bag keys: code, reportId, owner, status, pet, aluminium, cardboard, rejected, xp. issue(reportId,code) is for a member while claimed. Codes are CC- plus six digits, unique across users. Issue before marking done. advance(code) performs exactly one handover. Sequence issued → handed → transit → received. weigh(code, pet:, aluminium:, cardboard:, rejected:) finalizes once as weighed. Manual code entry is required even with QR.
- Enter accepted net grams as nonnegative integers. Subtract container weight before entry. Rejected grams count toward neither accepted mass nor XP. Floor each material independently. 2500 × 40 ~/ 1000 + 500 × 100 ~/ 1000 + 2000 × 20 ~/ 1000 = 190 XP. The owner's store.xp sums only weighed bags. No entry from the camera, AI or a second tap can add points.

## MongoDB and optional Gemini

See [service setup](../server/README.md). Use Node 22+, the official MongoDB driver and a dedicated test database. No Mongo URI or Gemini key in Flutter. The Flutter integration and report tabs use identical compile-time names API_BASE (no trailing slash) and DEMO_TOKEN (temporary local rehearsal token only). Never publish a token-bearing binary. Use explicit local-only mode when missing. Remove test data after the presentation.

| Call | Contract |
| --- | --- |
| GET /health | Local server availability only. |
| GET /api/demo | Bearer token. Read version and state. An empty collection returns version 0 and state null. |
| PUT /api/demo | Bearer token, JSON with version and state. Store the returned version. A 409 requires explicit conflict resolution. Never silently overwrite another edit. |
| POST /api/analyze | Same header, JSON with photo containing JPEG base64. Parse suggestion as display text only. No credentials, failed network or malformed output means manual review. |

Total request cap 6 MiB. Use tiny non-personal test images. Only send a cropped, re-encoded non-personal image with explicit consent. No location or identity is needed by Gemini. Use adult participants only. [Gemini terms](https://ai.google.dev/gemini-api/terms). No demo account offers secure permissions. Production needs authentication, role and transition checks, private media, audit history, abuse controls and independent review.
