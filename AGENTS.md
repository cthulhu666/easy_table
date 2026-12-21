# AGENTS.md

Working rules for humans and coding agents on easy_table.

## Project Intent

easy_table is a Rails view helper (`table_for`) that builds HTML tables from a collection and a
small DSL of columns and spans. It is a library: other apps call it, so its public API and its
HTML output are the contract. See [README.md](./README.md) for usage.

## Design Rules

### 1. Pure core, IO at the edges

The core follows these rules; keep it that way.
Layout: `spec.rb` (values and the DSL builder), `layout.rb` (pure functions), `renderer.rb` (edge).

Most of the work is pure: turn a table definition and a collection into a table model (header
rows, colspans, cells, attributes). Only the edge touches Rails: the view context, the output
buffer, `capture`, I18n.

- **Core** (`lib/easy_table/` minus the edge): plain Ruby. No `ActionView`, no `I18n`, no
  `@template`. Takes values, returns values.
- **Edge** (the helper and the renderer): reads the view context, calls the core, writes HTML.
  Keep it thin; no logic that a test of the core could cover.
- Anything the core needs from the outside world (a label lookup) comes in as an argument — a
  value or a callable — never reached for.
- User blocks (`column(:x) { |record, column| ... }`) write to the view buffer. The core carries
  them as opaque values; only the renderer calls them, inside `capture`.

```ruby
# Bad: logic needs a view to test
def head = concat(content_tag(:th, @label || I18n.t(...), @opts))

# Good: pure function returns data; the renderer turns it into tags
def header_rows(spec, label:) = ...   # => [[Header(label:, colspan:, attrs:)]]
```

### 2. Values, not mutation

- Model data with `Data.define` or frozen objects. No setters on core values.
- Never mutate an argument. Options hashes come from the caller and may be shared: build a new
  hash (`except`, `transform_keys`, `merge`), never `delete` from theirs.
- Prefer `map`/`each_with_object`/`sum` over loops that push into outside state.
- Small functions with one job; a method that both computes and renders is two methods.

### 3. Fail loudly at the boundary

- Validate DSL input where it enters (`column`, `span`, `table_for`) and raise `ArgumentError`
  with a message that names the bad value. Past the boundary, the core may assume valid input.
- No silent fallbacks that hide a mistake (e.g. an empty span). Unknown option keys are not a
  mistake: they pass through as HTML attributes.
- Use `public_send`, not `send`, on records.

### 4. Make illegal states unrepresentable

A span always has children; a column is always a leaf. Shape the types so the renderer never asks
"what if this span is empty?". When a `case` classifies the node kinds, list every kind; no
catch-all `else` whose answer is only right for today's kinds.

### 5. Explicit over implicit

The caller states what they want: labels, the model for i18n, row ids. The gem does not infer
them from the controller, the record class, or other context. Behaviour derived only from the
table's own structure (colspan, rowspan) is fine.

## Definition of Ready

1. Non-trivial change: a short overview approved by the maintainer before editing.
2. New feature: a failing test exists and fails for the right reason.
3. Bug fix: a regression test reproduces the defect.
4. Editing a file with test gaps: one new test that closes a gap in it.

## Definition of Done

1. Implementation complete; tests from Definition of Ready pass.
2. `bundle exec rake test` and `bundle exec standardrb` pass. A change to dependencies or loading
   also passes `bundle exec appraisal rake test` (Rails 7.2, 8.0, 8.1).
3. README and docs match the behaviour. A command in a doc is one that ran.
4. Public API or HTML output changed: README example updated and the change noted for the
   changelog.
5. Changes committed.

## Testing

- Core: `ActiveSupport::TestCase`, no view context. Most tests live here.
- Edge: `ActionView::TestCase`, asserting on the rendered HTML (`assert_select`, or the full
  string for small tables).
- No mocks of our own code. If a test needs one, the code is not pure enough yet.

## Collaboration

1. Small, reviewable changes. Do not mix a refactor with a behaviour change.
2. Fix root causes over workarounds when the root cause is tractable.
3. Update docs and tests in the same change as the behaviour.
4. Do not add a runtime dependency without the maintainer's approval.

## Commits, PRs, Comments

**Commits**: `area: what changed`, e.g. `layout: compute colspans from the spec`. The body says
why, not what the diff shows; most changes do not need one.

**PRs**: feature branch, `gh pr create --base master --fill`. The PR body is the commit message.
Leave the PR open: the maintainer merges. Never enable auto-merge.

**Comments** state the invariant (what must hold, and what breaks if not), in the present tense.
Not history; git has that. Prefer a good name over a comment. Do not restate the code.

## Docs

- Treat doc drift as a bug; fix it in the same change.
- When a planned item lands, delete it from the plan. Git is the record of done work.
