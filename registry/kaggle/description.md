# The Game Census Open Data

The Game Census (https://thegamecensus.com) records player counts and Steam review totals for games
on Steam, and turns them into a health tier for each game. This dataset holds dated snapshots of
the four open CSV files the site publishes at https://thegamecensus.com/data. The census is
published by Vincony AI Ltd, a company registered in England and Wales (company number 17047337).

**The Game Census is not affiliated with Valve or with any storefront.** This is not official Valve
data.

## Licence

Licensed **CC BY 4.0** (https://creativecommons.org/licenses/by/4.0/legalcode). The site asks for
citation as:

> The Game Census (thegamecensus.com)

The unit-sales figures in `sales-calibration.csv` are recorded on Wikidata; the pages they cite
remain the work of their publishers and are linked, not relicensed.

## What's in this dataset

- **`ccu-daily-top2000.csv`**: one `max_players` value per game per UTC day (`app_id`, `date`,
  `max_players`) for the 2,000 games with the highest player count when the file was built.
  `max_players` is the highest census sample of that day, which for many games is a single point
  sample, not a measured daily peak. Dates run from 2026-08-06, when player-count sampling began.
  About 240,000 rows in the 2026-12-12 snapshot.
- **`games-index.csv`**: games that have a public page on the census site, with name, release date,
  free-to-play flag, Steam review totals and health tier. About 86,900 rows.
- **`health-tiers.csv`**: the health tier of each game, with the in-game player count at the last
  tier computation (empty for most rows). About 86,900 rows.
- **`sales-calibration.csv`**: 635 unit-sales figures (2026-12-12 snapshot) as cited on Wikidata,
  set against Steam review counts at about the date of each figure. PC-only and all-platform games
  are in one file and are never pooled.

## Health tiers

`thriving` is in Steam's top 100 most-played. `healthy` is 25+ new reviews a week and holding pace.
`cooling` is review velocity that fell from its own recent pace (thresholds below). `quiet` is low but present
review velocity, or no new reviews in the recent window but players seen in the last 7 days,
reviews in the partial bucket the history was fetched in, or a rise in Steam's review total since
the fetch. `dormant` is no new reviews in the recent window or the partial bucket,
no player-count sample above zero in the last 7 days, and no rise in Steam's review total since the
fetch. `unknown` means no verdict could be computed: the game is marked as not yet released, or it
is not on the top-100 chart and either has no review history or has fewer than 8 complete weeks
between its first review bucket and the fetch date. Most `unknown` games are the second kind. `cooling` means
the recent review rate fell by more than 40% against the window before it when it was 25 or more a
week, or by more than 50% when it was between 3 and 25, and needs a prior window with at least 4
weeks' worth of history. Each game is judged as of the date its review history was last fetched.
Steam supplies review history in weekly buckets while a game's reviews span about two years or
less, and in monthly buckets after that; the recent window is the last 8 complete weeks (weekly
series) or the last 2 complete months (monthly series) before that date, buckets Steam omits count
as zero, and every rate is converted to reviews per week. These rules took effect on 2026-12-10, so
the 2026-12-12 tier counts are not comparable with earlier snapshots. The full rules are in the
repository README; the site's own pages are
https://thegamecensus.com/health (five tiers, not `unknown`) and https://thegamecensus.com/methodology.

## Read before use

- **Not complete.** The files list games that have a public page on the census site, a subset of the
  catalog the census tracks.
- **Not real-time.** Each file on the live site can be up to a day behind the site's database. A
  snapshot here is older again. This version is the 2026-12-12 snapshot. Counts in this
  description are as of the snapshot; `data/manifest.json` in the GitHub repository lists the
  row counts and hashes.
- **Top 2,000 is chosen at build time.** `ccu-daily-top2000.csv` is the history of games that are
  popular when the file is built, not of who was top on each past day.
- **`max_players` is the highest census sample of the day**, not Steam's own daily peak. A game
  can have one sample or dozens on a given day, and many days rest on a single point sample.
  There is no sample-count column; the live API's `/v1/ccu/{app_id}` returns a `samples` count per
  day, which you can use to judge a day's value.
- **Per-game coverage has late starts and gaps.** Many games' first row is later than 2026-08-06
  although the game was released earlier, and some games have gaps in their dates.
- **Tiers can be many hours old.** The background job that computes tiers handles at most 6,000
  games per run, against a pool of about 87,900, in rolling hourly batches, so a full pass takes
  about 15 hours and a tier (even `thriving`) can be about 15 hours or more behind when the file is
  built.
- **The four files are built from separate caches**, so they can disagree slightly: a game can have
  a tier in one file and none in another, and tiers can differ. Join on `app_id` with that in mind.
- **Empty means no value held, not zero.** For example `current_players` is empty for most rows.
- **The sales-calibration games are not a random sample.** They are the games for which Wikidata
  lists a unit figure. Each figure is only as reliable as the page it cites (`ref_url` is that
  third-party page, often a developer or publisher announcement, not a Wikidata page). Reported
  figures usually cover all platforms, while `reviews` counts Steam reviews only.
- **`reviews` is at about the figure date, not exactly at it.** Snapshot rows can be up to 14 days
  earlier than `units_sold_at`. Most rows (about 94% in the 2026-12-12 snapshot) come from the
  review-history histogram rescaled to the current Steam total, which corrects the level but not the
  timing. Histogram buckets are weekly or monthly and the bucket containing the date is counted
  whole, so the count can overshoot the date by up to a month of reviews for a monthly series (up to
  a week for a weekly one); ratios for young games from the histogram are understated.
- **`pc_only` is derived from IGDB platform data.** It is `true` only when the IGDB platform list is
  not empty and every entry is PC (Microsoft Windows), Mac or Linux; it is `false` for any other
  platform, an unnamed platform, or an empty or missing list. It is a cohort label; no IGDB field is
  included, and it does not say what the Wikidata figure counts.

Full column dictionary: the repository README at
https://github.com/aimaniac555/thegamecensus-data and https://thegamecensus.com/data. Methodology:
https://thegamecensus.com/methodology and https://thegamecensus.com/methodology/sales-calibration.

## Corrections

Email hello@thegamecensus.com with the `app_id` and the file and column in question.

## Full data hub

https://thegamecensus.com/data also describes a free read-only JSON API
(https://thegamecensus.com/v1/openapi.json). A fair-use rate limit applies: more than 20 requests in
10 seconds from one IP address returns HTTP 429.
