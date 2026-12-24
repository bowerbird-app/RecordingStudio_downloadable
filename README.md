# Recording Studio Downloadable

Recording Studio 6.7 addon that packages files into a downloadable ZIP.

Installing this gem does **not** enable the capability. Host recordables opt in:

```ruby
include RecordingStudio::Capabilities::Downloadable.to(
  source: :attachments,
  format: :zip
)
```

```ruby
include RecordingStudio::Capabilities::Downloadable.to(
  source: :manifest,
  format: :zip,
  action: :"presskits.kit_download"
)
```

`Downloadable.to` is valid with no arguments. Defaults are `source: :attachments` and `format: :zip`. The download **action** defaults to a name derived from the recordable type (`Workspace` → `:"workspaces.download"`). `export_scope` defaults to `:public`. V1 implements `source: :attachments` / `:manifest` and `format: :zip` only.

## Responsibility boundary

| Addon | Owns |
| --- | --- |
| **Attachable** | Individual uploaded files: upload, replace, remove, metadata, previews, single-file download |
| **Downloadable** | Normalising a file list, fingerprints, ZIP generation, archive storage, cache/fingerprint lifecycle, archive download, download logs, history, and stats |
| **Host / domain gem** | A `downloadable_manifest` when the ZIP must mix files Downloadable cannot discover on its own; domain guards such as `downloadable_available_for?` |
| **Accessible** | Whether the actor may perform this recording's download **action** |

Attachable owns uploaded files. Downloadable owns package creation and delivery. It does not know Press Kits, credits, people, or any other domain shape. When a composite package needs a specific set of stored files and generated text, the host (or another Recording Studio gem) supplies a generic list of downloadable files.

Downloadable does not move ZIP into Attachable, does not depend on Presskits or Sidekiq, and uses Active Job.

Each download type is a named Accessible action. Rules, caches, and limits for `:"presskits.kit_download"` never apply to `:"account.private_data_export"`.

## Authorization

Accessible 0.14+ is the authorization layer. Downloadable calls `RecordingStudioAccessible.authorized_action?` for the recording's download action, then the optional domain hook.

```ruby
RecordingStudioAccessible.configure do |config|
  config.action_audiences[:"presskits.kit_download"] = {
    allowed: %i[signed_in granted], # add `public` for anonymous downloads
    default: :granted,
    granted_roles: %i[download edit admin],
    granted_override: true,
    manage_role: :admin
  }
end

class Kit < ApplicationRecord
  include RecordingStudio::Capabilities::Downloadable.to(
    source: :manifest,
    action: :"presskits.kit_download"
  )

  def downloadable_available_for?(actor:, action:)
    currently_published?
  end
end
```

`authorize_with` still overrides the Accessible check when you need a host adapter. `config.auth_roles` (`download: :view` by default) is only a fallback for actions that are not listed in `action_audiences` and have no `define_action` policy.

`downloadable_available_for?(actor:, action:)` on the recordable (or recording) runs **after** the audience check. Exceptions deny. Publication and other domain conditions stay out of Accessible.

Anonymous requests are first-class. The engine skips inherited host auth and tenant callbacks such as `authenticate_user!` (see `config.skip_host_before_actions`). **Every** engine endpoint (`show`, `create`, `status`, download history) still authorizes. Skipping `authenticate_user!` is not enough on its own — tenant loaders that require a signed-in user must be skipped or written to tolerate a nil actor.

`show`, `create`, and `status` authorize the recording's download action. Download history authorizes `:"downloadable.view_logs"` instead. A person who can download cannot open history unless they can also edit. History is a RecordingStudioAdmin screen, so the actor also has to pass that mount's sign-in.

## Download logs

A download log is operational exhaust: an authorised download was started. It is not a recording, a child recording, a package, or a row in `recording_studio_events`. `log_event!` is the revision stream and is the wrong tool here.

Rows live in `recording_studio_downloadable_download_logs` (`RecordingStudioDownloadable::DownloadLog`). The table copies Core's event columns that still make sense (who, impersonator, when) and leaves out recordable snapshot columns. There is no `updated_at`. Rows are append-only: update and destroy raise. Trash leaves the rows in place. Destroying the recording deletes them (`dependent: :delete_all`).

| Column | Notes |
| --- | --- |
| `recording_id` | The item that was downloaded |
| `root_recording_id` | The recording's root, backfilled from `recording_studio_recordings`. New rows stamp it on insert. |
| `action` | The download action, such as `presskits.kit_download` |
| `export_scope` | Package identity, default `public` |
| `actor_type` / `actor_id` | Who downloaded. Null means anonymous |
| `impersonator_type` / `impersonator_id` | `Current.impersonator`, when set |
| `ip_address` | Stored, never shown on the history screen |
| `user_agent` | Stored, truncated to 512 characters, never shown on the history screen |
| `metadata` | Opaque host snapshot from the download gate. Flat JSON, sanitized. Never shown on the history screen |
| `occurred_at` | When the download started. Sort key |

The only insert is in `PackagesController#show`, immediately before the signed `blob.url` redirect. By then the recording exists and is downloadable, the actor is authorized, any download gate is satisfied, the rate limit passed, and the package is ready and fingerprint-current. Nothing else writes a row: enqueue, status polling, ZIP jobs, denied requests, 429s, an unsatisfied gate, empty or stale or failed packages, button impressions, sign-in, or access-request clicks. The insert includes sanitized `metadata` from the gate when the gate implements `metadata_for`.

A row means the download was started. It does not mean the transfer finished. Repeats are logged again. A failed insert is reported and does not block the ZIP. The signed URL is never stored.

```ruby
recording.downloadable_download_logs # newest last in the association; history sorts newest first
```

Downloadable registers this table with RecordingStudioLogs as an unpartitioned, indefinite raw log (`partition_interval: nil`, `root_column: :root_recording_id`). Existing rows stay in `recording_studio_downloadable_download_logs`. The table is not copied or partitioned. There is no daily summary table.

History, Metrics charts, the pre-download gate, and rate limits read raw download logs. Do not schedule Logs partition jobs for this table. Logs retention never drops a log with no aggregations. The gem's own pruner still deletes.

## Access-aware button

`recording_studio_downloadable_button` asks `RecordingStudioDownloadable::Authorization.allowed?`. Allowed people get the same button, polling, and download behaviour as before. Denied people get the component registered for that action, or nothing. The endpoints still authorize on their own.

Register by action. `Downloadable.to` does not accept a component option.

```ruby
RecordingStudioDownloadable.configure do |config|
  config.register_access_denied_component :"presskits.kit_download", PressKits::DownloadAccessComponent
end
```

The component is initialized with `recording:`, `actor:`, and `action:`. Downloadable only knows allowed versus denied. It does not invent an access-state machine. Hosts decide what “ask for access” looks like.

## Pre-download gate

A host can pause a download until its own steps are done. Downloadable does not know the questions. An action with no registered gate behaves as before.

```ruby
RecordingStudioDownloadable.configure do |config|
  config.register_download_gate :"presskits.kit_download", Presskits::KitDownloadGate
end
```

Register a class or any object. Every method is optional:

| Method | Role |
| --- | --- |
| `satisfied?(recording:, actor:, request:)` | `true` when the host steps are done. Omit it and the gate does not block. |
| `continuation_url(recording:, actor:, request:)` | Where an HTML `GET` of the package goes while the gate is still open. |
| `component` | ViewComponent class, initialized with `recording:`, `actor:`, and `action:`. |
| `metadata_for(recording:, actor:)` | Flat hash copied onto the download log when a real download starts. |

`PackagesController#show` checks the gate after authorization and before the rate limit, the empty check, enqueue, and the log. While the gate is unsatisfied:

- HTML `GET` redirects to `continuation_url`.
- An iframe or XHR (`Accept: application/json`, `Sec-Fetch-Dest: iframe`, or `X-Requested-With`) gets `409` with `{ "continuation_url": "..." }`.
- The autostart session flag is cleared, so the next render does not iframe the form.
- The rate limit is not incremented, nothing is enqueued, and no download log is written.

`create` and `status` stay gate-free. The Stimulus controller, on a `409` from `show`, fires a cancelable `recording-studio-downloadable:download-gate` event with `detail.continuationUrl`. If the page calls `preventDefault`, the top window stays put and the host can open its own UI (a modal, for example). Otherwise the top window goes to `continuation_url`. The form is never loaded in the hidden iframe.

When the person is allowed and the gate is unsatisfied, `recording_studio_downloadable_button` renders `component` (if the gate provides one) instead of the download control, and it does not mount the poller. That component can be an ordinary Download button which opens the host's modal. Allowed and satisfied keeps the current button. Denied still uses the access-denied component. The dummy's Gated Download workspace does this: the button opens a confirmation modal. After the checkbox, that modal mounts the same package poller and shows a progress bar for waiting, building, and ready. When the archive download starts, the bar is replaced with a started confirmation. Pass a block to `recording_studio_downloadable_button` to supply that chrome; without a block the helper still renders the Download button. A `data-downloadable-progress` element inside the poller opts into this status UI. A cached ZIP may cross the bar quickly, then still shows the ready line before the confirmation. The poller writes every status, including ready, into `[data-downloadable-progress-label]`.

In-progress answers stay with the host. Downloadable does not open a draft row.

### Metadata

`metadata` is `jsonb`, default `{}`, with no GIN index. `DownloadLog.record!` keeps a flat snapshot and drops the rest:

- at most 32 keys
- each key matches `[a-z0-9_]{1,40}`
- values are scalars: string, number, boolean, or null
- strings at most 200 characters
- the JSON document at most 2KB

Dropped data is reported. The download still proceeds. Downloadable does not interpret the keys. History stays when and who, the same way it hides IP addresses. Metrics are unchanged. Rows stay append-only.

## Download history

History is a RecordingStudioAdmin screen, `download_logs`, not an engine controller. Downloadable registers the screen and a `downloads` section when Admin is loaded. It does not mount Admin. The host does:

```ruby
recording_studio_admin_for :admin, at: "/admin"

RecordingStudioAdmin.configure do |config|
  config.authentication_method = :authenticate_user!
  config.current_actor_method = :current_user
  config.access_recording_resolver = lambda do |context|
    if RecordingStudioDownloadable::Admin.site_request?(context)
      RecordingStudioAccessible.admin_root(context: context)
    elsif RecordingStudioDownloadable::Admin.recording_id?(context)
      RecordingStudioDownloadable::Admin.recording_for(context)
    else
      context.controller.current_root_recording
    end
  end

  # Only needed when Root Switchable is mounted. Site screens use the admin
  # root, so the current root has to be that recording too.
  config.current_root_recording_resolver = lambda do |context|
    if RecordingStudioDownloadable::Admin.site_request?(context)
      RecordingStudioAccessible.admin_root(context: context)
    elsif defined?(RecordingStudio::RootSwitchable)
      RecordingStudio::RootSwitchable.current_root_recording
    end
  end
end
```

`recording_id` is the anchor whose logs you are opening on `download_logs` and `download_logs_rollup`. Without that param, the resolver should return the current root. A missing or trashed id stays unresolved so Admin refuses that page. Site screens ignore `recording_id` and use the admin root. See [Site downloads](#site-downloads).

`download_logs?recording_id=` lists that recording only. Its filters are the period, group by, and Who. Kind and the within filters are not on that screen.

`download_logs_rollup?recording_id=` lists that anchor plus kept descendants whose type is on the history allowlist. The allowlist defaults to every recordable that opted in with Downloadable `.to`. Set `RecordingStudioDownloadable.configuration.history_recordable_types` to class names to narrow it. `nil` keeps the default. An empty list turns the rollup off, and the query is only the anchor. Set the list before Admin registers the screen. If you change it later, call `RecordingStudioDownloadable::Admin::DownloadLogsRollupScreen.install_scope!`. The rollup shows one within filter per allowlisted type. Admin builds that bar when the screen is registered, so a single request cannot drop types. Narrow the allowlist to shorten it.

Do not send `scope=subtree`. Admin reserves `scope` for Root Switchable, and that param can switch the current root. Do not send `recording_ids[]`. Do not use `root_recording_id` for this rollup. The client cannot pass recording ids. Logs outside the anchor subtree are not listed.

`recordable_type` is one class name. That is the Kind filter. An unknown or disallowed type is ignored, and the allowlist stays in effect. Each allowed type has a within filter. Pick one item to see that item and everything under it. The param is `item_` plus the underscored type (`item_press_kit`). All items clears it. Several within filters intersect. Admin returns 422 when the descendant count passes `max_scoped_recordings` (default 5000).

```
/admin/screens/download_logs?recording_id=:id
/admin/screens/download_logs_rollup?recording_id=:id
/admin/screens/download_logs_rollup?recording_id=:id&recordable_type=PressKit
/admin/screens/download_logs_rollup?recording_id=:id&item_press_kit=:child_id
```

A host that rolls downloads up under a parent that is not itself downloadable still passes that parent as `recording_id`. Downloadable does not know product type names. Pass those names in `history_recordable_types` or `recordable_type`.

Admin's own gate is still `required_access_role` (default `:view`) on that recording. Downloadable then requires `:"downloadable.view_logs"` on the **anchor** only (`visible_if` on the screen, and the query returns nothing when it fails). Child recordings are not checked. The action defaults to role `:edit`, so edit and admin can open history and view cannot. It does not fall back to `:view` and it does not reuse the download check. Hosts override it through Accessible, for example `config.action_audiences[:"downloadable.view_logs"]`. A signed-in person who passes Admin's `:view` role and fails `downloadable.view_logs` gets Admin's not-found response. Admin has no per-screen Accessible action. Hosts can deny stats after that check. See [Gating download stats](#gating-download-stats).

```ruby
recording_studio_downloadable_history_link(recording)
recording_studio_downloadable_history_link(
  recording,
  rollup: true,
  recordable_type: "PressKit"
)
```

The helper renders nothing unless Admin is loaded and the current person can view history. Without `rollup` or `recordable_type`, the recording must be downloadable and the link is the plain screen. `rollup: true` or a type opens `download_logs_rollup` and allows an anchor that is not downloadable. `scope:` raises. An array `recordable_type` raises. The path follows the Admin surface that matches the request, so a surface mounted at `/stats` links to `/stats/screens/download_logs?recording_id=…`. A request that is not under a mounted surface uses the default mount (`/admin` in the dummy). A type adds one `recordable_type` value on the rollup screen. The Downloads section link opens the rollup for the access recording on that same surface.

Admin also requires the current root (Root Switchable) to be that recording's root. A history link for another workspace is refused until the person switches. The dummy starts on Studio Workspace when the signed-in person can open it, so the home page History link matches.

Both screens use Admin's layout, inline filters, summary count, line chart, and paginated table (20 rows). The page title is Downloads. The table heading is Download log. Neither screen shows a subtitle. The Downloads section link still reads Download history and opens the rollup for the current root through `scoped_screen_path`. Plain filters are a period preset, group by, and Who (`person`). The rollup adds Kind (`recordable_type`) and one within select per allowlisted type. Group by defaults to week. Day and month stay in the list. The presets are Last 7 days, Last 4 weeks (the default), Last 3 months, Last 12 months, and All time. Columns are when and who (or “Anonymous”), newest first. The rollup adds a what column with the item name. The line is straight, so a weekly count sits on the integer axis. IP addresses, user agents, metadata, and the download action stay off the screen.

Admin's `date_range` filter always renders a free start/end calendar, and its preset list cannot be replaced from a screen. `Period` also has no all-time key (`last_7_days`, `last_4_weeks`, `last_3_months`, and `last_12_months` do parse). The screen therefore uses a select whose values are those Period keys plus `all_time`. Select filters do not apply `default:`, and a missing `period` param would show “All” over an unfiltered table, so the query stamps `last_4_weeks` before the filters run. `last_4_weeks` is Period's window: today minus 27 days through today. All time leaves `occurred_at` unbounded. The chart still has to hand Metrics a start and end, and Metrics refuses a reporting period longer than its maximum (about a year), so an All time chart start is pulled forward to fit.

When `RecordingStudio_metrics` is loaded, Downloadable registers `download_logs.total` (count) and `download_logs.over_time` (timeseries on `occurred_at`). The chart calls `RecordingStudioMetrics::Admin.chart_series` with `MetricsRegistration.context_for(recording:, actor:, relation:)`. That context uses scope `:root` and an `authorized_relation` already limited to the history query (the anchor on the plain screen, or the anchor and its allowed descendants on the rollup, and the active filters when the screen draws the chart). Passing the Admin context straight into `chart_series` would also send the root recording, and Metrics would treat the log table as a recordable and return no points.

`chart_series` returns `{ x:, y: }` points (RecordingStudio_metrics 0.5.0). The screen hands that series to Admin. The counts stay the same.

## Downloads on a recording

The `downloads` section is `blast_radius :recording`. It renders for the access recording whether that recording is a root or a descendant, on every Admin surface. Beside the history link it shows three widgets:

- `downloads.recent` is the last 4 weeks, with that period's count and the change versus the previous period.
- `downloads.total` is the all-time count.
- `downloads.top_items` lists the busiest items in the period, with each item's count beside its name.

Counts use the access recording and its kept descendants (`RecordingStudioAdmin::ScopedRecordings.kept_subtree_ids`, the same 5,000 cap as other Admin subtrees). The widgets do not know host types such as a workspace or a kit. Admin still requires its access role (default `:view`) to render the section. Each widget also requires `downloadable.view_logs` on the access recording (default `:edit`). Without it the count is empty and no name is shown. Top items also drop a recording the actor cannot view, so the list never names something they cannot open. Links go to `download_logs_rollup` for the access recording on the current surface. `recording_id` is that recording, which keeps a descendant anchor on the right page.

Turn the section on from a recordable that declares admin sections:

```ruby
class Workspace < ApplicationRecord
  include RecordingStudioAdmin::AllowsAdminSections

  recording_studio_admin_sections do
    section :downloads
  end
end
```

A recordable that does not declare sections leaves every section available, including this one. A descendant whose own recordable does not declare sections still renders the widgets when you open that descendant. If the recordable already lists sections, add `:downloads` to that list. Replacing the list with only this section hides screens the other sections linked, including the plain download history screen. The section itself links the rollup.

```
/admin/sections/downloads?recording_id=:id
/stats/sections/downloads?recording_id=:id
/stats/screens/download_logs_rollup?recording_id=:id
```

## Site downloads

Site staff get a separate Admin section, `site_downloads`, and one overview screen, `site_download_logs`. The per-recording widgets above stay on `downloads`. The `download_logs` and `download_logs_rollup` screens stay as they are. Site widgets stay `blast_radius :site`.

The section is `blast_radius :site`. Admin shows it only when the access recording is `RecordingStudioAccessible.admin_root` and `RecordingStudioAccessible.admin?` allows the actor at Admin's `required_access_role` (default `:view`). There is no new Accessible action. A person who can edit one workspace cannot open this section. Hosts that mount Root Switchable also return that admin root from `current_root_recording_resolver` on these requests. Admin refuses a page when the access root and the current root differ.

The host turns the section on from its admin root:

```ruby
class AdminRoot < ApplicationRecord
  include RecordingStudioAdmin::AllowsAdminSections

  recording_studio_recordable label: "Admin", root: true
  RecordingStudio.enable_capability(:accessible, on: self)

  recording_studio_admin_sections do
    section :site_downloads
  end
end

RecordingStudioAccessible.configure do |config|
  config.admin_root_resolver = lambda do |context: nil|
    admin_root = AdminRoot.find_by(name: "Admin")
    next unless admin_root

    RecordingStudio::Recording.kept.find_by(recordable: admin_root, parent_recording_id: nil)
  end
end
```

The section shows three widgets. `site_downloads.recent` is a last-4-weeks trend that also shows that period's count and the change versus the previous period. `site_downloads.total` is the all-time count. `site_downloads.top_items` lists the busiest items for the period, with each item's count beside its name. Each links to the overview. A top-item link adds `item=`, the id of that item. Do not use `recording_id` for that filter. On these screens `recording_id` is the per-recording access anchor, and sending it would leave the admin root.

```
/admin/sections/site_downloads
/admin/screens/site_download_logs
/admin/screens/site_download_logs?item=:id
```

The overview chart calls Metrics `download_logs.over_time` with `scope: :site` and `site_authorized: true`. Filters are the same period presets as history (last 4 weeks by default; all time on the chart is clamped to Metrics' 366-day cap), group by, Who, Workspace, Action, Kind, and Item. The Action query key is `download_action`, because `action` is a Rails routing param. There is no within filter and no `scope=subtree`. The table is when, who, what, and workspace. IP addresses, user agents, and metadata stay off the page.

Run the new index migration. It adds `occurred_at` and `(occurred_at, recording_id)` on `recording_studio_downloadable_download_logs`.

## Gating download stats

Stats stay available to anyone who passes `downloadable.view_logs` until the host registers a check. Downloadable does not ship a registration wrapper. Call core directly.

```ruby
# Host code. Downloadable does not load the Stripe gem and does not know plans.
RecordingStudio.register_gate("downloadable.stats", :plan) do |actor:, recording:, **|
  # actor is the signed-in person when the plan check needs them.
  if RecordingStudioStripe::Billing.for_recording(recording).unlocked?(:download_stats)
    true
  else
    RecordingStudio::GateDecision.deny(redirect_to: "/billing")
  end
end
```

Return `true` to allow. Return `false` to hide the history screens, the history link, and the download log metrics the same way a missing `downloadable.view_logs` permission does. Return `RecordingStudio::GateDecision.deny(redirect_to:)` to send an HTML request for `download_logs` or `download_logs_rollup` to that URL. The page, the chart, and the table all redirect. No registered checks means allow. The first deny wins. A check that raises denies and does not redirect.

Metrics `download_logs.total` and `download_logs.over_time` stay denied. They do not redirect. A JSON request for a history screen stays not-found. The filter-options endpoint stays not-found. The history link hides and does not redirect. Admin renders the screens and turns a hidden screen into not-found, so Downloadable applies `redirect_to` in a before_action on `RecordingStudioAdmin::ScreensController` before that resolve. An allowed HTML request can run the check twice. Keep the check free of side effects.

Someone who fails `downloadable.view_logs` stays denied even when the gate would allow. A nil recording stays denied, and the gate is not called. `register_download_gate` is a different hook. It still pauses the ZIP. It does not gate stats.

## Presskits

Presskits owns the denied-state component and where the history link sits. Downloadable does not depend on Presskits. A host wires it like this:

```ruby
RecordingStudioDownloadable.configure do |config|
  config.register_access_denied_component :"presskits.kit_download", PressKits::DownloadAccessComponent
end
```

`PressKits::DownloadAccessComponent` should accept `recording:`, `actor:`, and `action:`. `PublicShowComponent#show_download?` should keep rendering `recording_studio_downloadable_button` for people who are denied, and let the helper choose the button or the fallback. The editor Downloads section can drop in `recording_studio_downloadable_history_link(recording)`.

Presskits also owns the pre-download form. Register it on the same action:

```ruby
RecordingStudioDownloadable.configure do |config|
  config.register_download_gate :"presskits.kit_download", Presskits::KitDownloadGate
end
```

`KitDownloadGate` answers `satisfied?`, sends people to `continuation_url`, optionally renders `component`, and returns `metadata_for` when the ZIP actually starts. The form and any in-progress answers stay in Presskits. Downloadable only stores the sanitized snapshot on the download log.

`ImageArchivesController` still sends image archives with `send_data` and a `kit_view_full` check. That path skips Downloadable authorization, rate limits, the download gate, and the download log. Routing those archives through a Downloadable action (or calling the same authorize, gate, rate-limit, and log hook) is a Presskits change, and it is larger than a registration line, so it is not done in this gem.

### Who may generate a ZIP

Anyone who passes the full authorization for that action may trigger a build: Accessible `authorized_action?` plus the optional `downloadable_available_for?` domain hook. That includes a nil actor when the action's audience is `public`.

Builds enqueue when no current package exists or the stored one is stale. One in-flight build is shared per `recording + action + export_scope + format`; concurrent `show` / `create` / `status` requests get a not-ready or preparing response and wait for the same job. Unauthorized requests never enqueue. `show` and `create` are rate-limited per action (IP, actor, recording). `status` polling may enqueue only when authorized and idle (missing or stale, never a failed retry), so it stays un-rate-limited.

Before serving, Downloadable verifies the stored fingerprint against the current manifest (action and export scope included). A mismatch is not served.

## Package identity

Packages are unique on `recording_id + action + export_scope + format`. Existing rows are backfilled to the type's default action and `public` scope. The content fingerprint also includes action and export scope, so a ZIP built for one action or scope is never treated as current for another.

## Sources

### `source: :attachments`

Direct Attachable children only. Original blobs, not image variants. Inactive/trashed attachments are excluded. Downloadable does not walk descendants.

```ruby
class Project < ApplicationRecord
  recording_studio_recordable label: "Project", root: true
  RecordingStudio.enable_capability(:accessible, on: self)

  include RecordingStudio::Capabilities::Attachable.to(
    allowed_content_types: ["*/*"],
    max_file_size: 25.megabytes
  )
  include RecordingStudio::Capabilities::Downloadable.to(
    source: :attachments,
    format: :zip
  )
end
```

### `source: :manifest`

Downloadable asks the recordable for `#downloadable_manifest` (or the recording, if that is where the host defined it). The method must return an array of `RecordingStudioDownloadable::DownloadFile` objects. There is no fallback to attachments.

Use this when the ZIP should contain a chosen mix of stored blobs and generated content (text, JSON, CSV, and so on). Fingerprints use content identity, not timestamps, so a changed `credits.txt` or a replaced blob makes the cached ZIP stale.

Status checks do not need that file list on every poll. Define `downloadable_cache_key(action:, export_scope:)` on the recordable when you can name a value that changes whenever any file in the ZIP changes. Downloadable stores that value on the package (mixed with action and export scope) and compares it on `ready?`, `stale?`, status, and show. It does not build the manifest for those checks. `GeneratePackageJob` is the path that collects files. Read the key before the file list, save that same key with the archive, and read it again after the zip is built. If it changed during the build, the package is left pending and another build is queued. It is never marked ready with the wrong bytes.

Show trusts the stored key. The archive was built for the key that was stable across the file collection, and a later download only checks that the key has not moved.

Also define `downloadable_empty?` on the recordable when emptiness is knowable without the file list. Status, show, and enqueue call it instead of collecting files. If you define the cache key and omit `downloadable_empty?`, those paths do not collect either: they treat the source as non-empty, and the job still fails an empty file list instead of marking it ready. A press kit that always writes generated text can return `false`.

Without `downloadable_cache_key`, Downloadable keeps today's full file fingerprint. That fingerprint is memoized for the request. It is not recording id plus `updated_at`, because that misses changes to child files and would serve an out-of-date ZIP.

```ruby
def downloadable_cache_key(action:, export_scope:)
  [action, export_scope, updated_at, attachment_checksum_token].join(":")
end

def downloadable_empty?
  false
end
```

```ruby
class Kit < ApplicationRecord
  recording_studio_recordable label: "Kit", root: false, allowed_parent_types: ["Project"]

  include RecordingStudio::Capabilities::Downloadable.to(
    source: :manifest,
    format: :zip,
    action: :"presskits.kit_download"
  )

  def downloadable_manifest
    [
      RecordingStudioDownloadable::DownloadFile.from_blob(hero_image.file.blob, filename: "hero.jpg"),
      RecordingStudioDownloadable::DownloadFile.from_string(
        filename: "description.txt",
        content_type: "text/plain",
        content: description
      )
    ]
  end
end
```

That Press Kit-shaped list is only an example. Downloadable never learns what a Press Kit is. Helpers:

```ruby
RecordingStudioDownloadable::DownloadFile.from_blob(blob, filename: "hero.jpg")
RecordingStudioDownloadable::DownloadFile.from_string(
  filename: "credits.txt",
  content_type: "text/plain",
  content: credits
)
```

An empty manifest behaves like an empty attachment set: no ZIP, and the download endpoint returns not found. A missing `#downloadable_manifest` or an entry that is not a `DownloadFile` raises a Downloadable error.

## Host API

```ruby
recording = RecordingStudio.root_recording_for(project)
recording.downloadable?              # => true
recording.downloadable_action        # => :"projects.download" (or the action: passed to .to)
recording.downloadable_export_scope  # => :public
recording.downloadable_files         # DownloadFile value objects
recording.downloadable_empty?        # recordable hook, or the memoized file list
recording.downloadable_cache_key     # recordable hook, or the full file fingerprint
recording.downloadable_generate!(action:, export_scope:, ...) # enqueue a build
recording.downloadable_invalidate!(immediate: true)          # drop/stop serving the ZIP
recording.downloadable_ready?
recording.downloadable_package       # persisted Package (archive blob + fingerprint + state)
recording.downloadable_download_path # engine route; authorizes in the controller
recording.downloadable_source        # :attachments or :manifest
```

`recording.downloadable_generate!(action:, export_scope:)` enqueues a build. `recording.downloadable_invalidate!(immediate: true)` drops the current ZIP so it is not served. Hosts call these from their own subscribers. Downloadable does not depend on Publishable.

When Recording Studio API is loaded, this gem registers member capability actions `:downloadable_download` (POST) and `:downloadable_package_status` (GET) on `:downloadable`. Both authorize through the request `AccessGrant` and `Authorization.authorize!`. Recording Studio API `required_role` is the global `Api.download_role` (`config.auth_roles` `:download`, default `:view`). A weaker per-type `auth_roles` value is refused by Recording Studio API before the handler runs. The handler then uses `RecordingStudio.capability_options(:downloadable, for: recording.recordable_type)` for the role. `:downloadable_download` honors the download gate and rate limit, then builds or queues the ZIP and returns package status. It does not return a download URL. `:downloadable_package_status` reads `downloadable_package`. Hosts still list those names in `capability_actions` on each recordable type API. Download log metrics on the API use `downloadable.view_logs`, the same Accessible check as Admin history.

## Download notifications

Recording Studio Notifications is optional at runtime. Downloadable does not depend on it. When that gem is loaded, Downloadable registers the root-scoped type `:downloadable_downloaded` with cadences `:individual`, `:daily`, and `:weekly` (default `:individual`). Default delivery is `:in_app`. Available channels are the channels registered with Notifications when Downloadable registers the type, so a host that registered `:email` or `:push` can enable those channels and daily or weekly rollups without registering `:downloadable_downloaded` again. Hosts that do not load Notifications keep the same download path.

After `DownloadLog.record!` succeeds, the package request enqueues `NotifyDownloadJob` with the log id. Serving the ZIP does not wait on notify. A failed enqueue is reported the same way as a failed log insert, and the download still proceeds. Set `config.notifications_enabled = false` to skip the job.

The job notifies actors who pass `downloadable.view_logs` on the downloaded recording. Default recipients come from `RecordingStudioAccessible.actors_with_access`. The downloader is left out, including when a host overrides the recipient list. Anonymous downloads still notify those actors. The idempotency key is `downloadable/download_log/:id`, scoped per recipient by Notifications.

Title, body, params, and metadata name the item only (`Someone downloaded %{item}`). They do not include who downloaded, an email, an IP address, or download-gate metadata.

The default URL is the recording's `download_logs` Admin screen, or `download_logs_rollup` when that is the registered screen. That screen still requires `downloadable.view_logs`. When `downloadable.stats` denies with `redirect_to`, opening the link follows `StatsScreenRedirect`. Set `config.notification_admin_surface` to build the path on another Admin surface.

```ruby
RecordingStudioDownloadable.configure do |config|
  config.notifications_enabled = true
  config.notification_admin_surface = :stats
  config.notification_recipients = lambda do |download_log:, recording:|
    RecordingStudioAccessible.actors_with_access(recording: recording, minimum_role: :edit).map(&:actor)
  end
  config.notification_url = lambda do |download_log:, recording:, recipient:|
    "/admin/screens/download_logs?recording_id=#{recording.id}"
  end
end
```

Hosts and domain gems can map a recordable type, a download action, or both to their own Notifications type. Each caller registers independently. Registering the same `recordable_type` and `action` pair again replaces that entry, so `to_prepare` is safe. A mapping that names both wins over a type-only mapping, and a type-only mapping wins over an action-only mapping. `notification_type` may be a callable that receives `download_log:` and `recording:` and returns a type or `nil`. A `nil` result falls through to the next mapping, then to `:downloadable_downloaded`.

The domain gem still registers its Notifications type, including `category:`. Downloadable keeps recipient lookup, `NotifyDownloadJob`, URL resolution, and the `downloadable/download_log/:id` idempotency key. Delivery still sends `recording`, `root_recording`, and `params`. Custom types should declare `params: [:item]`. Downloadable sends only the params the resolved type declares.

```ruby
RecordingStudioNotifications.register_notification_type(
  :asset_downloaded,
  category: :assets,
  label_key: "assets.notifications.downloaded.label",
  title_key: "assets.notifications.downloaded.title",
  body_key: "assets.notifications.downloaded.body",
  trigger_key: "assets.notifications.downloaded.trigger",
  params: [:item],
  sample_params: { item: "Launch notes" },
  scope: :root
)

RecordingStudioDownloadable.configure do |config|
  config.register_download_notification_type(:asset_downloaded, recordable_type: "Document")
  config.register_download_notification_type(:page_downloaded, recordable_type: "Page", action: :"pages.download")
end
```

Set `config.register_fallback_notification_type = false` before Downloadable registers types when every downloadable type uses a custom mapping. Downloadable then skips `:downloadable_downloaded`, so that type does not appear in notification settings. An unmapped download, or a mapped type that is not registered, skips delivery and does not raise.

This dummy pins Recording Studio Notifications `v0.27.0`. Notifications `0.27.1` and later need FlatPack `>= 0.2.33`. This dummy stays on FlatPack `v0.2.0`.

## MCP

Recording Studio MCP is optional at runtime. Hosts that mount it pin `>= 0.45`, `< 0.46` (this dummy tests tag `v0.45.2`). Downloadable does not check that version itself. When MCP is loaded, API registration adds one named tool for each recordable that opted in with `RecordingStudio::Capabilities::Downloadable.to`. The name comes from `RecordingStudioMcp.tool_name(type, :download)`, which is `download_` plus that type's public name, with no Ruby namespace: a Press kit is `download_press_kit`. The label comes from `RecordingStudio.recordable_type_label`. The tool requests or builds the ZIP in the background and returns `state`, `ready`, `stale`, and `failed`. It does not return ZIP bytes or a URL. Fetch the file through the authorized package route when `ready` is true. A type that did not opt in, such as Folder in the dummy, gets no tool. There is no generic `download` tool and no Download type. Include the per-type names on the host MCP server, and `register_type` each of those recordables. The generic `capability_action` name is not registered for this action.

`downloadable_invalidate!(immediate: true)` marks the cached ZIP unusable immediately (asset removal, unpublish, visibility, or authorization changes). Ordinary content changes debounce a rebuild for 30–60 seconds (`config.content_change_debounce`, default 45). Attachment observers enqueue a rebuild only when a package row already exists; the first ZIP comes from an authorized generate (HTTP or `downloadable_generate!`).

## Host publish and unpublish signals

Downloadable stays independent of Publishable. Wire your own events to the recording API:

```ruby
# Enqueue a build when the host considers the item current.
recording.downloadable_generate!(
  action: recording.downloadable_action,
  export_scope: recording.downloadable_export_scope
)

# Stop serving the current ZIP immediately.
recording.downloadable_invalidate!(immediate: true)
```

Example only — RecordingStudio_publishable v0.7.0 emits `published.recording_studio_publishable` and `unpublished.recording_studio_publishable`. A host gem can subscribe and call generate or invalidate on the recording in the payload. Do not add a Publishable dependency to Downloadable.

## Install

1. Add the gem (and Attachable + Accessible 0.14+ + Logs) to the host app.
2. `bin/rails generate recording_studio_downloadable:install`
3. `bin/rails generate recording_studio_logs:migrations` if Logs run tables are not already present
4. `bin/rails generate recording_studio_downloadable:migrations`
5. `bin/rails db:migrate`
6. List each download action in Accessible `config.action_audiences`.
7. Opt each recordable in with `.to`.

This dummy pins Recording Studio dummy GitHub tag `v7.9.1`, Accessible dummy GitHub tag `v0.58.0`, Trashable dummy GitHub tag `v1.3.0` (query-only; required by Accessible `>= 0.17`), Cache dummy GitHub tag `v0.8.0`, Logs dummy GitHub tag `v0.9.0`, Root Switchable dummy GitHub tag `v0.17.0`, Metrics dummy GitHub tag `v0.10.0` (required by Root Switchable `>= 0.7` and Attachable `>= 0.14`), Admin dummy GitHub tag `v2.20.0` (download history screen), Recording Studio API dummy GitHub tag `v1.21.3` (Moveable `v6.1.0`, Icons `v0.5.0`), Recording Studio MCP dummy GitHub tag `v0.45.2` (`>= 0.45`, `< 0.46`, optional at runtime), Recording Studio Notifications dummy GitHub tag `v0.27.5` (optional at runtime), Oauth dummy GitHub tag `v0.26.0`, Site Settings dummy GitHub tag `v0.7.0`, FlatPack dummy GitHub tag `v0.2.0`, and Attachable `v0.34.0`.

## Dummy app

Dummy credentials (`test/dummy/config/credentials.yml.enc`) are encrypted with the shared RecordingStudio_* development master key. Set `RAILS_MASTER_KEY` or put that key in `test/dummy/config/master.key` (gitignored). Keep the encrypted file; do not generate a per-repo dummy key.

Sign in at `/users/sign_in` (`admin@admin.com` / `Password`). The home page and `/pages` show a Download control.

Clicking Download `POST`s generation, then Stimulus polls `GET …/package/status` until the package is `ready` (or `failed`). When ready, the authorized `GET …/package` starts in a hidden iframe so the ZIP downloads without replacing the page. If source files changed since the last ZIP, the package is **stale**: authorized actors (including anonymous when the audience is `public`) enqueue one rebuild; the old ZIP is not served.

Customer-facing copy uses `recording_studio.downloadable.*` in `config/locales/en.yml`. Every `Copy.t` call passes English `default:` so a host locale without a fallback never shows "translation missing". Hosts override by defining the same nested keys in their own `config/locales`. Authorization, rate-limit, empty-source, and archive-too-large raise/persist sites stay locale-aware `Copy.t` (with English `default:`). Stimulus keeps English JS defaults when data attributes are absent.

## Serving large ZIPs

`GET …/package` checks the download action, then **redirects** to a short-lived signed Active Storage URL (`blob.url`). Expiry uses `ActiveStorage.urls_expire_in` when it is a positive duration; if that config is `0` or blank, the gem uses `SIGNED_URL_EXPIRES_IN` (5 minutes) so signing never raises. The browser (or R2) streams bytes from storage. The app does not call `blob.download` or `send_data` on the archive.

On S3/R2 the signed GET includes `response-content-disposition` so the filename stays `Something.zip`. Disk service uses the authenticated `/rails/active_storage/disk/...` URL with the same disposition in the signed token.

**The signed URL is a bearer link.** Anyone who has it can download the archive until it expires, even if the actor is later signed out or their access is revoked. Keep the TTL short.

## Limits

Limits are keyed by action so one download type cannot exhaust another.

```ruby
RecordingStudioDownloadable.configure do |config|
  config.rate_limits = {
    ip: { limit: 60, period: 1.minute },
    actor: { limit: 60, period: 1.minute },
    recording: { limit: 30, period: 1.minute }
  }
  config.max_concurrent_builds = 5
  config.max_zip_bytes = 500.megabytes
end
```

Rate limiting is a thin adapter over `RecordingStudioCache::RateLimiter` (fixed windows, keys under `rs_downloadable:rate:…`) with `store:` set to `config.cache_store` (`config.cache` if set, else `Rails.cache`). NullStore and other unusable caches still short-circuit (no limiting). Counter keys also get a TTL equal to the period — storage cleanup only; counting is unchanged because the window is in the key name. Use a store that supports `increment`. Exceeded limits return 429. Oversize archives fail generation without serving a partial ZIP.

## Upgrade notes

Hosts on 0.2.x need a new migration (`action` + `export_scope` on `recording_studio_downloadable_packages`). Existing packages are backfilled to the default action for that recording's type and `public` scope.

Pin Accessible to GitHub tag `v0.58.0`, Trashable to `v1.3.0` (`require: false`; needs Recording Studio `>= 7.0`, `< 8.0`), Cache to `v0.8.0`, and Logs to `v0.9.0` (gemspec `>= 0.8.0`). Attachable `v0.34.0` needs Recording Studio API `>= 1.1`. Create roots with `RecordingStudio.create_root_recording!(recordable, actor:)`. List each download action in `config.action_audiences`. Until an action is configured, Downloadable keeps the previous role mapping (`auth_roles`, default `download: :view`) so existing granted users can still download.

Hosts moving to 0.8.0 keep their download log rows. See [UPGRADING.md](UPGRADING.md).

`source: :attachments` and `source: :manifest` are unchanged. Pass `action:` on `.to` when the derived name is not the Accessible action you configured.
