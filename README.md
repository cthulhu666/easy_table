# EasyTable

[![Gem Version](https://badge.fury.io/rb/easy_table.svg)](https://badge.fury.io/rb/easy_table)
[![CI](https://github.com/cthulhu666/easy_table/actions/workflows/ci.yml/badge.svg)](https://github.com/cthulhu666/easy_table/actions/workflows/ci.yml)

A Rails view helper, `table_for`, that builds an HTML table from a collection and a small column DSL.

## Install

```ruby
gem "easy_table"
```

Requires Ruby >= 3.2 and Rails (actionview, activesupport) 7.2 to 8.x; Rails 9 is allowed once it is tested.

## Usage

The examples assume `@people` holds `Person` records with `id`, `name`, `surname`, `email` and
`phone`.

Only DSL calls go inside the `table_for` block. Whitespace there is dropped; any other text
raises `ArgumentError`.

Examples are in ERB. The helper works the same in Haml:

```haml
= table_for(@people) do |t|
  - t.column :name
  - t.column :surname
```

### Columns

```erb
<%= table_for(@people) do |t| %>
  <% t.column :name %>
  <% t.column :surname %>
<% end %>
```

Output for one person, John Doe:

```html
<table>
  <thead><tr><th>name</th><th>surname</th></tr></thead>
  <tbody><tr><td>John</td><td>Doe</td></tr></tbody>
</table>
```

### Column blocks and attributes

```erb
<%= table_for(@people, class: "people") do |t| %>
  <% t.column :name, class: "name" do |person| %><%= person.name.downcase %><% end %>
  <% t.column :surname, class: ->(person) { ["surname", person.surname.length > 5 && "long"].compact } do |person| %><%= person.surname.upcase %><% end %>
<% end %>
```

Output for John Doe and Alice Cooper:

```html
<table class="people">
  <thead><tr><th>name</th><th>surname</th></tr></thead>
  <tbody>
    <tr><td class="name">john</td><td class="surname">DOE</td></tr>
    <tr><td class="name">alice</td><td class="surname long">COOPER</td></tr>
  </tbody>
</table>
```

### Row ids

Rows get no `id` unless you pass `tr_id:`, a value or a proc like any `tr_` option. `dom_id` is
available in the proc inside a view:

```erb
<%= table_for(@people, tr_id: ->(person) { dom_id(person) }) do |t| %>
  <% t.column :name %>
<% end %>
```

Output for John Doe (id 1):

```html
<tbody><tr id="person_1"><td>John</td></tr></tbody>
```

### Spans

```erb
<%= table_for(@people) do |t| %>
  <% t.span "personal data" do |s| %>
    <% s.column :name %>
    <% s.column :surname %>
  <% end %>
  <% t.span "contact data" do |s| %>
    <% s.column :email %>
    <% s.column :phone %>
  <% end %>
<% end %>
```

Output header (the body has four cells per row):

```html
<thead>
  <tr>
    <th colspan="2" scope="col">personal data</th>
    <th colspan="2" scope="col">contact data</th>
  </tr>
  <tr><th>name</th><th>surname</th><th>email</th><th>phone</th></tr>
</thead>
```

Spans nest. A column header above the last header row gets a `rowspan` down to it, so it fills
the grid. Pass `header_rowspan` on the column to set your own.

```erb
<%= table_for(@people) do |t| %>
  <% t.column :name %>
  <% t.span "contact data" do |s| %>
    <% s.column :email %>
  <% end %>
<% end %>
```

```html
<thead>
  <tr><th rowspan="2">name</th><th colspan="1" scope="col">contact data</th></tr>
  <tr><th>email</th></tr>
</thead>
```

## Options

- `table_for(collection, options)`: `model:` is a class that responds to `human_attribute_name`
  (see I18n); it is not an HTML attribute. `class` and any other key become HTML attributes of
  `<table>`. A key that starts with `tr_` goes to every `<tr>` in the body, without the prefix
  (`tr_class: "row"` gives `class="row"`).
- Attribute values can be procs on `td` (column options) and `tr_*` options. A proc is called
  with the record: `class: ->(person) { ... }` on a column, `tr_title: ->(person) { person.name }`
  on `table_for`. `header_*` and span options take plain values: a proc there raises
  `ArgumentError`, since a header has no record.
- `column(name, label = nil, options = {}, &block)`: options become attributes of each `<td>`.
  Keys that start with `header_` go to the `<th>` instead, without the prefix
  (`header_class: "head"` gives `<th class="head">`).
- Column block: `|record|`. A block writes to the template or returns a String; call `to_s` on
  other values. Any other return value gives an empty cell. Without a block the cell is
  `record.public_send(name)`.
- `rowspan` on column headers is automatic (see Spans). `header_rowspan` overrides it.
- `span(title = nil, label = nil, options = {})`: groups columns and spans under a header with
  `colspan` and `scope="col"`. Options become `<th>` attributes. The title is optional.
- Labels: the second argument of `column` or `span` sets the header text:
  `t.column :name, "First name"`. See I18n for the default.

## I18n

Header text for a column is, in order:

1. the explicit label: `t.column :name, "First name"`;
2. `model.human_attribute_name(column)` when `table_for(..., model: Person)` is given;
3. the column name as a string.

Nothing is read from the controller or the record class. `model:` is what Rails' own
`human_attribute_name` uses, so keys under `activerecord.attributes` (Active Record) and
`activemodel.attributes` (Active Model) apply. Without a translation Rails humanizes the name
(`"Name"`).

```yaml
en:
  activerecord:
    attributes:
      person:
        name: "Name"
        surname: "Surname"
```

```erb
<%= table_for(@people, model: Person) do |t| %>
  <% t.column :name %>
  <% t.column :surname %>
<% end %>
```

A `model:` that does not respond to `human_attribute_name` raises `ArgumentError`.

Span headers are never translated: the text is the explicit label, else the title. Use a label
(`t.span :personal, t("people.personal")`) to translate one.

## Errors

- A span with no columns or spans raises `ArgumentError`. So does a span called without a block.
- `table_for` with no block, or a block that defines no columns, raises `ArgumentError`.
- `table_for` options that are not a Hash, or a collection that does not respond to `each`, raise
  `ArgumentError`.
- A column name that is not a Symbol or String raises `ArgumentError`. So do column options that
  are not a Hash.
- A span name that is not nil, a Symbol or a String raises `ArgumentError`.
- A span called with more than a name, a label and options raises `ArgumentError`.
- A proc in a `header_*` column option, in a span option, or in a `table_for` option other than
  `tr_*` raises `ArgumentError`. So does a proc as a column or span label.
- Private methods are not read as column values: `NoMethodError`.

Raised inside a template, the error reaches you wrapped in `ActionView::Template::Error`.

## Upgrading from 0.0.x

- Row ids are gone. Pass `tr_id: ->(record) { dom_id(record) }` to get them back (the format is
  `person_1`, not `person-1`).
- Headers no longer come from `easy_table.<controller_name>.<column>`. Pass `model: Person` and
  put the texts under `activerecord.attributes.person` (or `activemodel.attributes.person`), or
  pass labels. Without `model:` the header is the column name.
- Span titles are no longer translated. Pass a label.
- A column block gets only the record: `|record|`. The second argument is gone.
- Any text other than whitespace or HTML comments inside the `table_for` block now raises
  `ArgumentError`. It used to leak above the table. HTML comments are dropped.
- Column headers above the last header row get `rowspan` automatically. Remove a hand-written
  `header_rowspan` that only did this; keep one that sets another value.

## Contributing

See [AGENTS.md](./AGENTS.md) for the rules. Before you push:

```
bundle exec rake test
bundle exec standardrb
```
