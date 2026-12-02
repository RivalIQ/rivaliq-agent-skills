---
name: rivaliq-api
description: >-
  Owned-social account analytics from Rival IQ (also written RivalIQ, RIQ, or
  Quid Compete) via the Rival IQ API v3. Covers the brand and competitor
  accounts tracked in a landscape on Instagram, TikTok, Facebook, Twitter/X,
  and YouTube: follower counts and growth (not available for Twitter/X),
  posting cadence, and engagement totals and rates, over time and compared across companies, plus each
  account's own posts with their engagement. Use it to check whether a brand
  or account is tracked, to create a landscape or follow more companies in
  one, and to build competitive scorecards, rankings, trend analyses, content
  strategy teardowns, channel gap detection, and brand positioning audits.
  Twitter/X posts come with identity and engagement totals only: no text,
  date, type, or link.
  Trigger when the user mentions Rival IQ, RivalIQ, RIQ, Quid Compete, a
  landscape, competitive or owned social benchmarking, brand social metrics,
  engagement rate, follower growth, or posting cadence.
---

# Rival IQ API v3 - Competitive Social Analytics

This skill teaches you how to pull owned-social data from Rival IQ's REST API
and turn it into competitive intelligence. RIQ tracks brand-owned social
accounts on Instagram, Facebook, Twitter/X, TikTok, and YouTube across a
"landscape" of competing brands, providing follower counts (except on
Twitter/X), posting activity, engagement metrics, and individual post
performance.

## Authentication

### Reading the API key

Use the `RIVALIQ_API_KEY` environment variable. If your workspace keeps local
secrets in a `.env` file, load that file before making API calls:

```bash
set -a
source .env
set +a
```

If you do not use a `.env` file, export the variable directly:

```bash
export RIVALIQ_API_KEY=<your-api-key>
```

### When the key is missing

If `RIVALIQ_API_KEY` is not set or still has a placeholder value, guide the
user:

1. Log in to [app.rivaliq.com](https://app.rivaliq.com).
2. Go to **Account -> Profile**.
3. Copy the API key shown on that page.
4. Export it in the shell or add it to a local `.env` file.

Do not commit API keys into source control.

### Using the key

- Pass the key as a query parameter named `apiKey` (camelCase). No other auth
  method works.
  ```text
  https://api.rivaliq.com/v3/landscapes?apiKey=$RIVALIQ_API_KEY
  ```
- Always use `api.rivaliq.com`, never `app.rivaliq.com`. The latter is the web
  UI and returns HTML 404s for API calls.

## Core Endpoints

All endpoints are under `https://api.rivaliq.com/v3`. Every call requires the
`apiKey` query parameter.

### 1. List Landscapes

```text
GET /landscapes
```

Returns all landscapes the account has access to. Each landscape contains a
`companies` array with channel presence details such as handles, native IDs,
and history start dates. Use this first to discover landscape IDs and company
IDs.

**Response shape:**

```json
{
  "landscapes": [{
    "id": 604606,
    "name": "Anthropologie",
    "focusCompanyId": 1942811,
    "companies": [{
      "id": 1942811,
      "name": "Anthropologie",
      "url": "https://www.anthropologie.com",
      "instagram": { "url": "...", "handle": "anthropologie" }
    }]
  }]
}
```

### 2. List Companies in a Landscape

```text
GET /landscapes/:landscapeId/companies
```

Returns the company roster with IDs and names. Useful for mapping company IDs
to brand names before pulling metrics.

### 3. Metrics Summary

```text
GET /landscapes/:landscapeId/metrics/summary?timePeriod=last90Days&channel=all
```

Returns one object per company with aggregated metrics for the period. Metrics
use a flat, channel-prefixed namespace such as `instagramFollowedBy`,
`tikTokPosts`, and `facebookPostLikes`. Note the mixed-case prefix for TikTok:
`tikTok`, not `tiktok`.

**Key query parameters:**

- `timePeriod`: exactly one of `last7Days`, `last30Days`, `last90Days`,
  `yesterday`, `thisWeek`, `lastWeek`, `thisMonth`, `lastMonth`. Nothing else
  is accepted; `last6Months`, `last12Months`, and `lastYear` fail with
  `InvalidTimePeriod`.
- `mainPeriodStart` and `mainPeriodEnd`: a custom range as UTC dates
  (`2026-01-01`), both inclusive. Use these for anything longer than 90 days.
  They cannot be combined with `timePeriod`. Optional `comparePeriodStart` and
  `comparePeriodEnd` set the comparison range.
- `channel`: `all`, `instagram`, `facebook`, `twitter`, `tiktok`, `youtube`

The same time parameters apply to time series, social posts, and bulk social
posts.

**History and volume limits**

Summary, time series, and `socialPosts` enforce two limits, and both answer
HTTP 413. Do not retry the same request; change it. `socialPosts` checks only
the main period. `bulkSocialPosts` enforces neither limit.

- `TooMuchHistoryRequestedError`: the range starts earlier than the account's
  plan allows. The limit depends on the plan, so it is not a fixed number of
  days. The compare period may reach back twice as far as the main period, so
  an explicit compare period such as the same months a year earlier can fail
  even when the main period is fine. Move the start date forward. A
  year-over-year comparison may be out of reach for the account; say so
  instead of guessing.
- `TooMuchDataRequestedError`: companies times days is too large. On summary
  and time series the days are main plus compare, and when you send no compare
  period one of equal length directly before the main period is used, so it
  counts too. The response `message`, when present, is the longest main period
  in days that would fit (on summary and time series it already leaves room
  for an equal compare period). If it is absent, no range fits: request fewer
  companies with `companySet`.

**Important fields per company:**

| Prefix | Key metrics |
|---|---|
| `instagram*` | `followedBy`, `posts`, `postLikes`, `postComments`, `postsEngagementTotal`, `averageEngagementRatePerPost` |
| `tikTok*` | `tikTokFollowers`, `tikTokPosts`, `tikTokPostLikes`, `tikTokPostsEngagementTotal`, `tikTokViews` |
| `facebook*` | `facebookPageLikes`, `facebookPosts`, `facebookPostLikes`, `facebookPostComments` |
| `twitter*` | `twitterAllTweets`, `twitterLikesOfCompanyTweets`, `twitterRetweets` |
| `youTube*` | `youTubeSubscribers`, `youTubeVideos`, `youTubePostLikes`, `youTubePostViews` |

Some metrics are never returned. The API removes these keys from summary and
time series rows: `twitterFollowers`, `twitterFollowing`,
`twitterTopMentions`, `twitterTweetEngagementRate`,
`twitterAverageEngagementRatePerDay`, `facebookPostEngagementRate`,
`facebookAveragePostEngagementRatePerDay`, `instagramPostsEngagementRate`,
`instagramAveragePostsEngagementRatePerDay`, `youTubePostsEngagementRate`,
`youTubeAveragePostsEngagementRatePerDay`, and `youTubeEngagementRateByView`.
So there is no Twitter/X follower count or follower growth; say so instead of
reporting zero or leaving the brand out. Estimated-impression metrics appear
only when the account's plan includes them.

Each metric key holds one number, and `summaryType` chooses which:
`periodValue` (the default, the main-period value), `absoluteChange`, or
`percentageChange` (the change against the compare period). Each object also
includes `mainPeriodStart/End` and `comparePeriodStart/End`, which are the
date bounds only; the compare-period values are not in the response. To show
a value and its change, call the summary twice with different `summaryType`
values.

### 4. Time Series

```text
GET /landscapes/:landscapeId/metrics/timeSeries?timePeriod=last90Days&channel=instagram
```

Returns one object per company per date. Same flat field namespace as the
summary. Use this for trend charts such as engagement over time, follower
growth curves, or posting cadence.

Tip: filter by a single channel to keep response sizes manageable. The `all`
channel returns every metric for every date, which can get large.

### 5. Social Posts

```text
GET /landscapes/:landscapeId/socialPosts?timePeriod=last30Days&channel=instagram
```

Returns individual posts. The `limit` query parameter defaults to 100 and caps
at 500; there is no paging cursor. The useful keys are `companyName`,
`companyId`, `presenceHandle`, `channel`, `postNativeId`, `message`,
`publishedAt`, `postLink`, `type`, `engagementTotal`, `engagementRate`,
`estimatedImpressions`, and `views`. `estimatedImpressions` is present only
when the account's plan includes estimated impressions; otherwise the key is
absent. These names are for `format=json`; `format=csv` uses snake_case
headers such as `published_at` and `post_native_id`.

When you need more than 500 posts, use the two-step bulk download:

```text
GET /landscapes/:landscapeId/bulkSocialPosts?timePeriod=last90Days&channel=all&twitterTweetType=all
GET /bulkDownload/:token/status
```

The first call takes the same `timePeriod` (or `mainPeriodStart` and
`mainPeriodEnd`), `channel`, `companyId`, `companySet`, `postTag`,
`searchTerm`, `postType`, `twitterTweetType`, `updatedSince`, `format`, and
`includePostTags` parameters as `socialPosts`, but not `orderBy`, `direction`,
or `limit`; sending any of those three fails with
`400 UnexpectedParameters`. It answers `202 {"token": "..."}`. Poll the
second call with that token (same `apiKey`)
until `status` changes: `1` = still running, `2` = ready, `3` = failed with an
`error` message. When `status` is `2` the response includes `href`, a
pre-signed URL for the complete file in the requested `format` (`json` or
`csv`). A non-empty export also returns `nextUpdatedSince`; pass it as
`updatedSince` on the next run. It is deliberately set 60 seconds before the
last capture, so successive files overlap: de-duplicate on `channel` +
`postNativeId` instead of appending. The file is subject to the same Twitter/X
redaction described below.

`twitterTweetType` defaults to `normal` on both endpoints, which excludes
replies and retweets. Pass `twitterTweetType=all` when you want every X post.

**Twitter/X posts are redacted**

For rows where `channel: "twitter"`, the content fields `message`,
`publishedAt`, `postLink`, `type`, `link`, `linkTitle`, `linkDescription`,
`image`, `imageLarge`, `applause`, `conversation`, and `amplification` are
always `null` because of Twitter/X's terms of service. Identity and engagement
totals remain available. Detect a withheld row with `publishedAt == null`, and
resolve `postNativeId` against the Twitter/X API if you need the text. A null
`message` means the text is withheld, not that the post had none; never
summarize a brand's Twitter/X content as absent on that basis.

Use this for:

- finding each brand's top-performing posts
- analyzing content themes that drive engagement
- comparing posting strategies across brands

### 6. Brand Positioning

```text
GET /landscapes/:landscapeId/positioning/current
```

Returns current bios, descriptions, and metadata from each brand's social
profiles. Useful for competitive positioning analysis.

### 7. Landscape Status

```text
GET /landscapes/:landscapeId/status
```

Returns `{"status": 1}` for a ready landscape and `{"status": 2}` while an
update is in progress. Check this if metrics return empty; the landscape may
still be loading data.

### 8. Create a Landscape and Follow Companies

These calls change the user's Rival IQ account. Check what is already tracked
first (List Landscapes), and get the user's go-ahead before creating a
landscape or following companies.

Send request bodies as JSON with `Content-Type: application/json`.

```text
POST /landscapes                              {"name": "Private Label Retailers"}
POST /landscapes/:landscapeId/companies/byUrl {"companyUrls": ["https://www.target.com"]}
POST /landscapes/:landscapeId/companies/byId  {"companyIds": [1942811]}
GET  /pendingOperations/:token
```

- `POST /landscapes` takes only `name` and always creates an **empty**
  landscape. Sending `companies`, `companyUrls`, `urls`, or `companyIds` to it
  fails; companies are added with the two calls below.
- `companies/byUrl` takes up to 10 company website URLs per call and answers
  `202 {"token": "..."}`. Poll `GET /pendingOperations/:token` until `status`
  is no longer `1` (pending). `2` means the operation finished, not that every
  URL was followed: read each entry under `urls`, which has its own `status`
  (`2` with a `companyId`, or `3` with an `error` that may be an object or
  empty). A top-level `3` means the whole operation failed. Rival IQ finds
  each company's social accounts from its website.
- `companies/byId` takes up to 10 existing company IDs per call (for example
  from another landscape). It answers `{"companies": [...]}` with only the
  companies named in the request, not the whole landscape; call List Companies
  for the full roster.
- `PUT /landscapes/:landscapeId` changes only `name` and `focusCompanyId`.
- A company that is new to Rival IQ may have no metrics until its history has
  loaded; check Landscape Status before pulling metrics.

## Endpoints That Exist But Were Not Tested

These are documented in the API reference but were not needed for reporting:

- `GET /landscapes/:id/postTags`
- `GET /landscapes/:id/privateData/*`

## Common Pitfalls

1. Wrong domain: `app.rivaliq.com` is the web UI. API calls go to
   `api.rivaliq.com`.
2. Wrong auth: the API only accepts `apiKey` as a query parameter. Header auth
   such as `x-api-key` or `Authorization: Bearer` fails.
3. `curl` not on `PATH` in some worktrees: use `/usr/bin/curl` explicitly.
4. "user has invalid plan": the token is recognized but the account does not
   have API access enabled.
5. Endpoint guessing: do not guess undocumented endpoint paths.
6. `postText` does not exist in the response; the post text field is `message`.
7. A null `message` on a Twitter/X row means withheld content, not empty
   content; detect it with `publishedAt == null`. See "Twitter/X posts are
   redacted" above.
8. Do not pass the token returned by `bulkSocialPosts` back to that endpoint;
   it goes to `GET /bulkDownload/:token/status`, and the data comes from the
   `href` in that response once `status` is `2`.
9. Do not guess `timePeriod` names. Only the eight listed under Metrics
   Summary exist; use `mainPeriodStart` and `mainPeriodEnd` for longer ranges.
10. Do not create a landscape to find out whether a brand is tracked. List the
    landscapes and search their `companies` first.

## What You Can Build With These Endpoints

These endpoints are composable building blocks.

**Competitive scorecards** compare follower bases, posting cadence, and
engagement rates side by side for a given period.

**Trend analysis** uses time series data to spot momentum shifts, seasonal
patterns, or campaign effects.

**Content strategy teardown** uses social posts sorted by engagement to find
what themes and content types win for each brand.

**Channel gap detection** compares where brands invest against where audiences
engage, surfacing under-invested channels.

**Brand positioning audit** compares current profile bios and descriptions
across a landscape.

### Combining with ConvTPC earned data

RIQ covers owned social. ConvTPC covers earned social. Combining them unlocks
insights neither source has alone:

| RIQ (Owned) | ConvTPC (Earned) | Unlocked Insight |
|---|---|---|
| Posting frequency by channel | Conversation volume by channel | Where the brand invests vs. where the audience talks |
| Engagement rate per post | Earned engagement per mention | Owned content resonance vs. organic buzz |
| Zero TikTok posts | Millions of earned TikTok engagements | Channel gap: audience is there, brand is not |
| Top-performing post themes | Subtopic discovery themes | What the brand pushes vs. what consumers discuss |
| Follower counts | Unique author counts | Owned audience size vs. earned conversation reach |
| Brand positioning (bios) | Consumer language (subtopics) | How the brand describes itself vs. how consumers describe it |

## Response Parsing Tips

- Metric fields use camelCase with a channel prefix such as
  `instagramPostsEngagementTotal` or `tikTokFollowers`.
- Engagement rate fields are decimals, not percentages.
- Time series dates are ISO strings.
- Social post `engagementTotal` sums likes, comments, and shares where the
  platform exposes them.
- The `comparePeriod` fields in summary responses are date bounds. For
  period-over-period change, request `summaryType=absoluteChange` or
  `percentageChange`.
