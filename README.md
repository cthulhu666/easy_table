# EasyTable

[![Gem Version](https://badge.fury.io/rb/easy_table.svg)](https://badge.fury.io/rb/easy_table)
[![CI](https://github.com/cthulhu666/easy_table/actions/workflows/ci.yml/badge.svg)](https://github.com/cthulhu666/easy_table/actions/workflows/ci.yml)

A Rails view helper, `table_for`, that builds an HTML table from a collection and a small column DSL.

## Install

```ruby
gem "easy_table"
```

Requires Ruby >= 3.2 and Rails (actionview, activesupport) 7.2 or newer.

## Usage

The examples assume `@people` holds `Person` records with `id`, `name`, `surname`, `email` and
`phone`. Each row gets the id `<model>-<id>`, e.g. `person-1`.

Keep only DSL calls inside the `table_for` block. Text written there between the calls is not
part of the table: it is output before it.

### Columns

ERB:

```erb
<%= table_for(@people) do |t| %>
  <% t.column :name %>
  <% t.column :surname %>
<% end %>
```

Haml:

```haml
= table_for(@people) do |t|
  - t.column :name
  - t.column :surname
```

Output for one person, John Doe (id 1):

```html
<table>
  <thead><tr><th>name</th><th>surname</th></tr></thead>
  <tbody><tr id="person-1"><td>John</td><td>Doe</td></tr></tbody>
</table>
```

### Column blocks and attributes

ERB:

```erb
<%= table_for(@people, class: "people") do |t| %>
  <% t.column :name, class: "name" do |person| %><%= person.name.downcase %><% end %>
  <% t.column :surname, class: ->(person) { ["surname", person.surname.length > 5 && "long"].compact } do |person| %><%= person.surname.upcase %><% end %>
<% end %>
```

Haml:

```haml
= table_for(@people, class: "people") do |t|
  - t.column :name, class: "name" do |person|
    = person.name.downcase
  - t.column :surname, class: ->(person) { ["surname", person.surname.length > 5 && "long"].compact } do |person|
    = person.surname.upcase
```

Output for John Doe (1) and Alice Cooper (2):

```html
<table class="people">
  <thead><tr><th>name</th><th>surname</th></tr></thead>
  <tbody>
    <tr id="person-1"><td class="name">john</td><td class="surname">DOE</td></tr>
    <tr id="person-2"><td class="name">alice</td><td class="surname long">COOPER</td></tr>
  </tbody>
</table>
```

### Spans

ERB:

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

Haml:

```haml
= table_for(@people) do |t|
  - t.span "personal data" do |s|
    - s.column :name
    - s.column :surname
  - t.span "contact data" do |s|
    - s.column :email
    - s.column :phone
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

Spans nest. Header rows get no automatic `rowspan`; pass `header_rowspan` yourself.

## Options

- `table_for(collection, options)`: `class` and any other key become HTML attributes of
  `<table>`. A key that starts with `tr_` goes to every `<tr>` in the body, without the prefix
  (`tr_class: "row"` gives `class="row"`).
- Attribute values can be procs. A proc is called with the record: `class: ->(person) { ... }`
  on a column, `tr_title: ->(person) { person.name }` on `table_for`.
- `column(name, label = nil, options = {}, &block)`: options become attributes of each `<td>`.
  Keys that start with `header_` go to the `<th>` instead, without the prefix
  (`header_class: "head"` gives `<th class="head">`).
- Column block: `|record, column|`. Output written to the template goes in the `<td>`. `column`
  is an `EasyTable::Column` with `name`, `label`, `attrs`, `header_attrs` and `block`. Without a
  block the cell is `record.public_send(name)`.
- `span(title = nil, label = nil, options = {})`: groups columns and spans under a header with
  `colspan` and `scope="col"`. Options become `<th>` attributes. The title is optional.
- Labels: the second argument of `column` or `span` sets the header text:
  `t.column :name, "First name"`.

## I18n

Header text is looked up as `easy_table.<controller_name.singularize>.<column>`. The default is
the column name.

```yaml
en:
  easy_table:
    person: # PeopleController
      name: "Name"
      surname: "Surname"
```

An explicit label wins over the lookup.

## Errors

- A span with no columns or spans raises `ArgumentError`. So does a span called without a block.
- Private methods are not read as column values: `NoMethodError`.

Raised inside a template, the error reaches you wrapped in `ActionView::Template::Error`.

## Contributing

See [AGENTS.md](./AGENTS.md) for the rules. Before you push:

```
bundle exec rake test
bundle exec standardrb
```
