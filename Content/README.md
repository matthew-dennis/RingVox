# RingVox tones — sourcing and pipeline

Every tone that ships in RingVox must be **public domain or self-made**, with a record in [`licenses.csv`](licenses.csv). App Review can ask for proof of rights (Guideline 5.2), and the app's credits screen is built from these records.

## Sourcing rules

**Allowed**
- **CC0** (public domain dedication) — e.g. Freesound with the CC0 license filter. Prefer reputable uploaders; skip anything that sounds like a movie, TV, game or brand sound.
- **US government works** — e.g. NASA, NOAA, National Park Service. Check each file's credit for third-party material; never use agency logos or imply endorsement.
- **Self-made** — synthesized, recorded or composed by you. You own these outright; simple tones (pings, blips, chimes, boings) can be synthesized in code or made in GarageBand.
- **Music** only if both the composition **and** the recording are public domain — or you record/synthesize your own performance of a public-domain piece.

**Not allowed**
- "Free" sites with their own licenses (e.g. Pixabay forbids standalone redistribution — which is exactly what a ringtone app does)
- CC BY-NC or any "non-commercial" license (RingVox has ads and purchases)
- Recognizable jingles, brand sounds or sound trademarks
- Anything you can't prove the license for

## Pipeline: source to app

1. **Find** a candidate (or make it).
2. **Check the license** against the rules above. If in doubt, skip it.
3. **Record it** in `licenses.csv` before editing: source URL, license, proof file, date.
4. **Save proof** — a screenshot of the license badge or government source page — in `Content/proof/` named `<tone-id>.png`.
5. **Edit for ringtones:**
   - under 30 seconds (iOS's ringtone limit); aim for 10–20s for ringtones, 1–3s for text/alert tones
   - clean start and end, short fade in/out, no silence at the start
   - consistent loudness across all tones
   - tones meant to sit under a voice: keep the speech range uncluttered so the announcer stays clear
6. **Export** as M4A (AAC), named `<tone-id>.m4a`.
7. **Add to the app** (tones library, section 3 of the TODO) and mark the row `in_app = yes`.

## Files

- `licenses.csv` — one row per tone (the launch list is pre-filled; fill in source details as you go)
- `proof/` — license proof screenshots (create when the first tone is sourced)
- Edited `.m4a` files go into the app's tones folder once the tones library exists
