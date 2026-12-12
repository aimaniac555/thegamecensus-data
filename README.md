# The Game Census Open Data

The Game Census (https://thegamecensus.com) records player counts and Steam review totals for
games on Steam, and turns them into a health tier for each game. This repository holds dated
snapshots of the four open CSV files the site publishes at https://thegamecensus.com/data.

The Game Census is published by Vincony AI Ltd, a company registered in England and Wales
(company number 17047337).

**The Game Census is not affiliated with Valve or with any storefront.** The data is the census's
own recurring observations plus facts Steam publishes publicly and, in `sales-calibration.csv`
only, unit figures recorded on Wikidata and a platform flag derived from IGDB data (see "What is
not included"). It is not official Valve data.

## What this dataset is, and is not

- It is a set of four CSV files, released as dated snapshots of the live site.
- It is not complete. `games-index.csv` lists only games that have a public page on the census
  site (see the gate described below), which is a subset of the catalog the census tracks.
- It is not real-time. The live site rebuilds each file when its 24-hour edge cache expires, so a
  file can be up to a day behind the site. A snapshot in this repository is older again; its fetch
  time is in `data/manifest.json`.
- Sales figures in `sales-calibration.csv` are unit figures as cited on Wikidata. Many of the cited
  pages are developer or publisher announcements. They are not sales figures from Valve.
- The four files are not one consistent snapshot. Each is built from its own 24-hour cache, so two
  files fetched together can disagree (see "Joining the files" below).
- Every count in this README is a count as of the snapshot it was measured on. The counts move
  daily; the authoritative figures for a snapshot are in `data/manifest.json`.

## Files

Row counts, byte sizes and SHA-256 hashes for the files in `data/` are in
[`data/manifest.json`](data/manifest.json), which `scripts/fetch-data.sh` writes. The counts shown
below are from the snapshot fetched on 2026-12-12 (10:12 UTC) and are there to show scale. The
manifest is authoritative for any snapshot.

| File | Rows (2026-12-12) | Size | One row is | Live URL |
|---|---|---|---|---|
| `data/ccu-daily-top2000.csv` | 239,551 | 5.4 MB | one game on one UTC day | https://thegamecensus.com/data/ccu-daily-top2000.csv |
| `data/games-index.csv` | 86,912 | 7.2 MB | one game | https://thegamecensus.com/data/games-index.csv |
| `data/health-tiers.csv` | 86,900 | 3.6 MB | one game | https://thegamecensus.com/data/health-tiers.csv |
| `data/sales-calibration.csv` | 635 | 143 KB | one game with a Wikidata unit figure | https://thegamecensus.com/data/sales-calibration.csv |

All four files are UTF-8, with a header row, comma-separated, LF line endings and no byte-order
mark. A field that contains a comma, a double quote or a line break is wrapped in double quotes,
and a double quote inside it is doubled. An empty field means no value is held. It does not mean
zero.

Every file is served by the live site with the header
`X-Census-Licence: CC-BY-4.0; cite The Game Census (thegamecensus.com)`.

To refresh the files in `data/` from the live site, run `bash scripts/fetch-data.sh`. It needs
`curl` and `python3`.

### `ccu-daily-top2000.csv`

**Purpose.** One `max_players` value per game per UTC day, for the 2,000 games with the highest
player count when the file was built. `max_players` is the highest of the player-count samples the
census took that day, which for many games is a single point sample (see the caveats). It is not a
measured daily peak.

**Row grain.** One row per game per UTC calendar day on which the census recorded at least one
player-count sample for that game.

**How the 2,000 games are chosen.** Among games that have a public page on the census site, take
each game's newest player-count sample from the last 24 hours, rank games by that count (ties
broken by `app_id`) and keep the top 2,000. The file then lists every daily row the census holds
for those 2,000 games.

| Column | Type | Meaning |
|---|---|---|
| `app_id` | integer | Steam application id. Joins to `games-index.csv` and `health-tiers.csv`. |
| `date` | date | UTC calendar day, `YYYY-MM-DD`. |
| `max_players` | integer | Highest concurrent-player sample the census recorded for that game on that day. For many games this is a single point sample. |

**Coverage (2026-12-12 snapshot).**

- Dates: 2026-08-06 to 2026-12-11, 128 days. Every date in that range has rows for some games.
  Player-count sampling began on 6 August 2026, so there is no earlier history.
- 2,000 games. Each game has between 1 and 128 daily rows; the median is 128.
- The number of games with a row per day rises from 1,399 on 2026-08-06 to 2,000 on 2026-12-11,
  the last date. The manifest records when the file was fetched (10:12 UTC), not when the site
  built it, and the build can be hours earlier. Per-game coverage is uneven: some games start late
  and some have gaps in their dates (see the caveats).
- All 2,000 `app_id` values also appear in `games-index.csv`.

**Refresh.** Rebuilt by the live site when its 24-hour cache expires.

**Caveats.**

- The 2,000 games are the top 2,000 on the day the file was built, not the top 2,000 on each
  historical day. The file is therefore the history of games that are popular now. A game that was
  popular in August and has since fallen out of the top 2,000 is not in it. The set of games can
  differ between snapshots.
- `max_players` is the highest of the samples the census took that day. It is not Steam's own
  daily peak, and for many games it rests on a single point sample. How often a game is sampled
  varies by game. The methodology page says charted titles are sampled every 30 minutes. Games
  outside the chart are sampled in rotation, so a game can have one sample or dozens on a given
  day. The file has no sample-count column, so you cannot see how many samples sit behind a day's
  value. The per-game `/v1/ccu/{app_id}` API call does return a `samples` count for each
  day; use it to judge how far a given `max_players` can be trusted, or to leave out days with few
  samples.
- Per-game coverage has late starts and gaps, beyond the survivorship effect above. In the
  2026-12-12 snapshot, 601 games have a first row after 2026-08-06, and 488 of those 601 were
  released before 2026-08-06 (by their `release_date` in `games-index.csv`), so a late start does
  not mean a new release. 32 games have a gap in their dates, meaning a calendar day missing
  between their own first and last row. Do not assume that a game's rows form an unbroken daily series, and do not read a
  game's first row as its release or launch date.
- The file has 264 rows with `max_players` of 0. They are recorded values, not missing values.
- The last date in a file is the most recent day with samples when the file was built. If the file
  was built part-way through a UTC day, the last day covers only part of that day.
- There is no `name` column. Join to `games-index.csv` on `app_id`.

### `games-index.csv`

**Purpose.** An index of the games that have a public page on the census site, with their Steam
review totals and census health tier.

**Row grain.** One row per game (`app_id` is unique).

**Which games are included.** A game is listed when it has a public page on the census site. The
site's page rule is: the census holds enriched metadata for the game, and the game has either at
least 10 Steam reviews (positive plus negative) or at least one player-count sample in the last 30
days. So a game can be listed with fewer than 10 reviews if it has recent player-count samples.

| Column | Type | Meaning |
|---|---|---|
| `app_id` | integer | Steam application id. |
| `name` | string | Game name as listed on Steam. |
| `slug` | string | Page slug. The game's page is `https://thegamecensus.com/game/{slug}`. |
| `release_date` | date | Steam release date, `YYYY-MM-DD`. Empty when Steam gives none. |
| `is_free` | boolean | `true` when Steam lists the game as free to play, otherwise `false`. |
| `total_positive` | integer | Positive Steam reviews at the last census snapshot. |
| `total_negative` | integer | Negative Steam reviews at the last census snapshot. |
| `health_tier` | string | Census health tier: `thriving`, `healthy`, `cooling`, `quiet`, `dormant` or `unknown`. Empty when no tier has been computed for the game. See "Health tiers" below, including how out of date a tier can be. |

**Coverage (2026-12-12 snapshot).**

- 86,912 games. The About page says the census tracks about 206,000 games as of 2026-12-12
  (not computed from these files), so this file covers a subset. That figure moves daily.
- `release_date` runs from 1997-06-30 to 2027-10-26. 108 rows have no release date. 18 rows have a
  release date after 2026-12-12, and all 18 have `health_tier` of `unknown`.
- `is_free`: 70,482 `false`, 16,430 `true`.
- `health_tier`: 51,234 `quiet`, 27,682 `dormant`, 5,804 `unknown`, 1,555 `healthy`, 527 `cooling`,
  98 `thriving`, 12 empty. The tier rules changed on 2026-12-10 (see "Health tiers" below), so
  these counts are not comparable with those in the 2026-12-10 snapshot.

**Refresh.** Rebuilt by the live site when its 24-hour cache expires.

**Caveats.**

- Review totals are as of the last census snapshot for each game. The snapshot date is not in this
  file, and it can differ from game to game. The per-game `/v1/game/{app_id}` API call returns it as
  `reviews.snap_date`.
- `name` can contain non-Latin characters, commas and quotation marks.

### `health-tiers.csv`

**Purpose.** The health tier of every game in `games-index.csv` that has one, plus the player count
seen when the tier was computed. A tier is only as current as its last computation, which can be
many hours before the file was built (see the caveats).

**Row grain.** One row per game (`app_id` is unique).

| Column | Type | Meaning |
|---|---|---|
| `app_id` | integer | Steam application id. |
| `slug` | string | Page slug. |
| `tier` | string | Census health tier. One of `thriving`, `healthy`, `cooling`, `quiet`, `dormant`, `unknown`. |
| `current_players` | integer | In-game players at the last tier computation. Empty when no player-count sample from the preceding 2 hours existed. |

**Coverage (2026-12-12 snapshot).**

- 86,900 games. Every one of them is also in `games-index.csv`. `games-index.csv` has 12 games
  that are not in this file, all with an empty `health_tier`.
- `tier`: 51,236 `quiet`, 27,680 `dormant`, 5,804 `unknown`, 1,555 `healthy`, 527 `cooling`,
  98 `thriving`.
- `current_players` is empty for 84,109 of the 86,900 rows (97%). Only games with a player-count
  sample in the 2 hours before their tier was computed have a value.

**Refresh.** Rebuilt by the live site when its 24-hour cache expires. The tiers inside it are
computed by a separate background job, described in the first caveat.

**Caveats.**

- Tiers are not recomputed for every game every hour. The background job that computes them handles
  at most 6,000 games per run and works through a pool of roughly 86,900 games in rotation, so one
  full pass takes about 15 runs. If the job runs hourly, that is about 15 hours. A game's tier,
  including `thriving`, can therefore be around 15 hours old or more when the file is built, on top
  of the file's own cache of up to 24 hours. The `/v1/game/{app_id}` API call returns the time a
  tier was computed as `health.computed_at`. The site's /health page says tiers are "recomputed
  hourly"; that should not be read as every game's tier being recomputed every hour.
- The files are cached separately. `games-index.csv` and `health-tiers.csv` downloaded together can
  be built at different times, so tiers can differ between them (in the 2026-12-12 snapshot the
  `dormant` count was 27,682 in one and 27,680 in the other, and 24 games had different tiers). See "Joining the files" below.
- A tier is a label computed from review velocity and player counts. It describes recent review
  activity. A game can keep players while its reviews are quiet, which the methodology page names as
  a limit of the method.

#### Health tiers

The tiers are defined here from the rules the site applies when it computes them. The site's own
pages are https://thegamecensus.com/health (which describes five tiers) and
https://thegamecensus.com/methodology. The rules below are applied in this order.

Review velocity is measured in new Steam reviews per week, from the review-history buckets Steam
supplies. The census judges each game as of the date its review history was last fetched. The
bucket that contains that date is partial and is left out of the rate windows, and buckets Steam
omits count as zero. The recent window is the last 8 complete weeks before it for a weekly series,
or the last 2 complete months for a monthly series. The prior window is the same length
immediately before the recent window. A window that reaches back past the first stored bucket
holds only the history that exists. Every rate is converted to reviews per week (the window's
reviews divided by its days, times 7), and the prior rate is used only when its window holds at
least 4 weeks' worth of history.

**Weekly or monthly buckets.** Steam supplies review history in weekly buckets while a game's
reviews span about two years or less, and in monthly buckets after that (the site's wording). The
census works out from a game's stored buckets which kind of series it holds, and the rules below are
applied to that series: a game with monthly buckets is judged on its last 2 complete months, not on
8 monthly buckets, and its monthly counts are converted to a per-week rate before any threshold
below is applied, so "25 or more reviews per week" means the same for both kinds of series. In the
census's data on 2026-12-10, most tiered games (about 83%) had monthly buckets; that count was
taken from the census's database and cannot be recomputed from these files. Versions of this
documentation dated 2026-12-10 or earlier described a different rule that treated every bucket as
a week; the tier counts in this repository's 2026-12-10 snapshot were computed under that rule.

| Tier | Rule |
|---|---|
| `unknown` | No verdict could be computed. Either the game is marked as not yet released (shown on the site as "Unreleased"), or the game is not on the top-100 chart and has no review history, or has fewer than 8 complete weeks between its first review bucket and the fetch date (shown on the site as "Insufficient data"). The CSV files carry only the tier, not the label, so the two cases cannot be told apart in them. |
| `thriving` | In the latest snapshot of Steam's top 100 most-played games. |
| `dormant` | Zero new reviews in the recent window and in the partial bucket after it, no player-count sample above zero in the last 7 days, and no rise in Steam's review total in the census's review snapshots taken since the history was fetched. A game with no sample in that window, or only zero samples, has no players seen. A game with zero reviews in the recent window that fails any of the other conditions is `quiet` instead. |
| `healthy` | Recent rate of 25 or more reviews per week, and not `cooling`. |
| `cooling` | The recent rate has fallen against the prior rate: by more than 40% when the recent rate is 25 or more reviews per week, or by more than 50% when it is between 3 and 25. Needs a prior rate, so a game whose prior window holds less than 4 weeks' worth of history cannot be `cooling`. |
| `quiet` | Everything else with a verdict: a recent rate of 3 to 25 reviews per week that has not fallen as far as the `cooling` rule needs (the site's game pages label this "Quietly active"; both are `quiet` in the CSV files), a rate below 3 per week, or zero new reviews in the recent window but at least one of: reviews in the partial bucket, a player-count sample above zero in the last 7 days, or a rise in Steam's review total since the fetch. |

`unknown` is not one of the five tiers on the /health page. It is the state of a game for which the
census does not hold enough to judge. It is mostly not about unreleased games. The
"unreleased" flag is not in the files, but in the 2026-12-12 snapshot only 18 of the 5,804
`unknown` rows in `games-index.csv` have a `release_date` after 2026-12-12 and 70 have none, so
most fall under the second case. 284 of them have at least 1,000 Steam reviews (positive plus
negative).
An empty
`health_tier` in `games-index.csv` is a different case: no tier has been computed for the game at
all.

### `sales-calibration.csv`

**Purpose.** Every comparison behind the statistics on the sales-calibration methodology page
(https://thegamecensus.com/methodology/sales-calibration). The page lists every PC-only row and
only the lowest and highest all-platform ratios; this file holds all of them: unit-sales figures
reported on Wikidata, set against Steam review counts at the date of each figure. The page puts the review-multiple range
behind the census's sales estimates next to these ratios.

**Row grain.** One row per game; each game is in exactly one cohort. The two cohorts are PC-only
and all-platform games.
They are kept in one file, told apart by `pc_only`, and are never pooled. In the 2026-12-12
snapshot each `app_id` appears once. PC-only rows come first, then all-platform rows, each ordered by
`app_id`.

Unlike the other files, this one is not limited to games with a public page. `slug` is empty when
the census has no page for the game.

| Column | Type | Meaning |
|---|---|---|
| `app_id` | integer | Steam application id. |
| `name` | string | Game name as listed on Steam. |
| `slug` | string | Game slug (`https://thegamecensus.com/game/{slug}`). Empty when the census has no public page for the game. |
| `release_date` | date | Steam release date, `YYYY-MM-DD`. |
| `era` | string | Release-era bucket the sales estimator applies: `2020+`, `2014-19` or `pre-2014`. |
| `pc_only` | boolean | `true` when the game's IGDB platform list is not empty and every platform in it is PC (Microsoft Windows), Mac or Linux (the PC-only cohort). `false` for everything else (the all-platform cohort): the list holds any other platform, or an entry with no platform name, or the list is empty or missing. See the caveats. |
| `units` | integer | Unit-sales figure reported on Wikidata (property "units sold"). |
| `units_sold_at` | date | Date the unit figure is stated for, `YYYY-MM-DD`. |
| `ref_url` | string | The third-party web page that Wikidata cites as the reference for the unit figure (the "reference URL" of the "units sold" statement). It is not a Wikidata page. |
| `reviews` | integer | Steam reviews (positive plus negative) at about `units_sold_at`; see the caveats for how close "about" is. For `review_source` of `histogram`, rescaled to the current Steam total and rounded. |
| `review_source` | string | Where `reviews` came from: `snapshot` (daily snapshot), `histogram` (review-history histogram in weekly or monthly buckets, rescaled) or `current` (current total, approximate). |
| `snap_date` | date | Date of the snapshot used, which can be up to 14 days before `units_sold_at`. Empty unless `review_source` is `snapshot`. |
| `rescale_factor` | decimal | Factor applied to the histogram count, 4 decimals. Empty unless `review_source` is `histogram`. |
| `ratio` | decimal | `units` divided by `reviews`, 4 decimals. |
| `position` | string | Where `ratio` falls against the estimator's multiplier range for the era: `below`, `within` or `above`. |

**Coverage (2026-12-12 snapshot).**

- 635 rows: 154 PC-only and 481 all-platform. By era: 456 `2020+`, 149 `2014-19`, 30 `pre-2014`.
- `release_date`: 2006-11-29 to 2026-11-26. `units_sold_at`: 2013-12-09 to 2026-12-02.
- `review_source`: 595 `histogram`, 39 `snapshot`, 1 `current`. So most rows (about 94%) take their
  review count from the rescaled review-history histogram.
- The sales-calibration page states 'Wikidata facts last fetched 2026-12-12', which is the latest
  fetch date among the included rows. A game's Wikidata facts are re-fetched once they are older
  than about 30 days, so individual figures can be older.

**What is included.** Paid games only. Each row has a usable reference URL, a figure date no earlier
than the launch of Steam reviews (2013-11-25) and no earlier than the Steam release date, and at
least 50 Steam reviews at that date. For histogram rows the histogram's own count up to the date
must also reach 50 reviews before rescaling, and the rescale factor must lie between 0.75 and 1.65.
The sales-calibration page lists how many candidates each rule removed.

**Refresh.** Rebuilt by the live site when its 24-hour cache expires. The sales-calibration page
says it is recomputed on every load; the Wikidata facts behind it are fetched separately (see Coverage).

**Caveats.**

- The comparison set is the games for which Wikidata lists a unit figure. It was not drawn as a
  sample of Steam games, and it leans toward games whose sales were announced.
- Each `units` figure is only as reliable as the page its `ref_url` cites. Those pages are
  third-party pages (many are developer or publisher announcements), not Wikidata pages, and they
  belong to their publishers.
- Reported figures usually cover all platforms, not Steam alone, while `reviews` counts Steam
  reviews only. Ratios in the all-platform cohort are therefore not comparable with the PC-only
  cohort.
- `reviews` is the review count at about the date of the figure, not exactly at it. For `snapshot`
  rows it is the latest daily snapshot taken on or before `units_sold_at` and no more than 14 days
  before it, so it can be up to 14 days earlier (`snap_date` shows which day). In the 2026-12-12
  snapshot, 21 of the 39 `snapshot` rows use a snapshot dated earlier than `units_sold_at`, by up
  to 13 days.
- For `histogram` rows, `reviews` is the cumulative review-history histogram up to and including
  the bucket that contains the date, scaled to the current Steam total. The scaling corrects the
  level of the count, not its timing. Buckets are weekly or monthly, and the bucket is counted
  whole, so the cut-off can overshoot the date: by up to a month of reviews for a monthly series,
  up to a week for a weekly one (the sales-calibration page's wording). The main methodology page
  (https://thegamecensus.com/methodology) notes that ratios for young games taken from the
  histogram are understated.
- `position` is measured against the multiplier range in force when the file is generated. The
  upper multiplier for the `2020+` era moved from 45x to 70x on 2026-11-27, so copies saved before
  that date can differ. The new upper multiplier was set from the PC-only `2020+` rows in this
  table, so the share of those rows inside the range is high by construction and is not an
  independent test.
- `pc_only` is derived from IGDB platform data. It is the only field in the open dataset that is.
  It is the cohort label the calibration page already shows. No IGDB field itself is included. The
  label describes the game's IGDB platform list; it does not say what the Wikidata figure counts. A
  `pc_only` game's unit figure can still include copies sold outside Steam, and a game is
  `pc_only=false` when IGDB has no platform list for it, not only when it is on a console.

## Joining the files

The four files are built separately, each from its own 24-hour cache, so two files fetched at the
same moment can reflect the database at different times. The differences go beyond tiers. In one
check of the 2026-12-12 snapshot, 12 games had an empty tier in `games-index.csv` and were not in
`health-tiers.csv`, no other `games-index.csv` game was missing from `health-tiers.csv`,
no `app_id` in `health-tiers.csv` was missing from `games-index.csv`, 24 games had different tiers
in the two files, and no `release_date` differed between `games-index.csv` and
`sales-calibration.csv` (for the 634 of the 635 `sales-calibration.csv` games that are in
`games-index.csv`). The likely cause is timing
rather than an error in one file. Join on `app_id`, expect a few unmatched or disagreeing rows,
and do not treat a mismatch as evidence about the game. If you need one tier per game, pick one
file's tier and use it throughout.

## What is not included

The census shows more on its site than is in these files. Prices, Twitch viewership, ownership
estimates, critic and ratings scores, time-to-beat figures and the other third-party fields are not
in the CSV files. The site's open-data page says the census has not cleared their terms for
redistribution as an open dataset, so they are left out on purpose. The exceptions are in
`sales-calibration.csv`: the Wikidata unit figures and their reference links, and the `pc_only`
flag, which is derived from IGDB platform data.

## Live API

The site also serves a read-only JSON API at https://thegamecensus.com/v1 (no key, open to any
origin, cached at the edge for an hour). It is described at https://thegamecensus.com/data and in
an OpenAPI 3.1 document at https://thegamecensus.com/v1/openapi.json. It is not part of this
repository or of the archived releases.

A fair-use rate limit applies to the API and to the file downloads: more than 20 requests in 10
seconds from one IP address returns HTTP 429. Fetch each file once rather than polling it.

## Methodology

- Open data page, with the column definitions: https://thegamecensus.com/data
- How tiers and sales estimates are computed: https://thegamecensus.com/methodology
- Health tier definitions: https://thegamecensus.com/health
- Sales-estimate calibration: https://thegamecensus.com/methodology/sales-calibration

The methodology page says the census takes continuous snapshots of values that platforms expose
only as point-in-time values, naming concurrent player counts and review counts (Steam's own
histogram, in weekly or monthly buckets, history back to 2012) among others, and that every number on a game page is one of these
recorded observations, with nothing interpolated.

Sources named on the methodology page: Steam Web API and storefront (Valve) for charts, player
counts, reviews and metadata; SteamSpy for ownership brackets; CheapShark for cross-store PC prices;
Twitch Helix API for live viewership; Epic Games Store and GamerPower for free-game offers; Exchange
Rate API for a daily USD/GBP rate; IsThereAnyDeal for historical lows. The files in this repository
contain the census's own Steam observations, facts Steam publishes publicly, the Wikidata figures
and reference links described above, and the IGDB-derived `pc_only` flag.

## Attribution

The site asks users to cite the data as:

> The Game Census (thegamecensus.com)

## How to cite

**APA-style:**

> The Game Census. (2026). *The Game Census Open Data* [Data set]. Vincony AI Ltd. Snapshot
> 2026-12-12. https://thegamecensus.com/data

**BibTeX:**

```bibtex
@misc{thegamecensus_data,
  author = {{The Game Census}},
  title = {The Game Census Open Data},
  year = {2026},
  publisher = {Vincony AI Ltd},
  url = {https://thegamecensus.com/data},
  note = {Snapshot 2026-12-12}
}
```

DOI: to be added on first Zenodo release.

## Corrections

If a number looks wrong, or a game is mis-tracked, email hello@thegamecensus.com with the `app_id`
and the file and column in question.

## Licence

The data files (as a compilation), the documentation and `scripts/fetch-data.sh` are licensed under
**CC BY 4.0** (https://creativecommons.org/licenses/by/4.0/legalcode). See `LICENSE.md` for the
attribution line and a note on upstream sources.
