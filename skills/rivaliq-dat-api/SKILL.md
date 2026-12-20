---
name: rivaliq-dat-api
description: >-
  Read-only owned-social analytics from Rival IQ (also written RivalIQ, RIQ,
  or Quid Compete) for the chat's Terminal team. Covers the landscapes the
  team may read (its linked Rival IQ account's and the certified industry
  landscapes), the brands tracked in each, and their metrics on Instagram,
  TikTok, Facebook, Twitter/X, and YouTube: follower counts and growth (not
  for Twitter/X), posting cadence, and engagement totals and rates, as period
  summaries or daily time series. Use it for competitive scorecards,
  rankings, and trend analyses. It cannot create landscapes, follow brands,
  or read individual posts.
  Trigger when the user mentions Rival IQ, RivalIQ, RIQ, Quid Compete, a
  landscape, competitive or owned social benchmarking, brand social metrics,
  engagement rate, follower growth, or posting cadence.
---

# Rival IQ Landscapes, Companies, and Metrics

Every call goes through `scripts/get.sh <path>`, where the path is under
`/dat/v3` and carries its own query string:

```bash
scripts/get.sh /landscapes
scripts/get.sh '/landscapes/123/metrics/summary?timePeriod=last30Days&channel=instagram'
```

The script prints `HTTP <status>` on its first line and the JSON body after
it. Quote paths that contain `&`.

## Calls

| Path | Returns |
|---|---|
| `/landscapes` | Every landscape the team may read: id, name, companies |
| `/landscapes/:landscapeId` | One landscape |
| `/landscapes/:landscapeId/companies` | The brands the landscape tracks, with their channel handles |
| `/landscapes/:landscapeId/companies/:companyId` | One brand, as `company`: an array of one |
| `/landscapes/:landscapeId/metrics/summary` | One row per brand, aggregated over the period |
| `/landscapes/:landscapeId/metrics/timeSeries` | One row per brand per day |

Start with `/landscapes` to find the landscape id; never guess one.

## Metrics parameters

- `timePeriod`: exactly one of `last7Days`, `last30Days`, `last90Days`,
  `yesterday`, `thisWeek`, `lastWeek`, `thisMonth`, `lastMonth`.
- `mainPeriodStart` and `mainPeriodEnd`: a custom range as UTC dates
  (`2026-01-01`), both inclusive, instead of `timePeriod`. Optional
  `comparePeriodStart` and `comparePeriodEnd` set the comparison range.
- `channel`: `all`, `instagram`, `facebook`, `twitter`, `tiktok`, `youtube`.
  Prefer one channel for time series; `all` returns every metric for every
  day.
- `companySet`: limits the brands to one company set of the landscape.
- `summaryType` (summary only): `periodValue` (default), `absoluteChange`, or
  `percentageChange` against the compare period. To show a value and its
  change, call the summary twice.

Metric keys are flat and channel-prefixed: `instagramFollowedBy`,
`tikTokPosts` (note `tikTok`, not `tiktok`), `facebookPostLikes`,
`youTubeSubscribers`, `twitterAllTweets`. There is no Twitter/X follower
count or follower growth, and engagement-rate keys for Twitter/X, Facebook,
Instagram, and YouTube are removed; say so instead of reporting zero.

## Limits and errors

The team shares a small allowance of Rival IQ calls: by default one call at a
time and 100 an hour. Make calls one after another, never in parallel, and
plan the fewest calls that answer the question.

| Status and `error` | What to do |
|---|---|
| 429 `rate_limited` | Do not retry now. `limit` says `concurrency` or `hourly`; the script prints its `Retry-After` header, in seconds, after the status line. Tell the user when the team can call again. |
| 413 `TooMuchHistoryRequestedError` | The period starts earlier than the landscape's plan allows. Move the start date forward; a compare period may reach back twice as far as the main period. |
| 413 `TooMuchDataRequestedError` | Brands times days is too large. Shorten the period or narrow with `companySet`. `message`, when present, is the longest main period in days that fits. |
| 404 `LandscapeNotFound` or `CompanyNotFound` | The team cannot read it. List landscapes or companies again. |
| 401 `invalid_token`, 403 `not_granted`, 503 `temporarily_unavailable` | Report `error` and `message` as they are; do not retry. |
