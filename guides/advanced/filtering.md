# Filtering

The filter bar supports advanced syntax to whittle down jobs based on multiple fields. All
searches require a qualifier to narrow criteria for fast queries. While the exact-match qualifier
syntax is more restrictive than full text searching, it is **vastly faster** in most situations
and always indexable.

> ### Query Limits {: .info}
>
> To minimize load, only the **most recent 100k jobs** are searched (approximately, across all
> states). Use the `c:Oban.Web.Resolver.jobs_query_limit/1` callback to configure a different
> general or per state limit, or disable limiting entirely.

## Qualifiers

Qualifiers are used to target a specific `Oban.Job` field. The available qualifiers are:

| Qualifier     | Description            | Example                 |
| ------------- | ---------------------- | ----------------------- |
| `args.`       | a key or value in args | `args.id:123`           |
| `backfills:`  | backfill id            | `backfills:0192a1b2-…`  |
| `chains:`     | chain id               | `chains:aB3d…`          |
| `chunks:`     | chunk leader job id    | `chunks:123`            |
| `ids:`        | one or more job ids    | `ids:1,2,3`             |
| `meta.`       | a key or value in meta | `meta.batch_id:123`     |
| `nodes:`      | host name              | `nodes:worker@somehost` |
| `priorities:` | number from 0 to 9     | `priorities:1`          |
| `queues:`     | queue name             | `queues:default`        |
| `tags:`       | tag name               | `tags:super,duper`      |
| `workers:`    | worker module name     | `workers:MyApp.Worker`  |

## Wildcard Patterns

The `nodes:`, `queues:`, and `workers:` qualifiers accept a `*` wildcard that stands for any run
of characters, including none. A wildcard may go anywhere in a value, and more than once:

| Pattern                 | Matches                                             |
| ----------------------- | --------------------------------------------------- |
| `workers:MyApp.Mail.*`  | every worker in the `MyApp.Mail` namespace          |
| `workers:*Digest*`      | any worker with `Digest` in its name                |
| `workers:*.Importer`    | workers named `Importer` in any namespace           |
| `queues:tenant_*`       | queues with a `tenant_` prefix                      |
| `nodes:web.*`           | nodes that start with `web.`                        |
| `workers:MyApp.*Sync*`  | `MyApp` workers with `Sync` somewhere after the dot |

Patterns ignore case, so `workers:*digest*` and `workers:*Digest*` are equivalent. Without a
wildcard a value is still an exact, case-sensitive match.

Patterns can be mixed with exact values in a comma separated list, e.g.
`queues:default,tenant_*`, and combined with any other qualifier.

As you type a pattern the first suggestion shows how many names it currently matches, followed
by the names themselves. Typing a plain fragment that matches more than one name also offers a
wrapped pattern, so `workers:Digest` suggests `*Digest*` after the individual workers.

> #### Patterns Match Known Names {: .info}
>
> A pattern is expanded to the node, queue, or worker names that are currently known, and jobs
> are then filtered by those exact names. Known names are the same ones offered as suggestions:
> those found in recent jobs (see [Suggestion Caching](#suggestion-caching)) and those reporting
> metrics within the last few minutes. A pattern that doesn't match any known name won't match
> any jobs.

## Nested Args/Meta Paths

The structured `jsonb` fields, `args` and `meta`, require searching in a path specified with a
"dot" syntax. For example:

* `args.user.plan.name:business`
* `meta.worker_id:123`
* `meta.batch_callback_args.some_id:123`

To aid in path construction and value matching the filter combobox will suggest paths after a `.`
and values at that path after a `:`.

> #### Multiple Values {: .info}
> 
> Comma separation doesn't work for `args` or `meta` filters. That's because they use a highly
> optimized containment query which doesn't support multiple values.

## Quoted Searches

If your search query contains whitespace or punctuation you need to surround it with quotation
marks. For example:

* `args.address.city:"New York City"`

In practice this isn't much of an issue because only `args` or `meta` may contain whitespace
anyhow.

You can't use the following characters as part of your search query:

`, : ; / \ ' = * ! ? # $ & + ^ | ~ < > ( ) { } [ ]`

The search will strip these symbols and ignore them. The one exception is `*`, which is kept as a
[wildcard](#wildcard-patterns) for `nodes:`, `queues:`, and `workers:` values.

## Suggestion Caching

Suggestions are lazily fetched and cached for subsequent lookups. By default, suggestion queries
are limited to the most recent 10k jobs to minimize database load. You can change the limit with
the `c:Oban.Web.Resolver.hint_query_limit/1` callback in a custom resolver.

Cached items are purged after a fixed 5 minute period, which isn't configurable.
