# Licence

The Game Census's compilation of the four data files in `data/`, this repository's documentation
and the script `scripts/fetch-data.sh` are licensed under the
**Creative Commons Attribution 4.0 International licence (CC BY 4.0)**:

https://creativecommons.org/licenses/by/4.0/legalcode

That is the only licence that applies to this repository's own files. Third-party material that the
files point to is not covered by it (see "Upstream sources" below).

## Summary (not a substitute for the full legal code above)

You are free to share and adapt this material for any purpose, including commercially, as long as
you give appropriate credit, provide a link to the licence, and indicate if changes were made. You
may do so in any reasonable manner, but not in any way that suggests The Game Census or Vincony AI
Ltd endorses you or your use.

Required attribution, as the site asks for it:

> The Game Census (thegamecensus.com)

The live site sends the same request in an `X-Census-Licence` header on every download:
`CC-BY-4.0; cite The Game Census (thegamecensus.com)`.

## What this licence covers

CC BY 4.0 covers The Game Census's own compilation of the four data files in `data/`
(`ccu-daily-top2000.csv`, `games-index.csv`, `health-tiers.csv`, `sales-calibration.csv`), this
repository's documentation and `scripts/fetch-data.sh`. The census is published by Vincony AI Ltd,
a company registered in England and Wales (company number 17047337).

## Upstream sources

The files contain only these kinds of content, as described on the site's open-data page
(https://thegamecensus.com/data):

- The census's own recurring observations: concurrent-player samples, Steam review snapshots and
  the health tiers computed from them.
- Facts Steam publishes publicly: game name, release date, free-to-play flag and review totals.
- In `sales-calibration.csv` only: unit-sales figures and reference links recorded on Wikidata.
  The site states that Wikidata publishes its structured data under CC0. Each reference link
  (`ref_url`) is the third-party page that Wikidata cites for the figure, not a Wikidata page. Many
  of those pages are developer or publisher announcements. They remain the work of their publishers
  and are linked, not relicensed.
- In `sales-calibration.csv` only: the `pc_only` flag, which is derived from IGDB platform data. It
  is the cohort label the site's calibration page already shows. No IGDB field itself is included.

The site shows other third-party data on its pages (for example prices, viewership, ownership
estimates and critic scores). The site states that it has not cleared the terms of those sources
for redistribution as an open dataset, and none of it is in these files.

## Trademarks and non-affiliation

The Game Census is not affiliated with Valve or with any storefront. Steam and game names are the
property of their respective owners. Nothing in this licence or repository should be read as
suggesting otherwise. The data is not official Valve data, and the unit figures in
`sales-calibration.csv` are figures as cited on Wikidata, not sales figures from Valve.

## Corrections

If a number looks wrong, or a game is mis-tracked, email hello@thegamecensus.com. See `README.md`.
