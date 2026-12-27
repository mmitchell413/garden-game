# The music of the gardens

Made on December 27, 2026 with ElevenLabs Music (`eleven_music_v2_5`), 90 seconds each, set to
instrumental, then finished by `tools/sounds/finish_tunes.py`. One take costs 675 credits.

Each garden has three tunes in one family of instruments, so that a place can be told by ear. By
day they take turns, with two to four minutes of garden sound between them. Night, the market and
the title keep tunes of their own. The old season tunes, `tune_spring` to `tune_winter`, are no
longer played.

## What we learned

- The model picks its own key. "E major, Spanish-flavored, soft tremolo" and "D major, dreamy" both
  came back in a minor key. "Bright major key throughout, simple major chords, no minor key" fixed it.
- Takes differ in loudness by up to 16 LUFS, and plucked notes stand far above the melody.
  Level them before use.
- Fiddle, harmonica and steel strings are bright, so their highs are turned down in the script.
- "Ends with a slow natural fade on a gentle chord" gives a real ending almost every time.

## Prompts

Every prompt ends with: "Begins softly, stays calm throughout, and ends with a slow natural fade on
a gentle chord. No vocals, no drums, no synths, no big build." Some also rule out one more thing:
heroic brass (`alpine_2`), yodeling (`alpine_3`), fast tremolo and flamenco (`seaside_2`), tango
(`seaside_3`). `lagoon_1` and `lagoon_3` rule out a drum kit instead of all drums.

| Tune | Prompt |
| --- | --- |
| `hollow_1` | Instrumental cozy acoustic chamber folk, 72 BPM, G major. A nylon-string guitar plays a simple, singable melody over soft fingerpicked guitar and a gentle plucked double bass, with a few warm clarinet answers. Sparse, tender, unhurried, plenty of space between phrases, small dynamic range, close intimate recording. |
| `hollow_2` | Instrumental cozy acoustic chamber folk in a slow gentle waltz, 66 BPM, C major. A mellow clarinet sings a simple, friendly melody over soft felt piano chords and light nylon guitar. Warm, homely, tender, unhurried, plenty of space between phrases, small dynamic range, close intimate recording. |
| `hollow_3` | Instrumental cozy acoustic chamber folk, 62 BPM, F major. A soft felt piano plays a slow, simple lullaby-like melody, joined by a warm cello and a few quiet nylon guitar notes. Peaceful, drowsy, affectionate, plenty of space between phrases, small dynamic range, close intimate recording. |
| `prairie_1` | Instrumental quiet Americana folk, 68 BPM, D major. A fingerpicked steel-string acoustic guitar in open tuning carries a slow, wide melody, with long soft fiddle notes and an occasional mellow dobro slide. Spacious, warm, wistful and peaceful, long pauses between phrases, small dynamic range, natural room sound. |
| `prairie_2` | Instrumental quiet Americana folk, 64 BPM, G major. A mellow, softly played harmonica carries a slow, lonesome but contented melody over gently fingerpicked steel-string guitar and warm upright bass. Open, peaceful, unhurried, long pauses between phrases, small dynamic range, natural room sound. |
| `prairie_3` | Instrumental quiet Americana folk in slow three-four time, 72 BPM, A major. A tender solo fiddle plays a simple old-time waltz melody, answered by soft clawhammer banjo played gently and slowly, over warm acoustic guitar. Sweet, nostalgic, peaceful, space between phrases, small dynamic range, natural room sound. |
| `mossy_1` | Instrumental hushed Celtic-tinged chamber folk, 60 BPM, D dorian. A small lever harp plays slow rippling patterns under a breathy low wooden flute melody, with soft sustained cello beneath. Dreamy, deep, gentle and still, warm rather than sad, plenty of space, small dynamic range, soft natural reverb. |
| `mossy_2` | Instrumental hushed woodland chamber folk, 56 BPM, A minor moving to C major. A warm, low bass clarinet and an alto recorder trade slow, simple phrases over soft lever harp and quiet plucked cello. Dreamy, velvety, gentle and curious, never sad or eerie, plenty of space, small dynamic range, soft natural reverb. |
| `mossy_3` | Instrumental hushed Celtic-tinged chamber folk in a slow three-four sway, 63 BPM, G mixolydian. A solo cello plays a deep, tender melody over a small lever harp, with a wooden flute adding long soft notes high above. Calm, ancient, warm and comforting, plenty of space, small dynamic range, soft natural reverb. |
| `seaside_1` | Instrumental gentle Mediterranean acoustic folk in a slow swaying 6/8, A major. A softly picked mandolin plays a sunny, simple melody over warm classical guitar arpeggios, with a quiet accordion holding long mellow chords. Relaxed, breezy, light and unhurried, space between phrases, small dynamic range, close intimate recording. |
| `seaside_2` | Instrumental sunny, contented acoustic guitar piece in a bright major key, E major throughout with simple major chords, 66 BPM. A solo nylon-string classical guitar plays a slow, sweet, smiling melody over gentle rolling arpeggios, joined by quiet warm upright bass. Lazy, light-hearted, warm and peaceful, few notes, space between phrases, small dynamic range, close intimate recording. |
| `seaside_3` | Instrumental sunny seaside waltz in a bright major key, D major throughout with simple major chords, 70 BPM. A quiet accordion with a mellow, breathy tone plays a sweet, smiling melody over soft nylon guitar and light mandolin touches, with plucked upright bass. Breezy, happy, relaxed and unhurried, space between phrases, small dynamic range, close intimate recording. |
| `alpine_1` | Instrumental airy alpine chamber music, 62 BPM, E-flat major. A softly struck hammered dulcimer plays a slow, clear melody with delicate celesta notes, over felt piano and long quiet high strings. Crisp, serene, open and gentle, never piercing, long pauses between phrases, small dynamic range, light natural reverb. |
| `alpine_2` | Instrumental airy alpine chamber music, 58 BPM, B-flat major. A soft, distant French horn plays a slow, noble but gentle melody over long quiet strings and sparse felt piano. Wide, serene, warm and still, long pauses between phrases, small dynamic range, light natural reverb. |
| `alpine_3` | Instrumental delicate alpine folk in a slow three-four time, 66 BPM, F major. A softly plucked zither plays a simple, sweet melody, doubled now and then by quiet celesta, over felt piano and a warm viola. Clear, light, snowy and cozy, never piercing, space between phrases, small dynamic range, light natural reverb. |
| `lagoon_1` | Instrumental mellow tropical island acoustic music, 74 BPM, F major. A soft wooden marimba plays a simple, lazy melody over gently strummed ukulele and warm slack-key guitar, with a very light shaker. Warm, drowsy, sweet and relaxed, space between phrases, small dynamic range, close intimate recording. |
| `lagoon_2` | Instrumental Hawaiian slack-key guitar music, 66 BPM, G major. A solo slack-key acoustic guitar plays a slow, flowing melody with soft ringing open strings, with quiet kalimba notes and a gentle ukulele behind it. Balmy, tender, sleepy and peaceful, space between phrases, small dynamic range, close intimate recording. |
| `lagoon_3` | Instrumental soft Caribbean lullaby, 70 BPM, C major. A very mellow steel pan, played quietly with soft mallets, carries a simple, dreamy melody over warm nylon guitar and low wooden marimba, with barely audible hand percussion. Warm, floating, relaxed and sweet, never bright or loud, space between phrases, small dynamic range. |
