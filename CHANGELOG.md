# Changelog

## 1.0.0 (2026-12-21)

Breaking: the gem no longer guesses from the controller or the record class.

- Rows get no `id` unless you pass `tr_id:` (a value or a proc). Use
  `tr_id: ->(record) { dom_id(record) }` to get ids back.
- Column headers come from `model.human_attribute_name` when `table_for(..., model: Model)` is
  given, else the column name. The `easy_table.<controller_name>` lookup is gone. Span headers
  are the label or the title, never translated.
- A column header above the last header row gets `rowspan` automatically. `header_rowspan` still
  overrides it.
- A column block receives only the record. The second argument is gone.

- Requires Ruby >= 3.2 and Rails (actionview, activesupport) 7.2 to 8.x; Rails 9 is allowed once it is tested.
- The helper loads lazily through `ActiveSupport.on_load(:action_view)`.
- The `rubytree` dependency is gone.
- `table_for` and `column` no longer mutate the options hash you pass.
- A span with no columns or spans, or a span without a block, raises `ArgumentError`.
- Column values are read with `public_send`. A private method now raises `NoMethodError`.
- `table_for` with no block, or a block that defines no columns, raises `ArgumentError`.
- A column block follows Rails `capture`: it writes to the template or returns a String. Any
  other return value (`{ |p| p.id + 1 }`) gives an empty cell; use `.to_s`.
- A span's own `scope:` option now wins over the default `scope="col"`. `colspan` is always
  computed.
- A proc in a `header_*` or span option raises `ArgumentError`. It used to print as text. Procs
  work on `td` and `tr_*` options.
- `column` raises `ArgumentError` unless the name is a Symbol or String. `span` does the same
  unless the name is nil, a Symbol or a String.
- `table_for` raises `ArgumentError` when the options are not a Hash or the collection does not
  respond to `each`. Any collection with `each` works.
- A proc in a `table_for` option other than `tr_*`, or as a column or span label, raises
  `ArgumentError`.
- `table_for` accepts string option keys (`"model" => Person`, `"data-x" => "y"`) like symbol keys.
- Template text inside the `table_for` block no longer leaks above the table. Whitespace is
  dropped; other text raises `ArgumentError`. HTML comments there are dropped.
- `span` with more than a name, a label and options raises `ArgumentError`. It used to ignore the
  extra arguments.
- `column` with options that are not a Hash raises `ArgumentError`. It used to raise `NoMethodError`.
- The gemspec declares the MIT license.
