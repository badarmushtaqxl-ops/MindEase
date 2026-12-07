# Content library — sources (to be checked by Rehan)

The content library (`supabase/seed_content.sql`, 22 items) links only to
pages and videos that are **free to view** and come from **official sources**
(NHS, WHO, the official YouTube channels of Headspace, BBC Earth, the WHO,
Mishary Alafasy and the music labels). All titles, descriptions and
step-by-step texts in the app are **our own words**; nothing is copied from
these pages. The Urdu and Roman Urdu texts are **drafts**.

Checked on 2026-12-07: every NHS / WHO page answered HTTP 200; every YouTube
video was public, playable and from the channel named below (YouTube oEmbed or
the watch page). Thumbnails are our own pictures drawn by
`scripts/content_thumbnails.py` — no picture is taken from these sources.

Checked again on 2026-12-07 (second pass, for the admin preview): all 20
different links load (NHS / WHO pages HTTP 200), all 9 YouTube videos are
public, playable **and embeddable** (they play inside the admin preview).
**No link was broken, so none was replaced.**

**Before the demo, Rehan opens every link once more and ticks it.** Links and
videos can be removed by their owners; if one is gone, hide the item in the
admin portal (Content → Hide) and replace the link.

## New items (2026-12-07)

| Slug | Type | Length | Source / channel | Link | Checked by Rehan |
|---|---|---|---|---|---|
| `muscle-relaxation` | exercise | 6 min | NHS — mental wellbeing audio guides | https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/mental-wellbeing-audio-guides/ | [ ] |
| `meditation-let-go-of-stress` | video (guided meditation) | 1 min | Headspace (official YouTube) | https://www.youtube.com/watch?v=c1Ndym-IsQg | [ ] |
| `meditation-de-stress-5` | video (guided meditation) | 5 min | Headspace (official YouTube) | https://www.youtube.com/watch?v=wE292vsJcBY | [ ] |
| `meditation-focus-reset` | video (guided meditation) | 2 min | Headspace (official YouTube) | https://www.youtube.com/watch?v=QtE00VP4W3Y | [ ] |
| `who-doing-what-matters` | video | 2 min | World Health Organization (official YouTube) | https://www.youtube.com/watch?v=E3Cts45FNrk | [ ] |
| `nature-sounds-20` | video (nature sounds) | 20 min | BBC Earth (official YouTube) | https://www.youtube.com/watch?v=dEmVeTsQEqQ | [ ] |
| `recitation-ar-rahman` | recitation (tilawat) | 13 min | Mishary Rashid Alafasy (official YouTube) | https://www.youtube.com/watch?v=dZTfXiPSZyE | [ ] |
| `recitation-al-mulk` | recitation (tilawat) | 9 min | Mishary Rashid Alafasy (official YouTube) | https://www.youtube.com/watch?v=IDvV7Tvt8gM | [ ] |
| `music-weightless` | music | 8 min | Just Music TV (label channel) | https://www.youtube.com/watch?v=UfcAVejslrU | [ ] |
| `music-nuvole-bianche` | music | 6 min | LudovicoEinaudiVEVO (official) | https://www.youtube.com/watch?v=sR2W2scFS4Y | [ ] |

## Links added to the 12 starter items

| Slug | Source | Link | Checked by Rehan |
|---|---|---|---|
| `breathing-478` | NHS — breathing exercises for stress | https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/breathing-exercises-for-stress/ | [ ] |
| `box-breathing` | NHS — breathing exercises for stress | (same page) | [ ] |
| `grounding-54321` | WHO — *Doing What Matters in Times of Stress* (free guide) | https://www.who.int/publications/i/item/9789240003927 | [ ] |
| `pomodoro-study` | NHS — tips on preparing for exams | https://www.nhs.uk/mental-health/children-and-young-adults/help-for-teenagers-young-adults-and-students/tips-on-preparing-for-exams/ | [ ] |
| `exam-night-plan` | NHS — tips on preparing for exams | (same page) | [ ] |
| `sleep-wind-down` | NHS — how to get to sleep | https://www.nhs.uk/live-well/sleep-and-tiredness/how-to-get-to-sleep/ | [ ] |
| `short-walk` | NHS — walking for health | https://www.nhs.uk/live-well/exercise/running-and-aerobic-exercises/walking-for-health/ | [ ] |
| `talk-to-someone` | NHS Every Mind Matters — loneliness | https://www.nhs.uk/every-mind-matters/lifes-challenges/loneliness/ | [ ] |
| `money-worry-steps` | NHS — tips to reduce stress | https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/tips-to-reduce-stress/ | [ ] |
| `caring-break` | NHS Every Mind Matters — stress | https://www.nhs.uk/every-mind-matters/mental-health-issues/stress/ | [ ] |
| `three-good-things` | NHS — five steps to mental wellbeing | https://www.nhs.uk/mental-health/self-help/guides-tools-and-activities/five-steps-to-mental-wellbeing/ | [ ] |
| `future-one-step` | NHS Every Mind Matters — self-help CBT techniques | https://www.nhs.uk/every-mind-matters/mental-wellbeing-tips/self-help-cbt-techniques/ | [ ] |

## Checked spares (not used yet)

| What | Channel | Link |
|---|---|---|
| Surah Ya-Sin | Mishary Rashid Alafasy (official) | https://www.youtube.com/watch?v=ZdsddmOvu5E |
| Surah Al-Kahf | Saad Al-Ghamdi (official) | https://www.youtube.com/watch?v=STXWcU6eGCI |
| Forest sounds | BBC Earth (official) | https://www.youtube.com/watch?v=tHEGI3tHJNA |

## Rules for new content

- Only official channels and public-health / university pages; free to view,
  no login, no paywall.
- Write our own short text (EN, then UR and Roman Urdu drafts); never copy an
  article. Link to the source instead.
- No content that promises to treat or cure anything (rule 1: no diagnosis).
- Add the link to this list with "[ ]" until someone has opened it.
