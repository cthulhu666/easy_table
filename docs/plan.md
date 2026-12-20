# Revival plan

Delete each step when it lands. Last release: 0.0.10 (2018).

## Where it stands (checked 2026-12-20, Ruby 3.4.13, actionview 8.1.4.1)

- The library code runs on Rails 8.1. The suite does not run as committed:
  - `require 'mocha/setup'` is gone in current mocha (use `mocha/minitest`).
  - The fake `module Rails` in `test/test_helper.rb` breaks `shoulda-context` 2.0.
  With both worked around (and `shoulda-context` pinned to 1.x), all 20 existing tests pass.
- Bugs, reproduced:
  - `column :x, opts` mutates the caller's `opts`: `header_*` keys are deleted. A hash shared by
    two columns loses its header attributes after the first.
  - A span with no columns raises `NameError` (`Span#td` calls an undefined `columns`).
- CI configs (Travis, CircleCI) target Ruby 2.4/2.5; travis-ci.org is shut down. Appraisal
  targets Rails 4.2 and 5.1.

## Steps

1. **Run the suite as is.** Fix only the test helper (`mocha/minitest` or drop mocha, which no
   test uses; remove the fake `module Rails`). No other change.
2. **Pin current behaviour.** Characterization tests on the full HTML of each README example and
   of the three tables in `test/action_view_extensions/table_helper_test.rb` (`tr_*`, `header_*`,
   nested spans, `header_rowspan`, untitled span). Replace `test/components/spans_test.rb`, which
   reads `Tree::TreeNode` and ivars, with tests at the DSL level.
3. **Current stack.** `shoulda` → `ActiveSupport::TestCase` `test` blocks;
   `required_ruby_version >= 3.2` (`Data.define`); runtime deps `actionview` + `activesupport`,
   `actionpack` to development (`ActionView::TestCase` needs it), drop `activemodel`; load the
   helper with `ActiveSupport.on_load(:action_view)`; drop the `transform_values!` refinement.
   Appraisal for Rails 7.2, 8.0, 8.1; CI on Ruby 3.3, 3.4, 4.0. One GitHub Actions workflow; delete Travis and CircleCI.
   Add `standard`, with its reformat in a commit of its own.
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
   bump, gemspec homepage. Publishing to RubyGems is Kuba's call.
