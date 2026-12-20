# Revival plan

Delete each step when it lands. Last release: 0.0.10 (2018).

## Where it stands (checked 2026-12-20, Ruby 3.4.13, actionview 8.1.4.1)

- Library and suite run on Rails 7.2, 8.0 and 8.1 (28 tests). Ruby >= 3.2.
- Bugs, reproduced:
  - `column :x, opts` mutates the caller's `opts`: `header_*` keys are deleted. A hash shared by
    two columns loses its header attributes after the first.
  - A span with no columns raises `NameError` (`Span#td` calls an undefined `columns`).
- CI is one GitHub Actions workflow: Ruby 3.3, 3.4, 4.0 over Rails 7.2, 8.0, 8.1, plus
  `standardrb`. Rails 7.2 on Ruby 4.0 is excluded (upstream does not support the pair).

## Steps

4. **Pure core.** Split into:
   - DSL → immutable spec tree (`Data` values for column and span; column blocks held opaque).
   - Pure layout: header rows with colspan; leaf columns in order.
   - Pure row model: per record, cell attributes with procs evaluated.
   - Renderer (edge): model → tags through the view context; calls column blocks inside
     `capture` with `(record, column)` as today; I18n lookup passed in.
   Drop `rubytree`. Step 2's tests stay green throughout.
5. **Bug fixes**, each with a regression test: option mutation; empty span (reject at the DSL
   with `ArgumentError`); `send` → `public_send`; README typo `s.colunm`.
6. **Breaking cleanups (1.0)**, one at a time, each approved first:
   - Row ids via `dom_id` when the record has `to_key`/`model_name`; today's id otherwise.
   - Header i18n keyed by model, not `controller_name`, so one model gets the same headers in
     every controller. Needs a fallback when there is no model (empty collection, plain Ruby
     objects).
   - Automatic `rowspan` for headers shallower than the deepest span (today the caller passes
     `header_rowspan` by hand).
   - Decide what the column block's second argument (the column object) becomes.
7. **Release.** README examples in ERB as well as Haml (Haml-only today), CHANGELOG, version
   bump. Publishing to RubyGems is Kuba's call.
