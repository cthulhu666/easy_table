# Changelog

## Unreleased

- Requires Ruby >= 3.2 and Rails (actionview, activesupport) 7.2 or newer.
- The helper loads lazily through `ActiveSupport.on_load(:action_view)`.
- The `rubytree` dependency is gone.
- `table_for` and `column` no longer mutate the options hash you pass.
- A span with no columns or spans, or a span without a block, raises `ArgumentError`.
- Column values are read with `public_send`. A private method now raises `NoMethodError`.
- The second argument of a column block is now an `EasyTable::Column` (`name`, `label`, `attrs`,
  `header_attrs`, `block`), not the old internal component object.
- `table_for` with no columns renders empty rows instead of raising.
- Template text inside the `table_for` block no longer leaks above the table. Whitespace is
  dropped; other text raises `ArgumentError`.
