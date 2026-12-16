# Changelog for Oban Web v2.13

This release adds a pruners page, archived job browsing, a reworked jobs chart and sidebar, and
sharpens every single page to optimize triage and overall accessibility.

> #### Requirements {: .info}
>
> This release requires Oban v2.24+. For Pro users, v1.8+ is required for the pruners page,
> archived jobs, compensations, and chunk views, along with the v1.8.0 migration.

## 🧹 Pruners Page

There is a new page for viewing and managing Pro pruning rules. In Pro v1.8 pruning rules live in
the database rather than static config, the dashboard shows persisted rules, and allows editing at
runtime.

<video autoplay loop muted playsinline loading="lazy" preload="none" style="width: 100%; border-radius: 12px;">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-pruners-av1.mp4" type="video/mp4" codecs="av01">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-pruners.mp4" type="video/mp4">
</video>

Rules are shown in order with their details, and the index supports all the usual filtering and
sorting. It's also possible to reorder rules to change precedence.

Retention, limits, and scoping can be edited on each Rule's detail page. New rules can also be
created on the fly for users with proper access.

## 🗄️ Archived Jobs

The new Pruner also brought automatic archiving for select rules, and archived jobs are visible in
`archive` mode. Archived jobs can be filtered, inspected, and deleted like live jobs, with any
functionality (like cancellation) that doesn't apply disabled.

<video autoplay loop muted playsinline loading="lazy" preload="none" style="width: 100%; border-radius: 12px;">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-archive-av1.mp4" type="video/mp4" codecs="av01">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-archive.mp4" type="video/mp4">
</video>

## 📊 Jobs Chart and Sidebar

The jobs chart is rebuilt for more intuitive metric comparisons. Filtering by state dims all other
values, and state/node/worker grouping follows filters automatically. The chart refreshes on every
tick now, scrolls smoothly, and avoids rescaling during activity spikes.

<video autoplay loop muted playsinline loading="lazy" preload="none" style="width: 100%; border-radius: 12px;">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-jobs-chart-av1.mp4" type="video/mp4" codecs="av01">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-jobs-chart.mp4" type="video/mp4">
</video>

The sidebar is now stateful and options are persistent. The queue's count follows the current
state, so filtering by `discarded` shows how many discarded jobs each queue holds, etc. Sections
remember whether they're collapsed, queue rows link to their detail page, and deep links like
select the right state on initial render.

## 🔗 Chunks, Chains, and Backfills

Chunks, chains, and backfills are easily identifiable, filterable, and fully navigable.

Executing chunks appear as a combined unit, with the leader row showing the total chunk size.
Siblings are still listed in other states, and they have a link back to the leader job.

<video autoplay loop muted playsinline loading="lazy" preload="none" style="width: 100%; border-radius: 12px;">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-chains-av1.mp4" type="video/mp4" codecs="av01">
  <source src="https://oban-pro-assets.s3.eu-west-2.amazonaws.com/web-2-13-chains.mp4" type="video/mp4">
</video>

Chains and backfills show a badge on the jobs table, matching chunks. Job details gain Chain and
Backfill rows that link to the previous, next, and all related jobs in the sequence, along with
each job's execution state. All three composition tools gain a filter, like `chain:1234` to help
target all related jobs.

## v2.13.4 - 2026-12-16

### Changes

- [Standalone] Require a shared `SECRET_KEY_BASE` for multiple replicas

  The standalone image no longer ships with a secret key, and a random key is generated on each boot
  when one isn't set. Deployments with multiple replicas behind a load balancer must set a shared
  `SECRET_KEY_BASE` of at least 64 bytes.

### Bug Fixes

- [Jobs] Escape search suggestions for matching highlights

  Suggestions were wrapped in highlight tags and rendered as raw HTML without escaping. Because
  suggestions include values from jobs, such as `args`, `meta`, and `tags`, any markup an
  application placed in a job would render as live elements in the dashboard when a user searched
  for that key.

  Suggestion text is now escaped, and only the highlight tags are rendered as markup.

  Fixes CVE-2026-146897

- [Standalone] Stop shipping a shared secret in standalone image

  The standalone image used a hard-coded `secret_key_base`, so every container signed and accepted
  the same sessions. Because the LiveView socket isn't behind Basic Auth, anybody able to reach a
  container could use a session from their own copy of the image to bypass
  `BASIC_AUTH_USER`/`BASIC_AUTH_PASS` and `OBAN_READ_ONLY`, then read job args and cancel, retry,
  or delete jobs.

  The key is now read from `SECRET_KEY_BASE`, or randomly generated on each boot when it isn't set.

  In addition, the socket now requires the session from a successful Basic Auth challenge, so a
  signed LiveView session alone isn't enough to connect, and changing the credentials expires
  existing sessions.

  Fixes CVE-2026-152186

## v2.13.3 - 2026-12-10

### Enhancements

- [Crons] Manage dynamic crons without Pro functions

  Creating, editing, pausing, and deleting dynamic crons now goes through local changesets and
  queries. The crons page behaves the same whether or not Pro is loaded, which lets a standalone
  dashboard manage entries in the `oban_crons` table.

- [Dashboard] Gate features on tables rather than loaded modules

  The global and rate limit forms, the workflows page, and the job archive are now available
  whenever the backing tables exist, regardless of whether Pro is loaded or which engine Web runs.
  That lets a standalone dashboard manage Pro features for nodes in any language without an Elixir
  Pro license.

  Workflow cancel and retry still require Pro to be loaded.

- [Jobs] Edit search filter chips in place

  Clicking a filter chip removes the filter and moves its text into the search input for editing,
  and Enter applies it again. Pressing Backspace in an empty input edits the last chip, and pressing
  on empty space in the search box focuses the input.

- [Jobs] Add glob pattern matching to filter suggestions

  Worker suggestions may be expanded with wildcard globs, at any point in the query. The wildcard
  pattern allows a trailing match like `workers:myapp.*` or a leading match like
  `workers:*subsystem*`. The number of matching options is displayed in the filter dropdown, and the
  pattern is retained for editing while the exact names are still used for filtering.

- [Jobs] Filter jobs by queue and node patterns

  Patterns such as `queues:tenant_*` or `nodes:web.*` now work the same way as worker patterns.
  Queue and node suggestions also include names from recent metrics, so new queues and nodes show up
  without waiting for the cached hints to refresh.

- [Jobs] Suggest workers from recent metrics

  Worker suggestions came from a cached query that included recent jobs. A new worker wouldn't
  appear until the cache was purged, up to five minutes later. Suggestions now include any worker
  that reported metrics in the last two minutes, which covers a worker from its first execution.

- [Pruners] Manage pruning rules without Pro functions

  Pruner rule management now goes through the local schema and queries rather than using Pro.

  The pruners page is available whenever the `oban_pruners` table exists, whether or not Pro is
  loaded, which lets a standalone dashboard manage rules for nodes in any language.

### Bug Fixes

- [Crons] Preserve cron name after subsequent edits

  Editing other fields in the cron form would reset the name back to the worker. Now a custom name
  is preserved regardless of edit order.

- [Dashboard] Retract actions Web can't confirm without Pro

  Externally stored recordings need Pro's storage backend to load, so without Pro the job detail
  explains that instead of showing a load button that would fail.

  The pruners page only warns that no pruner is configured when the instance runs queues or plugins
  of its own. A dashboard-only instance can't tell what other nodes run, so it no longer claims that
  rules are never applied.

- [Jobs] Fix search box focus and suggestion bugs

  Clicking the focused search input no longer closes the suggestions, picking a qualifier keeps
  focus in the input, and editing reopens the list. The list closes when focus leaves the form,
  including when an extension swallows Escape.

  Clearing no longer restores the previous input, Enter submits the typed terms even before a
  debounced change, and single value qualifiers like state replace the current value instead of
  failing to merge. Slow suggestions for stale input are dropped, and long chips no longer sit under
  the clear button.

- [Jobs] Surface failed search suggestions

  A slow suggestion lookup that failed was silently dropped and left the search spinner running.
  Failures now crash the dashboard view like any other error, and typing no longer waits on a lookup
  in progress.

- [Jobs] Omit blank node from search suggestions

  Jobs that were cancelled or discarded without ever running have no node, which showed up as an
  empty first option when suggesting `nodes:` values.

- [Queues] Persist queue pause and resume for pro queues

  Pause and resume now write to the database for pro queues before broadcasting a change
  notification. A success message means that the change was persisted, though pausing or resuming
  for a single node is still ephemeral.

## v2.13.2 - 2026-11-11

### Enhancements

- [Dashboard] Compress and slim down embedded JS and CSS

  Dashboard JS/CSS are now gzipped once at compile time. Clients that accept gzip get the
  compressed copy, so hosts that don't compress responses themselves (e.g. Cowboy) no longer send
  the full bundle. Bandit and others no longer repeat that work on every request.

  The embedded Phoenix and LiveView scripts now use their minified builds, which cuts roughly
  190KB from the uncompressed bundle.

- [Dashboard] Use a subset of Inter with a content hash

  Upgrade Inter to 4.1, reduce the total size from 226kb to 51kb, and use a content hash to make
  future changes bust the cache.

- [Jobs] Check selected jobs by id when refreshing

  Only refresh selected jobs rather than querying the entire query window before filtering. The
  new approach is a primary key lookup regardless of how many jobs are selected or filters
  applied.

- [Jobs] Use indexes for backfill and chain lookups

  Backfill and chain indexes are partial and require a predicate check for the planner to use
  them. Backfill lookups now include the key test so they use the index. Filtering by chain uses
  containment through the meta index, because the chain index excludes completed jobs.

- [Standalone] Add standalone clustering and pg notifier support

  Previously, the standalone web dashboard could only use the postgres notifier for metrics and
  signaling. That's not ideal in a production environment, and now that Oban Py Pro supports
  Distributed Erlang, the standalone Web container needs to support clustering.

  Set `OBAN_NOTIFIER` to "pg" to switch notifiers, and `CLUSTER_HOSTS` to a comma separated list
  of hosts to join. The dashboard connects to every node registered with EPMD on those hosts, the
  same way oban-py's notifier discovers nodes. Postgres remains the default.

- [Workflows] Cache workflow search suggestions

  Suggesting for workflows queried the entire workflows table for each keydown. Suggestions are
  now cached for a few minutes, the same as job suggestions.

  Cached suggestions are also kept separately for each Oban instance. Previously, instances shown
  in the same dashboard shared one set of job suggestions.

- [Workflows] Read sub-workflow graph state from workflow counts

  Sub-workflow state now comes from workflow table counts, and names are read from a single job
  per sub-workflow.

- [Workflows] Sort workflows by id rather than insertion time

  The workflows table has no index on `inserted_at`, so the default sort read and sorted every
  workflow on each refresh. Workflow ids are UUIDv7 by default, which already sort by creation
  time, so the default order now follows the primary key instead.

- [Workflows] Switch dagre out for maintained @dagrejs/dagre

  Workflow graphs now use @dagrejs/dagre 2.0.0, which drops the lodash dependency and trims about
  55KB from the JS bundle.

### Bug Fixes

- [Job Details] Limit job history to recent jobs and load async

  Opening job details could time out with infrequent workers and a large table. Without an index
  on `worker`, finding the last 60 runs could search most of the table. To make it worse, the
  query would run on every refresh.

  Now history uses the same query limit to restrict lookback, and the chart loads async. After
  the initial load, job details are only refreshed by id to limit overall query load.

- [Queues] Sort by rate limit usage for every algorithm

  Sorting by rate limit assumed sliding windows and raised on queues using the other algorithms.

- [Standalone] Use IPv4 loopback for the standalone healthcheck

  Force using IPv4 because localhost may resolve to `::1` first, and the endpoint only binds
  IPv4.

## v2.13.1 - 2026-10-08

### Enhancements

- [Resolver] Add `cron_query_limit/0` callback to bound cron history

  Cron history searches a bounded window of the most recent jobs, defaulting to 100k. Lower the
  limit to speed up the crons page on large tables, or set it to `:infinity` to search all jobs.

### Bug Fixes

- [Crons] Keep the crons page responsive without a `meta` index

  Cron history searches a bounded window of recent jobs and loads in a single pass, so the page
  stays fast after dropping the optional `meta` GIN index. The crontab also loads in the
  background, so a slow history query no longer blocks or crashes the page.

- [Dashboard] Preserve punctuation in search filter values

  Search terms were stripped of characters like `/`, `+`, and `$` before parsing, a holdover from
  legacy full-text search. Filtering by values like `names:foo/bar` now matches as expected.

- [Dashboard] Show validation errors inline for new jobs and crons

  Failures were reported through a flash rendered beneath the drawer, so an invalid submission
  appeared to do nothing. Errors now show inline and mark the offending fields invalid, matching
  the pruner and detail forms.

- [Job Details] Hide job editing from users without update access

  Read only users saw a disabled edit form that exposed raw job args and bypassed any redaction
  from `format_job_args/1`. The edit section is now omitted unless the user can update jobs.

- [Queues] Select all matching queues from the header checkbox

  The select all checkbox selects every matching queue, not only the visible ones, so bulk pause,
  resume, and stop work regardless of how many queues are running.

## v2.13.0 - 2026-09-15

### Enhancements

- [Crons] Sharpen the crons index for triage

  Next run is evaluated in the entry's own timezone, paused entries read "paused", and `@reboot`
  entries read "at reboot". Last and next run carry the exact clock in a tooltip, the schedule sort
  orders by frequency, and the name sort groups entries by handler. Dynamic and decorated entries
  are marked with icons in the status column, and job history is only fetched for the page that
  renders.

- [Crons] Show decorated crons by their handler

  Pro v1.8 persists decorated cron functions as `Oban.Pro.Decorator` entries. The crons page
  derives the handler name for those entries and uses it consistently.

- [Crons] Use inline editing for cron details

  Cron details edit in place, matching pruners. Clearing an option like queue, timezone, tags, or
  args removes it rather than being ignored, renaming reopens the cron at its new address, and
  invalid expressions or args are reported inline.

- [Dashboard] Make search, sort, and tables usable by keyboard

  Search is a proper combobox where `Tab` only completes when there's something to complete, arrow
  keys move through suggestions, and `Enter` picks one. Sort is a real menu with a separate
  direction toggle, and the header, nav, and footer are fully keyboard operable.

- [Dashboard] Show a second unit in relative times

  Relative times carry a second unit for hours and days, so "1h" reads as "1h 14m" and "1d" as
  "1d 9h", which is enough resolution to tell whether a cron is late.

- [Dashboard] Match detail pages for queues, crons, pruners, and jobs

  Detail pages share the same layout, form behavior, and language. Edit forms validate every field
  and only submit what changed, so a refresh never overwrites edits in progress. Unavailable
  actions explain why in their tooltips, deletes ask for confirmation, and copy buttons show
  "Copied" feedback.

- [Dashboard] Share empty state components across pages

  Empty, no-match, promo, and missing-migration states render through shared components. Every
  filtered miss offers a way to clear filters, and workflows prompt for the missing migration
  instead of claiming Pro is absent.

- [Dashboard] Align headings, footers, and history for index pages

  Index panels share one title style and one paging footer that's hidden until a page is full.
  Applying or clearing a search replaces history, so Back leaves the page instead of stepping
  through filters.

- [Dashboard] Improve contrast and screen reader labels throughout

  State icons, counts, sparklines, toggles, and charts are named for assistive tech, and yellow,
  cyan, and emerald state text is darkened in light mode to meet contrast requirements.

- [Jobs] Browse and delete archived jobs

  A toggled `archive` mode lists jobs from the Pro archive table with the same filtering, search,
  and deletion as live jobs.

- [Jobs] Group, link, and steady the jobs chart

  Grouping follows filters or an explicit `Group` choice, series use a stable palette with a
  legend, clicking a series filters the list, and the tooltip sits beside the hovered column.

- [Jobs] Make the sidebar stateful and persistent

  The queue count column follows the selected state, collapsed sections are remembered, queue rows
  link to their detail page, and state deep links select the right state on first render.

- [Jobs] Show chunk leaders and members in job views

  Running chunks appear as a combined unit in the executing view, siblings are marked with their
  leader elsewhere, and a `chunks:` filter shows every member of a chunk.

- [Jobs] Highlight chains and backfills on jobs

  Chains and backfills show a badge on the jobs table, and job details link to related jobs in the
  sequence with their execution state.

- [Jobs] Confirm bulk actions with visible filters

  Bulk cancel, retry, run, delete, and queue stop ask for confirmation with a sentence naming how
  many jobs are affected, their state, and the active filters. Selections survive loading more rows
  or changing the sort, reaching the bulk action limit explains that select all can be repeated,
  and select all honors a resolver's custom `bulk_action_limit`.

- [Jobs] Keep the jobs header sticky and selections visible

  Search, sort, and bulk actions stay reachable while scrolling, selected rows are tinted, and
  clicking the header checkbox with a partial selection completes the visible page instead of
  clearing it.

- [Jobs] Name the active state and time column

  The heading shows which state the rows belong to, and the time column header says what its value
  means for that state, such as Running, Next retry, or Finished.

- [Job Details] Support externally stored recorded output

  Recorded output is fetched through Pro's storage backend, so jobs recorded to an external store
  show their output rather than a storage key. External output loads on demand, and the panel
  reports stored size and distinguishes nothing recorded, missing output, and an unreachable
  backend.

- [Job Details] Display process PID in job diagnostics

  Executing Pro jobs show the process PID alongside the node and status.

- [Pruners] Add pruners page for managing retention rules

  Pro v1.8 pruning rules are listed with their precedence, match, and retention details, and can
  be reordered, edited inline, or created from a side drawer. Concurrent edits are recovered
  gracefully rather than discarding work in progress.

- [Queues] Sharpen the queues index for triage

  Queue counts are split into available, scheduled, and retryable columns with state dots that
  link into the jobs list. Bare search filters by queue name, sorting by counts and executing
  works, paused or terminating queues show in amber, and bulk action toasts name the queues they
  touched.

- [Queues] Support per node scaling for global limits

  Global limits with `per_node: true` are read from producer checks and preserved when editing.
  The global limit stat distinguishes "N cluster-wide" from "N per node", and queue totals scale
  with node count so utilization reflects real capacity.

- [Resolver] Add `recorded_size_limit/0` resolver callback

  Caps rendered recorded output at 256kb by default. Decoding also follows the job's
  `safe_decode` setting instead of always forcing `:safe`.

- [Workflows] Support workflow compensations

  Compensations roll back completed steps when a workflow fails. Workflow details gain a
  compensation section reporting rollback state and jobs, compensations appear in the index under
  the workflow they roll back, and a new `kinds:` qualifier filters them in or out.

- [Workflows] Make the workflows index accurate and scannable

  Progress shows each state instead of hiding failures inside a "finished" segment, activity
  counts only what exists, rows needing attention carry an edge cue, and status agrees with the
  started and duration columns.

- [Workflows] Improve workflow detail legibility and safety

  The graph sizes to its content and opens on the running or first failed step, with
  keyboard-focusable nodes. Cancel and Retry confirm before acting, disable when nothing applies,
  and report affected counts.

- [Workflows] Look up origin names after the workflow limit

  The index joined every root against its origin before sorting, even though only compensations
  have an origin. A correlated subquery now runs for the visible rows alone, cutting used buffers
  by more than half on an index with thousands of workflows.

### Changes

- [Crons] Remove the worker sort from the crons index

  The name sort now orders by handler and then entry name, so entries that share a worker stay
  adjacent without a separate sort.

- [Dashboard] Title detail pages consistently

  Each detail heading and browser title reads as the name followed by its kind, and create pages
  use the same wording as their forms.

- [Jobs] Remove the "full" count option from the jobs chart

  The count series rarely changed and the sidebar already carries those numbers.

### Bug Fixes

- [Crons] Fix slow crons page load on Postgres

  Fetching cron history caused a full table backward scan for every entry, taking multiple seconds
  on large tables. The history query filters before sorting so Postgres uses the index, while
  remaining compatible with CockroachDB.

- [Crons] Evaluate next run in the entry's timezone

  A `0 9 * * *` entry zoned to Chicago now shows a 9am local fire rather than 9am UTC.

- [Dashboard] Restore Inter and Menlo fonts after the Tailwind v4 upgrade

  The theme declared fonts with names Tailwind v4 no longer uses, so every page silently fell back
  to the system font.

- [Dashboard] Fix refresh shortcut toggling twice per press

  The shortcut listener stacked on every reconnect, so `r` flipped refresh off and back on
  immediately. Toggling off now cancels the pending timer.

- [Dashboard] Raise a descriptive error for denied actions

  Enforcing access raised `AccessError` without a message, which failed during formatting and
  obscured the cause. The error now names the denied action and the access level that disallows
  it.

- [Dashboard] Respect `resolve_instances/1` for stashed and default instances

  Instance selection honors the resolver for the default instance, and the default telemetry
  logger reports the actual instance name instead of always logging `Oban`.

- [Jobs] Refresh the jobs chart on every tick

  The chart only re-queried when the page's second-resolution timestamp changed, so refreshes
  landing in the same second were skipped.

- [Jobs] Keep chart selection between navigated pages

  Chart settings are mirrored into mounted state and read fresh on every join, so they survive a
  remount.

- [Job Details] Disable job detail actions without access

  Cancel, retry, delete, and edit buttons are gated on resolver access, matching the queues and
  workflows pages. Previously read only users saw enabled buttons that did nothing when clicked.

- [Queues] Use fixed buckets for the queue detail sparkline

  Idle periods were compressed away, so buckets minutes apart rendered as neighbors and every axis
  label showed the same time. History now spans the full lookback window with a zero count where
  nothing executed.

- [Workflows] Add partial-index predicate to sub-workflow parent subquery

  The parent dependency subquery lacked the `meta ? 'workflow_id'` predicate, so Postgres couldn't
  use the partial workflow index and scanned the jobs table instead.
