---
license: cc-by-4.0
language:
  - en
tags:
  - steam
  - video-games
  - game-analytics
  - player-counts
  - concurrent-players
  - game-reviews
  - sales-data
pretty_name: The Game Census Open Data
size_categories:
  - 100K<n<1M
task_categories:
  - tabular-classification
  - tabular-regression
  - time-series-forecasting
configs:
  - config_name: ccu-daily-top2000
    data_files:
      - split: train
        path: "ccu-daily-top2000.csv"
  - config_name: games-index
    data_files:
      - split: train
        path: "games-index.csv"
  - config_name: health-tiers
    data_files:
      - split: train
        path: "health-tiers.csv"
  - config_name: sales-calibration
    data_files:
      - split: train
        path: "sales-calibration.csv"
---

# The Game Census Open Data

The Game Census (https://thegamecensus.com) records player counts and Steam review totals for games
on Steam, and turns them into a health tier for each game. This dataset holds dated snapshots of
the four open CSV files the site publishes at https://thegamecensus.com/data. The census is
published by Vincony AI Ltd, a company registered in England and Wales (company number 17047337).

**The Game Census is not affiliated with Valve or with any storefront.** This is not official Valve
data.

## Dataset summary

Counts below are as of the 2026-12-10 snapshot and are there to show scale. They move daily. The
repository's `data/manifest.json` (https://github.com/aimaniac555/thegamecensus-data) lists the row
counts and hashes for each snapshot.

| Config (file) | Rows | One row is |
|---|---|---|
| `ccu-daily-top2000` (`ccu-daily-top2000.csv`) | 237,246 | one game on one UTC day, 2026-08-06 to 2026-12-10 |
| `games-index` (`games-index.csv`) | 86,827 | one game that has a public page on the census site |
| `health-tiers` (`health-tiers.csv`) | 86,723 | one game with a computed health tier |
| `sales-calibration` (`sales-calibration.csv`) | 626 | one game with a unit figure cited on Wikidata |

All four files are UTF-8 CSV with a header row. An empty field means no value is held, not zero.

### `ccu-daily-top2000`

One `max_players` value per game per UTC day, for the 2,000 games with the highest player count when
the file was built.

Columns: `app_id` (Steam application id), `date` (UTC day), `max_players` (highest concurrent-player
sample the census recorded for that game that day).

Player-count sampling began on 2026-08-06, so there is no earlier history. The 2,000 games are chosen
at build time, so the file is the history of games that are popular now, not of who was top on each
past day. `max_players` is the highest census sample of the day, not Steam's own daily peak. Games
on the top-100 chart are sampled more often, and a game can have one sample or dozens on a given
day, so for many games `max_players` is a single point sample. The file has no sample-count column; the live
API's `/v1/ccu/{app_id}` returns a `samples` count per day, which you can use to judge a day's value.
Per-game coverage also has late starts and gaps: many games' first row is later than 2026-08-06
although the game was released earlier, and some games have gaps in their dates.

### `games-index`

Games that have a public page on the census site: enriched metadata, and either at least 10 Steam
reviews or a player-count sample in the last 30 days.

Columns: `app_id`, `name`, `slug`, `release_date` (empty when Steam gives none), `is_free`,
`total_positive`, `total_negative` (Steam review totals at the last census snapshot), `health_tier`.

### `health-tiers`

The health tier of every game in `games-index` that has one.

Columns: `app_id`, `slug`, `tier`, `current_players` (in-game players at the last tier computation;
empty when no sample from the preceding 2 hours existed, which is most rows).

Tiers, from the rules the site applies (recent rate = average new reviews a week over the latest
complete weeks, up to 8; prior rate = the up to 8 complete weeks before those). Steam supplies review history in weekly buckets for newer
games and monthly buckets for older ones; the rules apply to each bucket as supplied, so for most
older games a "week" here is one monthly bucket:

- `thriving`: in the latest snapshot of Steam's top 100 most-played.
- `healthy`: recent rate of 25 or more reviews a week, and not `cooling`.
- `cooling`: the recent rate fell against the prior rate by more than 40% (when the recent rate is
  25 or more a week) or by more than 50% (when it is between 3 and 25). Needs at least 4 prior
  complete weeks.
- `quiet`: low but present review velocity, or no new reviews but a player-count sample above zero
  in the last 7 days.
- `dormant`: no new reviews in those weeks and no player-count sample above zero in the last 7 days.
- `unknown`: no verdict could be computed. Either the game is marked as not yet released, or fewer
  than 8 weeks of weekly review history have been collected for it and it is not on the top-100
  chart. Most `unknown` games are the second kind. The site's /health page describes the other five
  tiers only.

Tiers are not recomputed for every game every hour: the job handles at most 6,000 games per run,
against a pool of about 86,700, in rolling hourly batches, so a full pass takes about 15 hours and a
tier (even `thriving`) can be about 15 hours or more behind when the file is built. See https://thegamecensus.com/health. The full rules are in the repository
README.

### `sales-calibration`

Unit-sales figures as cited on Wikidata, set against Steam review counts at about the date of each
figure. PC-only and all-platform games are in one file, told apart by `pc_only`, and are never
pooled.

Columns: `app_id`, `name`, `slug` (empty when the census has no public page for the game),
`release_date`, `era` (`2020+`, `2014-19` or `pre-2014`), `pc_only`, `units`, `units_sold_at`,
`ref_url` (the third-party page that Wikidata cites, not a Wikidata page), `reviews`, `review_source` (`snapshot`, `histogram` or `current`), `snap_date`,
`rescale_factor`, `ratio` (units divided by reviews), `position` (`below`, `within` or `above` the
estimator's multiplier range for the era).

`pc_only` is `true` only when the game's IGDB platform list is not empty and every entry is PC
(Microsoft Windows), Mac or Linux; it is `false` for any other platform, an unnamed platform, or an
empty or missing list. It describes the IGDB platform list, not what the Wikidata figure counts.

`reviews` is the count at about the figure date. Snapshot rows can be up to 14 days earlier than
`units_sold_at` (`snap_date` shows which day). Most rows (about 94% in the 2026-12-10 snapshot) come
from the weekly histogram rescaled to the current Steam total, which corrects the level of the count
but not its timing; older history is stored as monthly roll-ups, and ratios for young games from the
histogram are understated.

These games are not a random sample of Steam games. They are the games for which Wikidata lists a
unit figure. Each figure is only as reliable as the page it cites; many of those pages are developer
or publisher announcements. Reported figures usually cover all platforms, while `reviews` counts
Steam reviews only.

## Limits

- Not complete: a subset of the catalog the census tracks.
- Not real-time: each file on the live site can be up to a day behind, and a snapshot here is older
  again.
- The four files are built from separate caches, so they can disagree slightly (a game with a tier
  in one file and none in another, differing tiers). Join on `app_id`
  with that in mind.
- Not official Valve data, and the sales figures are figures as cited on Wikidata, not from Valve.

## Methodology

https://thegamecensus.com/methodology, https://thegamecensus.com/health and
https://thegamecensus.com/methodology/sales-calibration. The full column dictionary is in the
repository README: https://github.com/aimaniac555/thegamecensus-data.

## Licence

This dataset is licensed **CC BY 4.0**
(https://github.com/aimaniac555/thegamecensus-data/blob/main/LICENSE.md). The unit-sales figures in
`sales-calibration` are recorded on Wikidata; the pages they cite remain the work of their
publishers and are linked, not relicensed. The `pc_only` flag is derived from IGDB platform data; no
IGDB field itself is included.

Attribution, as the site asks for it:

> The Game Census (thegamecensus.com)

## Citation

DOI: to be added on first Zenodo release.

```bibtex
@misc{thegamecensus_data,
  author = {{The Game Census}},
  title = {The Game Census Open Data},
  year = {2026},
  publisher = {Vincony AI Ltd},
  url = {https://thegamecensus.com/data},
  note = {Snapshot 2026-12-10}
}
```

## Corrections

Email hello@thegamecensus.com with the `app_id` and the file and column in question.
