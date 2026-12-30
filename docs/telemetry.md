# Anonymous usage statistics

RymoMat sends a small set of anonymous events through
[`ol1n_telemetry`](https://github.com/lioilsources/Ol1nTelemetry) to the
developer's own server. This file is the event dictionary: it lists exactly
what `telemetryDictionary` in `app/lib/telemetry.dart` allows, and
`app/test/telemetry_test.dart` fails when the two drift apart.

Rules: no persistent identifier, no free text (poems, titles, searched words
and warm-up words never leave the device), no third-party SDK. A build without
`TELEMETRY_KEY` and `TELEMETRY_HOST` sends nothing. The switch is in Settings.
Adding an event or a property changes the privacy policy; ask the owner first.

## Common properties

Sent with every event.

| Property | Type | Values |
|---|---|---|
| `app_version` | enum | the app version (set from the release tag) |
| `platform` | enum | `ios`, `android`, `macos`, `windows`, `linux`, `other` |
| `lang` | enum | `cs`, `de`, `en`, `es`, `pt` |
| `session_band` | enum | `1`, `2`, `3-5`, `6-10`, `11+` |
| `days_band` | enum | `0`, `1`, `2-6`, `7-29`, `30+`, `pre` |
| `first_session` | bool | yes/no |
| `tester` | bool | yes/no |

## Events

### `app_open`

Cold start, or a new session after more than 30 minutes in the background.

| Property | Type | Values |
|---|---|---|
| `start` | enum | `cold`, `resume` |
| `session_band_first` | bool | yes/no |
| `days_band_first` | bool | yes/no |
| `day_first` | bool | yes/no |
| `week_first` | bool | yes/no |
| `month_first` | bool | yes/no |
| `install_week` | int | optional, 0–10000 |
| `day_index` | int | optional, 0–400 |
| `campaign` | campaign | optional, `^[a-z0-9-]{1,24}$` |

### `screen_view`

A screen appeared.

| Property | Type | Values |
|---|---|---|
| `screen` | enum | `notebooks`, `notebook`, `editor`, `warmup`, `rhymer`, `settings`, `other` |
| `prev` | enum | `notebooks`, `notebook`, `editor`, `warmup`, `rhymer`, `settings`, `other`, `none` |

### `screen_leave`

A screen was left.

| Property | Type | Values |
|---|---|---|
| `screen` | enum | `notebooks`, `notebook`, `editor`, `warmup`, `rhymer`, `settings`, `other` |
| `secs` | int | 0–86400 |
| `actions` | int | 0–100000 |

### `session_pause`

The app went to the background or is closing. Sent at once.

| Property | Type | Values |
|---|---|---|
| `active_secs` | int | 0–86400 |
| `screen` | enum | `notebooks`, `notebook`, `editor`, `warmup`, `rhymer`, `settings`, `other`, `none` |
| `screen_secs` | int | 0–86400 |

### `activation`

The first finished poem on this install. Once per install.

| Property | Type | Values |
|---|---|---|
| `secs` | int | 0–86400 |

### `feature_use`

The first use of a feature in a session.

| Property | Type | Values |
|---|---|---|
| `feature` | enum | `rhymer_search`, `import`, `share` |

### `feature_snapshot`

After `app_open` of the 3rd, 6th and 11th session: which features this install has ever used.

| Property | Type | Values |
|---|---|---|
| `f_rhymer_search` | bool | yes/no |
| `f_import` | bool | yes/no |
| `f_share` | bool | yes/no |
| `features_used` | int | 0–3 |

### `locked_tap`

The offer of other rhyme languages was opened.

| Property | Type | Values |
|---|---|---|
| `target` | enum | `language` |

### `warmup_start`

Today’s warm-up was opened. The words are not sent.

| Property | Type | Values |
|---|---|---|

### `warmup_done`

The warm-up task was finished for the first time that day.

| Property | Type | Values |
|---|---|---|

### `core_action`

The editor closed with a changed poem of at least four lines. The text is not sent.

| Property | Type | Values |
|---|---|---|
| `action` | enum | `poem_written` |

### `paywall_view`

The offer of other rhyme languages was shown.

| Property | Type | Values |
|---|---|---|

### `review_requested`

The app asked the system for the rating dialog.

| Property | Type | Values |
|---|---|---|
| `moment` | enum | `poem_written` |

### `store_review_link`

A tap on “Rate the app” in Settings.

| Property | Type | Values |
|---|---|---|
