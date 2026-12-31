# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0/).

## [Unreleased]

## [0.21.0] - 2026-12-31

### Changed

- Development and dummy GitHub tags move to Recording Studio `v7.17.0` (`~> 7.17`), FlatPack `v0.5.42` (`~> 0.5`), Accessible `v0.71.0` (`~> 0.71`), Attachable `v0.50.0` (`~> 0.50`), Cache `v0.11.0` (`~> 0.11`), Logs `v0.10.0` (`~> 0.10`), Metrics `v0.12.0` (`~> 0.12`), Trashable `v1.4.0` (`~> 1.4`), API `v1.34.0` (`~> 1.34`), Admin `v2.35.0` (`~> 2.35`), Icons `v0.6.0` (`~> 0.6`), MCP `v0.58.0` (`~> 0.58`), Moveable `v6.2.0` (`~> 6.2`), Notifications `v0.33.0` (`~> 0.33`), Oauth `v0.30.0` (`~> 0.30`), and Site Settings `v0.7.1` (`~> 0.7`). The dummy also pins Root Switchable `v0.23.0` (`~> 0.23`). Admin needs Orderable, so development and the dummy pin Orderable `v0.13.0` (`~> 0.13`). Gemspec floors stay the same, so runtime dependency floors do not change. These pins are development and test dependencies.
- Development and dummy Puma pins loosen from the exact `8.1.2` pin to `~> 8.2` so the lockfiles can take Puma `8.2.1` or later.
- Security: lockfile-only dependency updates (root: `debug` 1.11.1 → 1.13.3, `nokogiri` 1.19.7 → 1.20.0, `puma` 8.1.2 → 8.2.1, `rdoc` 8.1.0 → 8.2.0, `simplecov` 1.3.2 → 1.3.3; dummy: `debug` 1.11.1 → 1.13.3, `nokogiri` 1.19.7 → 1.20.0, `puma` 8.1.2 → 8.2.1).

### Upgrade notes

- Bump to `0.21.0`. There is no Downloadable migration.
- Hosts that load Admin `2.33` or later add `recording_studio_orderable`, run the Orderable and Trashable migrations, register `AdminHomeWidget`, and turn Ordering on for the admin root.
- Hosts that configure Recording Studio API `1.26` or later set `config.root_type` (this dummy uses `"Workspace"`) and remove `api_management_authorization_required`.
- Hosts that load Attachable `0.39` or later run the rights-confirmation and slot migrations. Hosts that load MCP `0.57` or later run the event-delivery and usage-log error-detail migrations.

## [0.20.0] - 2026-12-24

### Added

- Additive download notification type mappings. Hosts and domain gems call `config.register_download_notification_type` with `recordable_type:`, `action:`, or both. Separate callers do not overwrite each other. Registering the same key again replaces that entry. Unmapped downloads still use `:downloadable_downloaded`. Set `config.register_fallback_notification_type = false` to skip registering the generic type. Downloadable still owns recipients, `NotifyDownloadJob`, URL resolution, and the idempotency key.
- Dummy locks `bootsnap` 1.27.1, `kamal` 2.13.0, and `rdoc` 8.2.0 so Bundler Audit clears the December 2026 advisories.

### Upgrade notes

- Bump to `0.20.0`. There is no Downloadable migration.
- Hosts that configure nothing keep `:downloadable_downloaded`.
- Register a custom Notifications type in the domain gem, then map it with `config.register_download_notification_type`. Custom types should declare `params: [:item]`.
- Set `config.register_fallback_notification_type = false` only when every downloadable type has its own mapping.

## [0.19.0] - 2026-12-22

### Added

- Optional Recording Studio Notifications integration. When that gem is loaded and `config.notifications_enabled` is true (the default), a successful download log enqueues `NotifyDownloadJob`. The job notifies actors who can view download history, skips the downloader, and uses the idempotency key `downloadable/download_log/:id`. Copy names the item only. The default link opens `download_logs` (or `download_logs_rollup` when that is the registered screen). Hosts override recipients and the URL with `config.notification_recipients` and `config.notification_url`. Default delivery is in-app. Available channels follow the channels registered with Notifications. Recording Studio Notifications stays out of the gemspec.
- Dummy and development lock `action_text-trix` 2.1.21, `crass` 1.0.10, and `rubyzip` 3.9.0 so Bundler Audit clears the December 2026 advisories.

### Fixed

- Dummy Admin treats Root Switchable's current root as unset when the actor cannot view that workspace. A page-only editor can open that page's download widgets when CI seeds leave Client Workspace as the fallback root.

### Upgrade notes

- Bump to `0.19.0`. There is no Downloadable migration.
- Hosts that want download notices add `recording_studio_notifications`, run its migrations, mount its engine, and set `actor_resolver` and `current_root_resolver`. Register extra channels such as `:email` or `:push` before Downloadable registers `:downloadable_downloaded`.
- Set `config.notifications_enabled = false` to keep Notifications loaded and skip download notices. Override recipients with `config.notification_recipients` and the link with `config.notification_url`.

## [0.18.0] - 2026-12-15

### Added

- Recording-scoped widgets on the existing `downloads` section: `downloads.recent` (last 4 weeks, with the change versus the previous period), `downloads.total` (all-time count), and `downloads.top_items` (busiest items in the period). Counts are the access recording and its kept subtree. `blast_radius` is `:recording`, so the widgets render on a root or a descendant, on any Admin surface. An actor without `downloadable.view_logs` sees an empty count and no names. Top items also omit a recording that actor cannot view. Each link opens `download_logs_rollup` for the access recording on the current surface.

### Changed

- `recording_studio_downloadable_history_link` follows the Admin surface that matches the request. A page under `/stats` links to `/stats/screens/…`. A request that is not under a mounted surface still uses the default mount.
- Development and the dummy lock `rack` 3.2.9 and `websocket-driver` 0.9.2 so the lockfile clears the December 2026 advisories on 3.2.8 and 0.9.1.

### Upgrade notes

- Bump to `0.18.0`. There is no migration.
- On recordables that already list admin sections, add `section :downloads` beside those sections. Recordables that do not declare sections already include it. Do not replace an open list with only `:downloads`, or Admin will hide screens that list does not link, including plain `download_logs`.
- Site widgets (`site_downloads.*`) and the site overview are unchanged.

## [0.17.0] - 2026-11-30

### Added

- Site-wide Admin section `site_downloads` and overview screen `site_download_logs` for staff who can open the admin root. Widgets are `site_downloads.recent` (last-4-weeks trend with that period's count and the change versus the previous period), `site_downloads.total` (all-time count), and `site_downloads.top_items` (each item's period count beside its name). The overview filters by period, group by, Who, Workspace, Action (`download_action=`), Kind, and Item (`item=`). The chart reuses Metrics `download_logs.over_time` with `scope: :site` and `site_authorized: true`.
- Indexes on `recording_studio_downloadable_download_logs`: `occurred_at`, and `(occurred_at, recording_id)`.
- Development and the dummy lock `websocket-driver` 0.9.1 (`websocket-extensions` 0.3.0) so the lockfile clears GHSA-pf93-24xc-xgxc.

### Changed

- The per-recording `downloads` section and the `download_logs` / `download_logs_rollup` screens are unchanged. The dummy admin mount resolves the admin root for site screens and still uses `recording_id` for per-recording history.

### Upgrade notes

- Bump to `0.17.0`. Run `bin/rails generate recording_studio_downloadable:migrations` and migrate. The new migration only adds indexes.
- Enable `section :site_downloads` on the host admin root (`AllowsAdminSections`). Set `RecordingStudioAccessible.admin_root_resolver`. Point the Admin access recording at that root for site screens. There is no new Accessible action.
- Do not pass `recording_id` to filter the site overview. Use `item=`. See [UPGRADING.md](UPGRADING.md).

## [0.16.1] - 2026-11-23

### Added

- One named MCP tool per recordable that opted into Downloadable. The name comes from `RecordingStudioMcp.tool_name(type, :download)` (`download_press_kit` for a Press kit). The label comes from `RecordingStudio.recordable_type_label`. The tool requests or builds the ZIP in the background and returns package status (`state`, `ready`, `stale`, `failed`). It does not return ZIP bytes or a URL. The file is fetched through the authorized package route. Types that did not opt in get no tool. There is no generic `download` tool and no Download type. Recording Studio MCP stays optional. Tools register when MCP is loaded. The `>= 0.45`, `< 0.46` floor is the Gemfile pin.

### Changed

- OpenAPI copy for `:downloadable_download` (POST) and `:downloadable_package_status` (GET) is written for an API client. Each description names the HTTP method, the package status fields (`state`, `ready`, `stale`, `failed`, `failure_message`), and the not-found, download-gate, and rate-limit outcomes. MCP tool text stays in `McpCopy`.
- Require `recording_studio` `>= 7.9.1`, `< 8.0`. Development and the dummy pin tag `v7.9.1` (`~> 7.9`). `enabled_recordable_types_for` loads configured recordable types, so named MCP tools and the admin download history scope no longer preload them.

### Upgrade notes

- Bump to `0.16.1`. No Downloadable migration. Hosts need Recording Studio `7.9.1` or newer, below `8.0`. Development and the dummy pin tag `v7.9.1` (`~> 7.9`).
- Hosts that mount Recording Studio MCP include each `download_<public name>` tool on the server and `register_type` those recordables. The tool calls `:downloadable_download`. A separate package-status tool is not registered. The generic `capability_action` name is not how this action is registered.
- Development dummy pins Recording Studio MCP `v0.45.2` (`>= 0.45`, `< 0.46`), Oauth `v0.26.0`, Site Settings `v0.7.0`, and API `v1.21.3`. That pin is the MCP floor. See [UPGRADING.md](UPGRADING.md).
- Dummy pins Puma `8.1.2`, Brakeman `8.1.1`, net-ssh `~> 7.3.10`, and Ruby `3.3.14`. Development pins Puma `8.1.2` and Ruby `3.3.14`.

## [0.16.0] - 2026-11-19

### Changed

- Development and the dummy pin Recording Studio `v7.8.0` (`~> 7.8`), FlatPack `v0.2.0` (`~> 0.2`), Accessible `v0.58.0` (`~> 0.58`), API `v1.21.2` (`~> 1.21`), Attachable `v0.34.0` (`~> 0.34`), Cache `v0.8.0` (`~> 0.8`), Icons `v0.5.0` (`~> 0.5`), Logs `v0.9.0` (`~> 0.9`), Metrics `v0.10.0` (`~> 0.10`), Moveable `v6.1.0` (`~> 6.1`), and Trashable `v1.3.0` (`~> 1.3`). The dummy also pins Admin `v2.20.0` (`~> 2.20`) and Root Switchable `v0.17.0` (`~> 0.17`).
- Hosts MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not.
- The dummy adds `config/recording_studio_api.yml` so Recording Studio API 1.21 can boot. Settings stay in the initializer.

### Upgrade notes

- Bump to `0.16.0`. No Downloadable migration. Gemspec runtime floors are unchanged.
- Hosts MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not.
- flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.

## [0.15.0] - 2026-11-15

### Changed

- Require `recording_studio` `>= 7.0`, `< 8.0`. Development and the dummy pin tag `v7.0.0`.
- Recording Studio runtime dependencies use open lower bounds and no upper cap: Accessible `>= 0.44.0`, Attachable `>= 0.28.0`, Cache `>= 0.5`, Logs `>= 0.8.0`, Metrics `>= 0.9.0`.
- Development and the dummy pin the core 7 ladder: Accessible `v0.44.0`, Attachable `v0.28.0`, Cache `v0.6.3`, Logs `v0.8.0`, Metrics `v0.9.0`, Trashable `v0.17.0`, API `v0.24.0`, Moveable `v5.0.0`, Icons `v0.2.1`, Root Switchable `v0.16.0`, Admin `v2.16.0`, and FlatPack `v0.1.376`.
- Creating a root uses `RecordingStudio.create_root_recording!(recordable, actor:)`. `root_recording_for` only finds an existing root.
- The dummy authorizes writes with `config.authorize_write` and does not set `allow_unauthorized_writes`.
- Kept recordings use `Recording.kept`. Trashable 0.17 no longer provides `kept_sql`.
- Dummy and development pin Puma `8.1.0`. The dummy also requires `msgpack` `>= 1.8.7`.

### Upgrade notes

- Bump to `0.15.0`. No Downloadable migration. Requires Recording Studio `7.0` or newer, below `8.0`.
- Replace root creation with `create_root_recording!`. Query kept rows with `Recording.kept`. Set `config.authorize_write`. See [UPGRADING.md](UPGRADING.md).

## [0.14.1] - 2026-11-15

### Changed

- Allow recording_studio < 8.0 (core 7 phase 1). The gemspec keeps `recording_studio` `>= 6.7.1` and allows `< 8.0`. Development and the dummy stay on core 6.x.

### Upgrade notes

- Bump to `0.14.1`. No migration. The lower bound stays `>= 6.7.1`. Hosts below `8.0` need no other change. This release does not call core 7 APIs. See [UPGRADING.md](UPGRADING.md).

## [0.14.0] - 2026-11-14

### Added

- Optional `downloadable_cache_key(action:, export_scope:)` on the recordable. The value must change whenever any file in the ZIP changes. Downloadable mixes in action and export scope and stores the result on the package. `ready?`, `stale?`, status, and show compare that stored key and do not build the file manifest. `GeneratePackageJob` is the only path that collects files. It reads the key before the file list and again after the zip is built. If the key changed during the build, the package stays pending and another build is queued.
- Optional `downloadable_empty?` on the recordable so status, show, and enqueue can skip the file list. The dummy press kit defines both hooks. Workspace stays on the full fingerprint.

### Changed

- Status enqueues a build only when the package is missing or stale and no build is already pending or processing. The claim is a locked conditional update, so overlapping polls enqueue one job. A failed package is not retried by polling.
- Without the cache key hook, status still uses the full file fingerprint. That work is memoized for the request. The default is not recording id plus `updated_at`.
- Show serves a ready archive when the stored key matches. It does not rebuild the manifest to prove the bytes.

### Upgrade notes

- Bump to `0.14.0`. No migration. Recording Studio stays `>= 6.7.1`, `< 7.0`.
- To make status cheap, define `downloadable_cache_key` and, when the ZIP can be empty, `downloadable_empty?` on the recordable. See [UPGRADING.md](UPGRADING.md).
- Packages built before the hook do not match the new key. The next status poll or download queues one rebuild. Hosts with no hook keep the file fingerprint and do not rebuild for this change.

## [0.13.2] - 2026-11-14

### Changed

- Recording's download-log association and invalidation `after_commit` register once through `RecordingStudio.configuration.hooks.extend_model(:recording)`. Core applies that extension when the Recording class is loaded or reloaded. The `:downloadable` capability registers from the engine only.

### Upgrade notes

- Bump to `0.13.2`. No migration. No host changes. Recording Studio stays `>= 6.7.1`, `< 7.0`. See [UPGRADING.md](UPGRADING.md).

## [0.13.1] - 2026-11-14

### Changed

- Require `recording_studio` `>= 6.7.1`, `< 7.0`. The open lower bound is the reload fix in Recording Studio `6.7.1`. Development and the dummy pin tag `v6.10.0`.
- Development and dummy Gemfiles pin the current Recording Studio ladder by GitHub release tag: FlatPack `v0.1.356`, Accessible `v0.32.0`, Attachable `v0.23.0`, Cache `v0.6.3`, Logs `v0.7.4`, Metrics `v0.8.0`, Trashable `v0.14.0`, API `v0.23.0`, Moveable `v4.1.1`, Icons `v0.2.1`, and Root Switchable `v0.15.0`. Admin stays `v2.13.0`.
- Attachable `0.23` requires Recording Studio API `~> 0.23`, so the root Gemfile pins API, Moveable, and Icons. The test bundle no longer widens sibling `recording_studio` requirements.
- The dummy app copies Recording Studio `6.9`'s events migration so `recording_studio_events.root_recording_id` is required.

### Upgrade notes

- Bump to `0.13.1`. No Downloadable migration. Requires Recording Studio `>= 6.7.1` and `< 7.0`.
- Hosts on Recording Studio `6.9` or newer run core's events migration. See [UPGRADING.md](UPGRADING.md).

## [0.13.0] - 2026-11-13

### Added

- Optional `downloadable.stats` gate through `RecordingStudio.check_gate`, after `downloadable.view_logs`. Hosts register with `RecordingStudio.register_gate`. No checks means allow. A deny hides the history screens, the history link, and download log metrics. A deny with `redirect_to` redirects HTML requests for `download_logs` and `download_logs_rollup`. Metrics stay denied and do not redirect. A check that raises denies.

### Changed

- Require `recording_studio` `>= 6.7.0`. Development and the dummy pin tag `v6.7.0`.

### Upgrade notes

- Bump to `0.13.0`. No migration. Requires Recording Studio `6.7.0`.
- Hosts coming from core older than `6.5.0` need `config.authorize_write` or `config.allow_unauthorized_writes`. See [UPGRADING.md](UPGRADING.md).

## [0.12.0] - 2026-11-12

### Added

- Recording Studio API capability actions `:downloadable_download` (POST) and `:downloadable_package_status` (GET) on `:downloadable`. Handlers authorize through `context.access_grant.authorize!` and `Authorization.authorize!`, look up the recording in the grant's root, then call `downloadable_generate!` or read `downloadable_package`. `:downloadable_download` builds or queues the ZIP and returns status, not a URL. Recording Studio API `required_role` is the global `Api.download_role` (`config.auth_roles` `:download`, default `:view`). A weaker per-type `auth_roles` value is refused by Recording Studio API first. MCP needs no extra code. Hosts still list the actions on each recordable type API. A colliding action name raises instead of being skipped.

### Changed

- Download log metrics register `api_authorize` with the same Accessible check as Admin history (`downloadable.view_logs`, edit).

### Upgrade notes

- Bump to `0.12.0`. No migration.
- Enable `:downloadable_download` and `:downloadable_package_status` on recordable type APIs that should expose them. See [UPGRADING.md](UPGRADING.md).

## [0.11.1] - 2026-11-12

### Fixed

- The install generator no longer appends `lazyLoadControllersFrom("controllers/recording_studio_downloadable", application)` to the host Stimulus entrypoint. That call scans every `data-controller` and logs `Failed to autoload controller`. The importmap pin stays. `lazyLoadControllersFrom("controllers", application)` already resolves `recording-studio-downloadable--package`.

### Upgrade notes

- Bump to `0.11.1`. No migration.
- Delete `lazyLoadControllersFrom("controllers/recording_studio_downloadable", application)` from `app/javascript/controllers/index.js` if it is there. See [UPGRADING.md](UPGRADING.md).

## [0.11.0] - 2026-11-12

### Changed

- The admin download history screen title is Downloads. The Downloads section link stays Download history.
- Both download history tables are headed Download log (`history.table_title`). Admin's own default heading is Table data.
- That screen no longer shows a subtitle.
- Group by on that screen defaults to week. Day, week, and month stay available.
- Download history uses Admin 2.12 scoped recordings on `download_logs_rollup`. That screen lists the anchor and kept descendants on the history allowlist. The plain `download_logs` screen stays one recording. The 0.10 `scope=subtree` query is replaced. Kind is one `recordable_type`. Within is `item_<underscored_type>=` for one item and everything under it.
- The person filter is labeled Who. Kind and the within filters replace the What select. The What column stays when the rollup is on.
- `history_recordable_types` sets the allowlist. `nil` means every type that opted in with `.to`.
- `download_logs?recording_id=` stays one recording, with period, group by, and Who. Descendants, Kind, and within filters live on `download_logs_rollup`. The history helper opens that screen for `rollup: true` or a `recordable_type`.
- The history line chart uses a straight stroke. A smooth curve was drawn in 0..1 on Admin's 0..max count axis, so a week of 3 downloads looked like a fraction.
- Development and dummy apps pin Admin `v2.12.0`, Recording Studio `v6.3.0`, and Flatpack `v0.1.341`. The gemspec still allows Recording Studio `>= 6.1.0`. Admin stays a host dependency.

### Upgrade notes

- Bump to `0.11.0`. No migration.
- The screen title key is `recording_studio.downloadable.history.screen_title` (English "Downloads"). `history.title` still labels the section link.
- `history.subtitle` is removed. Added `history.who` ("Who"), `history.kind` ("Kind"), `history.within_all` ("All items"), and `history.table_title` ("Download log").
- Replace `?scope=subtree&recordable_type=` links. `recording_studio_downloadable_history_link` takes `rollup:` and one `recordable_type:` string. `scope:` raises. See [UPGRADING.md](UPGRADING.md).

## [0.10.2] - 2026-11-05

### Changed

- Development and dummy lockfiles take Rails `8.1.4.1`, rack `3.2.8`, nokogiri `1.19.7`, loofah `2.25.3`, and rails-html-sanitizer `1.7.2`. Dummy net-ssh stays `7.3.8`.

### Upgrade notes

- Bump to `0.10.2`. No migration. No runtime behavior change.

## [0.10.1] - 2026-11-02

### Changed

- Stop tracking SimpleCov root and dummy `coverage/` output. `.gitignore` already ignored `coverage/`.
- README intro matches the gemspec: Recording Studio `>= 6.1.0`.

### Upgrade notes

- Bump to `0.10.1`. No migration. No runtime behavior change.

## [0.10.0] - 2026-10-29

### Added

- Admin download history can open an authorized **anchor** recording plus its Core descendants (`scope=subtree`). Optional `recordable_type` limits that tree to declared types for host links. The subtree screen has a What filter of concrete items by name. Auth stays `downloadable.view_logs` on the anchor. The anchor does not need to be downloadable.
- `recording_studio_downloadable_history_link` accepts `scope:` and `recordable_type:`. Omit them and the link is unchanged.
- Subtree tables add a What column with the item name.

### Upgrade notes

- Bump to `0.10.0`. No migration.
- Single-recording `?recording_id=` links stay the same. See [UPGRADING.md](UPGRADING.md).

## [0.9.0] - 2026-10-27

### Changed

- Require `recording_studio >= 6.1.0`. Development and dummy Gemfiles pin GitHub tag `v6.1.0` and Flatpack commit `1fcbafe94f8eb118f0a22182f63f5110fcc97a56` (`0.1.319`). Flatpack stays out of this gemspec. `view_component` stays `>= 4.14, < 5` via Flatpack.
- `RecordingStudioDownloadable::Configuration#layout` defaults to `nil`. `nil` uses `RecordingStudio.configuration.layout`, then `recording_studio/default_layout`. The engine controller calls `recording_studio_layout`.
- Dummy pages set `content_for :title` and `content_for :subtitle`. Back uses `flat_pack_page_nav`. The sidebar shell renders one page heading. `FlatPack::Card` calls no longer pass `style:`.
- Accessible pin is `v0.22.0`. Attachable pin is `v0.22.0`. Trashable pin is `v0.12.0`. Admin pin is `v2.7.0`. Root Switchable pin is `v0.11.0`. Cache pin is `v0.5.1`. Logs pin is `v0.7.0`. Metrics pin is `v0.6.1`. Cache, Logs, and Metrics still declare `recording_studio ~> 4.2`, so the test bundle widens that requirement.

### Upgrade notes

- Bump to `0.9.0`. No migration. Hosts on Recording Studio 4 cannot install this version.
- See [UPGRADING.md](UPGRADING.md).

## [0.8.1] - 2026-10-22

### Changed

- Lifted the `recording_studio_logs` gemspec ceiling to `< 1.0` (`>= 0.4.1`, `< 1.0`). CI tested with Logs 0.5.0. No code change.

### Upgrade notes

- Bump to `0.8.1`. No migration. Pin `recording_studio_logs` as before (GitHub tag `v0.5.0` still matches). Hosts may take any Logs release in `>= 0.4.1, < 1.0`.

## [0.8.0] - 2026-10-21

### Added

- `recording_studio_logs` (`>= 0.4.1, < 0.6`). Development and dummy Gemfiles pin GitHub tag `v0.5.0`.
- RecordingStudioLogs registration for the existing download log only (`partition_interval: nil`, `root_column: :root_recording_id`, retention `:indefinite`). No daily summary table.
- `root_recording_id` on `recording_studio_downloadable_download_logs`, backfilled from the recording root. New inserts stamp it. Existing rows stay in the same unpartitioned table.

### Changed

- Lint and Security GitHub Actions use Ruby `3.3` instead of `.ruby-version` (`3.3.6`), so `ubuntu-latest` can install a current 3.3 patch.

### Upgrade notes

- Bump to `0.8.0`. Pin `recording_studio_logs` to GitHub tag `v0.5.0`.
- Run `bin/rails generate recording_studio_logs:migrations` if Logs run tables are not already present, then `recording_studio_downloadable:migrations` and `db:migrate`.
- Do not schedule Logs partition jobs. This log has no aggregations, so Logs retention never drops its rows. The gem's own pruner still deletes.

## [0.7.2] - 2026-10-20

### Changed

- 0.7.2 carries the Metrics 0.5 `{ x:, y: }` chart series change from #23. Download history charts pass `RecordingStudioMetrics::Admin.chart_series` through unchanged; Metrics 0.5.0 already emits `{ x:, y: }` points, so this gem no longer remaps `[date, value]` pairs. GitHub tag `v0.7.1` was published on an earlier commit, so that change ships here.

### Upgrade notes

- Bump to `0.7.2`. No migration.
- The gemspec now depends on `recording_studio_metrics >= 0.5.0`. Pin the GitHub tag `v0.5.0`. History charts expect `{ x:, y: }` points from `chart_series`.

## [0.7.1] - 2026-10-20

### Note

- Main briefly numbered this gem `0.7.1` after #23, but tag `v0.7.1` and its GitHub release already pointed at an earlier commit. Use `0.7.2`.

## [0.7.0] - 2026-10-15

### Added

- `register_download_gate` so a host can pause `PackagesController#show` until its own steps are done. HTML redirects to `continuation_url`. Iframe and XHR requests get `409` with `{ "continuation_url": "..." }`. The autostart flag is cleared. Rate limits, enqueue, and the download log wait until the gate is satisfied. `create` and `status` stay gate-free.
- The download button renders the gate component, and does not mount the poller, while the person is allowed and the gate is unsatisfied.
- The package Stimulus controller sends the top window to `continuation_url` on a `409` from `show`, unless the page cancels `recording-studio-downloadable:download-gate` and keeps the person there (for example to open a modal).
- `recording_studio_downloadable_button` accepts a block. With a `data-downloadable-progress` element inside, the package poller updates that bar from status (`missing`, `pending`, `processing`, `ready`) and writes every status into `[data-downloadable-progress-label]`. It then reveals `data-downloadable-started`. Without the block, the button is unchanged.
- `jsonb` `metadata` on `recording_studio_downloadable_download_logs` (default `{}`, no GIN index). `DownloadLog.record!` keeps a flat sanitized snapshot from `metadata_for` at the existing log point, immediately before the signed archive URL. Bad entries are dropped and reported. The download still proceeds. History stays when and who.

### Upgrade notes

- Bump to `0.7.0` and run the new download-logs migration (`metadata jsonb`, default `{}`). Existing rows get `{}`. Nothing else is backfilled.
- Actions with no registered gate behave as before. Hosts that want a pre-download step call `register_download_gate`. In-progress answers stay on the host. Downloadable does not open a draft row.
- Metadata keys must match `[a-z0-9_]{1,40}` (at most 32), values must be scalars, strings at most 200 characters, and the document at most 2KB. History and metrics do not show metadata.
- Presskits image archives still bypass the gate until Presskits routes them through a Downloadable action. Presskits builds the form and registers `Presskits::KitDownloadGate`.

## [0.6.0] - 2026-10-14

### Added

- Append-only `recording_studio_downloadable_download_logs` for authorised downloads that were started. One insert in `PackagesController#show`, immediately before the signed archive URL. Insert failures are reported and do not block the ZIP.
- Access-aware `recording_studio_downloadable_button`. Denied people see the component registered for that action, or nothing.
- Download history is a RecordingStudioAdmin screen (`download_logs`) when that gem is loaded. It keeps Accessible action `:"downloadable.view_logs"` (default role `:edit`). Filters are period presets (Last 7 days, Last 4 weeks by default, Last 3 months, Last 12 months, All time), group by, and person. The table is when and who. The chart uses `RecordingStudioMetrics::Admin.chart_series`.
- Optional Metrics registration (`download_logs.total`, `download_logs.over_time`) when RecordingStudio_metrics is loaded. Callers pass `MetricsRegistration.context_for`, which scopes the relation to the recording.

### Upgrade notes

- Bump to `0.6.0` and run the new download-logs migration. Nothing is backfilled. Download logs are new exhaust, not recordings and not `recording_studio_events` rows.
- Register a denied component per download action if the button should offer something other than silence.
- History is separate from download permission. Mount RecordingStudioAdmin and resolve `recording_id` to the recording in `access_recording_resolver` (see the README). Override `:"downloadable.view_logs"` through Accessible `action_audiences` when edit/admin is the wrong bar. There is no engine `/downloads` route.
- History filters are `period` (`last_7_days`, `last_4_weeks`, `last_3_months`, `last_12_months`, `all_time`; missing means `last_4_weeks`), `group_by`, and `person`.

## [0.5.0] - 2026-10-13

### Changed

- Rate limiting now uses shared `RecordingStudioCache::RateLimiter` (recording_studio_cache `~> 0.5`, git tag `v0.5.0`) instead of a bespoke counter. Public `RateLimiter` methods, `config.rate_limits`, `config.cache` / `cache_store`, key shapes (`rs_downloadable:rate:…`), fixed windows, 429 responses, blank/nil/`<= 0` limit skips, blank-key skips, NullStore / unusable-cache short-circuit, string periods (via `to_i`), and fail-open `StandardError` handling match main.
- Storage-only: counter keys now also receive a TTL equal to the period (shared `rails_cache` backend). Counting is unchanged because the fixed-window segment is already part of the key name; keys simply expire instead of lingering until eviction.

### Upgrade notes

- Bump to `0.5.0`. No migration.
- Pin `recording_studio_cache` to GitHub tag `v0.5.0` (not RubyGems), gemspec `~> 0.5`.
- Rate-limit config and counting behavior stay the same. Cache entries for counters may disappear after one period (storage cleanup only).

## [0.4.0] - 2026-10-13

### Added

- English Rails I18n keys for non-view copy under `recording_studio.downloadable` (controller flashes, button labels, Stimulus poll strings, and raise/persist error notices) resolve through `Copy.t` with English `default:` so a host locale without a fallback never shows "translation missing".
- Host English override coverage: test-only fixture `test/dummy/test/locales/downloadable_host_override.en.yml` loaded via `I18n.backend.load_translations` (no `I18n.load_path` mutation) plus a real-page assert.
- Always-loaded boot-order guard `test/dummy/config/locales/recording_studio_downloadable_host.en.yml` for the rarely shown `notices.timeout` key, with a render assert on the home Download control data attribute.
- Locale regression: every `lib/**/*.rb` file must not mention `i18n.load_path` / `I18n.load_path`.
- Render-level asserts for Download button labels, Stimulus data values, and create flashes (`Building ZIP…` / `Download is ready.`).
- Locale-aware asserts for authorization / rate-limit / empty-source / archive-too-large `Copy.t` call sites (French override plus English `default:`).

### Changed

- Controller flashes, helper button labels, Stimulus data attributes, and the existing raise/persist `Copy.t` call sites (authorization, rate limits, empty source, archive-too-large) pass English `default:` on every lookup. Locale-aware messages stay as on 0.3.0; English output stays byte-identical.
- Removed the explicit `I18n.load_path` append from `lib/recording_studio_downloadable.rb`. The engine exposes `config/locales` through Rails as usual (dummy boot-order host override proves host locale files still win).

### Upgrade notes

- Bump to `0.4.0`. No migration.
- English hosts need no change. Copy `recording_studio.downloadable.*` keys into host locale files when translating.
- Hosts override by defining the same nested keys in their own `config/locales`.
- Generator CLI text, developer `ArgumentError`s, unsupported-source / missing-manifest messages, icon/style tokens, and stored archive filenames stay untranslated.
- Stimulus JS keeps English defaults for `readyText` / `preparingText` / `retryText` / `notReadyText` / `timeoutText` when data attributes are absent.

## [0.3.0] - 2026-10-10

### Added
- Per-action download types via `Downloadable.to(..., action:)`. The default action is derived from the recordable type (`Workspace` → `:"workspaces.download"`).
- Package identity `recording_id + action + export_scope + format`, with a migration that backfills existing rows to the default action and `public` scope.
- Authorization through Accessible 0.14 `authorized_action?` and `config.action_audiences`. Optional `downloadable_available_for?(actor:, action:)` runs after the audience check.
- Anonymous-safe engine endpoints: inherited host auth/tenant callbacks are skipped; every `show` / `create` / `status` request still authorizes the same way.
- Anyone who passes the full authorization for that action (Accessible `authorized_action?` plus `downloadable_available_for?`) may enqueue a build when the package is missing or stale, including anonymous actors when the audience is `public`. Unauthorized requests never enqueue. Builds are deduplicated (one in-flight job per recording + action + export_scope + format). `show` and `create` stay rate-limited; `status` may enqueue only when authorized and nothing is in flight (missing or stale, never a failed retry).
- Host API for subscribers: `recording.downloadable_generate!(action:, export_scope:, ...)` and `recording.downloadable_invalidate!(immediate: true)`. Downloadable does not depend on Publishable.
- Fingerprints include action and export scope and are re-checked before serving.
- Immediate invalidation for attachment removal and trash; debounced rebuilds (30–60s) for ordinary content changes once a package exists.
- Per-action rate limits (IP, actor, recording), concurrent build cap, and host `max_zip_bytes`.
- I18n under `recording_studio.downloadable.*`.

### Changed
- Dummy and root GitHub pins: Accessible `v0.14.0`.
- README documents the Accessible action API. Signed storage URLs are described as bearer links until expiry (default 5 minutes).

### Upgrade notes
1. Pin `recording_studio_accessible` to GitHub tag `v0.14.0` (not RubyGems).
2. Copy and run the new Downloadable migration, plus Accessible's `AccessConstraint` / `AccessRule` migrations if you use action audiences:

   ```bash
   bin/rails generate recording_studio_downloadable:migrations
   bin/rails generate recording_studio_accessible:migrations
   bin/rails db:migrate
   ```

3. Configure each download action:

   ```ruby
   RecordingStudioAccessible.configure do |config|
     config.action_audiences[:"workspaces.download"] = {
       allowed: %i[granted],
       default: :granted,
       granted_roles: %i[view edit admin],
       granted_override: true,
       manage_role: :admin
     }
   end
   ```

   Add `public` to `allowed` only when anonymous downloads should succeed. Domain conditions belong on `downloadable_available_for?`.
4. Actions that are not listed in `action_audiences` and have no `define_action` policy still use `config.auth_roles` (`download: :view`). Move hosts onto `authorized_action?` when you can.
5. Rolling the identity migration back is only safe before you store more than one package per recording (different actions or scopes).

## [0.2.0] - 2026-10-06

### Added
- `source: :manifest` so a host or domain gem can supply the ZIP file list via `#downloadable_manifest`.
- `RecordingStudioDownloadable::DownloadFile.from_blob` and `.from_string` for stored blobs and generated content.
- Generated files take part in the existing fingerprint and package lifecycle: identical manifests reuse a ZIP; changed text or blobs mark it stale.

### Changed
- Dummy and root GitHub pins: Recording Studio `v4.2.2`, Accessible `v0.11.1`, Attachable `v0.7.1`, FlatPack `v0.1.198`. Dummy Accessible role column is a string; Attachable attachments gain `caption`, `credit`, and `alt_text`.

### Upgrade notes
- `source: :attachments` is unchanged. Existing includes keep working with no host edits.
- Opt in to `source: :manifest` only on types that implement `#downloadable_manifest` returning `DownloadFile` objects. Missing methods and invalid entries raise; they do not fall back to attachments.

## [0.1.0] - 2026-10-02

### Added
- Initial V1 of RecordingStudio Downloadable.
- Opt-in `include RecordingStudio::Capabilities::Downloadable.to(source: :attachments, format: :zip)`.
- Direct Attachable file discovery, ZIP generation via Active Job, package persistence, and an authorized download route.
- Authorization maps action `:download` to an Accessible role (default `:view`) the same way Attachable does.

[Unreleased]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.21.0...HEAD
[0.21.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.20.0...v0.21.0
[0.20.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.19.0...v0.20.0
[0.19.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.18.0...v0.19.0
[0.18.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.17.0...v0.18.0
[0.17.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.16.1...v0.17.0
[0.16.1]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.16.0...v0.16.1
[0.16.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.15.0...v0.16.0
[0.15.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.14.1...v0.15.0
[0.14.1]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.14.0...v0.14.1
[0.14.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.13.2...v0.14.0
[0.13.2]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.13.1...v0.13.2
[0.13.1]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.13.0...v0.13.1
[0.13.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.10.2...v0.11.0
[0.10.2]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.10.1...v0.10.2
[0.10.1]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.10.0...v0.10.1
[0.10.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.9.0...v0.10.0
[0.9.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.8.1...v0.9.0
[0.8.1]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/compare/v0.7.2...v0.8.0
[0.7.2]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.7.2
[0.7.1]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.7.1
[0.7.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.7.0
[0.5.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.5.0
[0.4.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.4.0
[0.3.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.3.0
[0.2.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.2.0
[0.1.0]: https://github.com/bowerbird-app/RecordingStudio_downloadable/releases/tag/v0.1.0
