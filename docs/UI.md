# Mobile design • Clean & Cool

![Four reference screens, including the two demo weather scenarios](ui-reference.svg)

Treat this as a visual handoff. The actual Flutter shell supplies the title, Demo menu and tab bar once. Put the bag timeline under Rewards → My bag, reached from My work. Do not duplicate the illustrated headers, page numbers or fake phone frames in the app.

## Layout system

| Element | Implementation |
| --- | --- |
| Phone | Design at 390 × 844. Check 360 × 740 and text scaling. SafeArea is in the shell. Use a scrollable body and keyboard padding, no fixed full-screen heights. On wide displays center content at 520 logical pixels. |
| Rhythm | 20 horizontal gutter, 8 between related items, 16 card padding, 24 between sections. 18 radius cards with 1 px line, 14 radius buttons, 48 minimum targets. |
| Type | System sans offline. Use Manrope only when bundled centrally. 28/34 bold page headline, 18/24 bold section titles, 16/22 body and actions, 13/18 metadata, 40/46 XP. Tabular weight values, aligned decimals. |
| Identity | A single leaf, pin and breeze gesture. Use outlined Material icons, geometric street patterns and an occasional saffron medal. No remote fonts, decorative hero illustrations or new logo in each tab. |
| Motion | A 180 ms state fade, modest receipt reveal and visible pressed states. Respect reduced animation. No intro waiting screen. |

Use AppColors from lib/core/theme.dart. Paper #F6F8F5, ink #102F32, muted #536963, white cards, line #DDE6E1. Primary emerald #006B54 with white text. Mint #E0F5EA with dark text for approved states. Saffron #FFBD48 with ink for positive accents. Alert #A33720 on pale peach. Pair status with words and icons. Avoid light text on yellow.

## Screen checklist

1. **Explore.** Heat banner above the fold. Water and Shade each get an actionable card with landmark, distance and checked time. Show the sample map and an accessible equivalent list. Demo warning and a separate cooler rehearsal must never appear active simultaneously. Mission card opens its context and links to My work.
2. **Report.** Photo area with Retake, location and editable pin, landmark, note, optional Analyze and one Submit report action. Only request permissions on tap. On blocked GPS retain the photo. On failure preserve the draft. On success show pending review.
3. **My work.** Newest reports first. Display role and status, safety review, approved handoff point and lead. Pick one relevant next action. Claim mission, Join team, Get my bag, Mark done, Verify site are distinct steps. Show a clear stop reason when disabled.
4. **Rewards.** My bag and Demo board are segments within the same tab. High-contrast code, QR when available, timeline, manual code entry, accepted grams and confirmation. Receipt shows accepted kg, rejected kg and XP per material. No money. A disabled button needs a reason, such as “Join a mission to get a bag.”
5. **Recovery.** Show progress during writes, retry network failure, handle empty data and announce success. Never put the only error in a disappearing snackbar. Check dark keyboard, blank photo, long landmark, stale data and accidental double taps.

The board is a controlled simulation. A personal account ID, home pin or face must never appear on a printed label or public share card.
