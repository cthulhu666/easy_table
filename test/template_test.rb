require "test_helper"
require "haml"
require "haml/rails_template"

# Renders the README examples through real ERB and Haml templates.
class TemplateTest < ActionView::TestCase
  def render_erb(source, locals = {})
    render(inline: source, type: :erb, locals: locals)
  end

  def render_haml(source, locals = {})
    render(inline: source, type: :haml, locals: locals)
  end

  def john
    CharPerson.new(1, "John", "Doe", "john.doe@gmail.com", "123456789")
  end

  def alice
    CharPerson.new(2, "Alice", "Cooper", "alice@example.com", "987654321")
  end

  SIMPLE_ERB = <<~ERB
    <%= table_for(people) do |t| %>
      <% t.column :name %>
      <% t.column :surname %>
    <% end %>
  ERB

  CLASSES_ERB = <<~ERB
    <%= table_for(people, class: "people") do |t| %>
      <% t.column :name, class: "name" do |person| %><%= person.name.downcase %><% end %>
      <% t.column :surname, class: ->(person) { ["surname", person.surname.length > 5 && "long"].compact } do |person| %><%= person.surname.upcase %><% end %>
    <% end %>
  ERB

  SPANS_ERB = <<~ERB
    <%= table_for(people) do |t| %>
      <% t.span "personal data" do |s| %>
        <% s.column :name %>
        <% s.column :surname %>
      <% end %>
      <% t.span "contact data" do |s| %>
        <% s.column :email %>
        <% s.column :phone %>
      <% end %>
    <% end %>
  ERB

  LABELS_ERB = <<~ERB
    <%= table_for(people) do |t| %>
      <% t.column :name, "First name" %>
      <% t.column :surname, "Last name" %>
    <% end %>
  ERB

  OPTIONS_ERB = <<~ERB
    <%= table_for(people, id: "team", data: {kind: "people"}, tr_class: "row", tr_title: ->(person) { person.name }) do |t| %>
      <% t.column :name, header_class: "head", title: "the name" %>
    <% end %>
  ERB

  SIMPLE_HAML = <<~HAML
    = table_for(people) do |t|
      - t.column :name
      - t.column :surname
  HAML

  CLASSES_HAML = <<~HAML
    = table_for(people, class: "people") do |t|
      - t.column :name, class: "name" do |person|
        = person.name.downcase
      - t.column :surname, class: ->(person) { ["surname", person.surname.length > 5 && "long"].compact } do |person|
        = person.surname.upcase
  HAML

  SPANS_HAML = <<~HAML
    = table_for(people) do |t|
      - t.span "personal data" do |s|
        - s.column :name
        - s.column :surname
      - t.span "contact data" do |s|
        - s.column :email
        - s.column :phone
  HAML

  test "erb: simplest example" do
    render_erb(SIMPLE_ERB, people: [john])
    assert_select "table > thead > tr > th", count: 2
    assert_select "thead th:nth-child(1)", text: "name"
    assert_select "thead th:nth-child(2)", text: "surname"
    assert_select "tbody > tr > td", count: 2
    assert_select "tbody td:nth-child(1)", text: "John"
    assert_select "tbody td:nth-child(2)", text: "Doe"
  end

  test "erb: classes and procs" do
    render_erb(CLASSES_ERB, people: [john, alice])
    assert_select "table.people"
    assert_select "tbody tr", count: 2
    assert_select "tbody tr:nth-child(1) td.name", text: "john"
    assert_select "tbody tr:nth-child(1) td.surname", text: "DOE"
    assert_select "tbody tr:nth-child(1) td.long", count: 0
    assert_select "tbody tr:nth-child(2) td.name", text: "alice"
    assert_select "tbody tr:nth-child(2) td.surname.long", text: "COOPER"
  end

  test "erb: spans" do
    render_erb(SPANS_ERB, people: [john])
    assert_select "thead tr", count: 2
    assert_select "thead tr:nth-child(1) th", count: 2
    assert_select "thead tr:nth-child(1) th[colspan='2'][scope='col']", count: 2
    assert_select "thead tr:nth-child(1) th:nth-child(1)", text: "personal data"
    assert_select "thead tr:nth-child(1) th:nth-child(2)", text: "contact data"
    assert_select "thead tr:nth-child(2) th", count: 4
    assert_select "thead tr:nth-child(2) th:nth-child(3)", text: "email"
    assert_select "tbody td", count: 4
    assert_select "tbody td:nth-child(3)", text: "john.doe@gmail.com"
    assert_select "tbody td:nth-child(4)", text: "123456789"
  end

  test "erb: explicit labels" do
    render_erb(LABELS_ERB, people: [john])
    assert_select "thead th:nth-child(1)", text: "First name"
    assert_select "thead th:nth-child(2)", text: "Last name"
  end

  test "erb: table, row and header options" do
    render_erb(OPTIONS_ERB, people: [john])
    assert_select "table#team[data-kind='people']"
    assert_select "tbody tr.row[title='John']"
    assert_select "thead th.head", text: "name"
    assert_select "tbody td[title='the name']", text: "John"
    assert_select "tbody td.head", count: 0
  end

  # Stands in for an ActiveModel class: `human_attribute_name` is all the helper calls.
  class Translated
    def self.human_attribute_name(name) = {name: "Full name"}.fetch(name, name.to_s.capitalize)
  end

  test "erb: model: gives headers from human_attribute_name, an explicit label wins" do
    source = <<~ERB
      <%= table_for(people, model: model) do |t| %>
        <% t.column :name %>
        <% t.column :surname, "Last name" %>
        <% t.column :email %>
      <% end %>
    ERB
    render_erb(source, people: [john], model: Translated)
    assert_select "thead th:nth-child(1)", text: "Full name"
    assert_select "thead th:nth-child(2)", text: "Last name"
    assert_select "thead th:nth-child(3)", text: "Email"
  end

  test "erb: model: is not an HTML attribute" do
    source = <<~ERB
      <%= table_for(people, model: model, class: "people") do |t| %>
        <% t.column :name %>
      <% end %>
    ERB
    html = render_erb(source, people: [john], model: Translated)
    assert_select "table.people"
    assert_no_match(/model=/, html)
  end

  test "erb: without model: headers are the column names, spans use their title" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <% t.span :personal do |s| %>
          <% s.column :name %>
        <% end %>
      <% end %>
    ERB
    render_erb(source, people: [john])
    assert_select "thead tr:nth-child(1) th", text: "personal"
    assert_select "thead tr:nth-child(2) th", text: "name"
  end

  test "erb: model: does not translate span titles" do
    source = <<~ERB
      <%= table_for(people, model: model) do |t| %>
        <% t.span :name do |s| %>
          <% s.column :surname %>
        <% end %>
      <% end %>
    ERB
    render_erb(source, people: [john], model: Translated)
    assert_select "thead tr:nth-child(1) th", text: "name"
  end

  # Just what `dom_id` calls: `to_key` and `model_name.param_key`.
  class Record
    ModelName = Struct.new(:param_key)

    def initialize(id, name) = (@id, @name = id, name)

    attr_reader :name

    def to_key = [@id]

    def model_name = ModelName.new("person")
  end

  test "erb: rows have no id by default" do
    render_erb(SIMPLE_ERB, people: [john])
    assert_select "tbody tr[id]", count: 0
  end

  test "erb: tr_id with dom_id" do
    source = <<~ERB
      <%= table_for(people, tr_id: ->(person) { dom_id(person) }) do |t| %>
        <% t.column :name %>
      <% end %>
    ERB
    render_erb(source, people: [Record.new(1, "John"), Record.new(2, "Alice")])
    assert_select "tbody tr#person_1 td", text: "John"
    assert_select "tbody tr#person_2 td", text: "Alice"
  end

  test "erb: an empty span raises ArgumentError (wrapped in Template::Error)" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <% t.span "empty" do |s| %><% end %>
      <% end %>
    ERB
    error = assert_raises(ActionView::Template::Error) { render_erb(source, people: [john]) }
    assert_kind_of ArgumentError, error.cause
  end

  test "erb: literal text in the DSL block raises" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        literal
        <% t.column :name %>
      <% end %>
    ERB
    error = assert_raises(ActionView::Template::Error) { render_erb(source, people: [john]) }
    assert_kind_of ArgumentError, error.cause
    assert_match(/literal/, error.cause.message)
  end

  test "erb: an HTML comment in the DSL block is dropped" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <!-- names
             and more -->
        <% t.column :name %>
      <% end %>
    ERB
    html = render_erb(source, people: [john])
    assert_select "tbody td", text: "John"
    assert_no_match(/<!--|names/, html)
  end

  test "erb: an HTML comment next to text still raises" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <!-- names --> literal
        <% t.column :name %>
      <% end %>
    ERB
    error = assert_raises(ActionView::Template::Error) { render_erb(source, people: [john]) }
    assert_kind_of ArgumentError, error.cause
    assert_match(/literal/, error.cause.message)
  end

  test "erb: whitespace between DSL lines does not leak" do
    html = render_erb(SIMPLE_ERB, people: [john])
    assert_match(/\A<table>.*<\/table>\s*\z/m, html)
  end

  test "erb: a column block's ERB output lands inside its td" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <% t.column(:name) do |p| %><b><%= p.name %></b><% end %>
      <% end %>
    ERB
    html = render_erb(source, people: [john])
    assert_select "tbody td > b", text: "John"
    assert_no_match(/<b>.*<table>/m, html)
  end

  test "erb: a column block whose loop prints nothing renders an empty cell" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <% t.column(:name) do |p| %><% p.tags.each do |tag| %><%= tag %><% end %><% end %>
      <% end %>
    ERB
    tagged = Struct.new(:tags).new([])
    render_erb(source, people: [tagged])
    assert_select "tbody td:empty", count: 1
  end

  test "erb: a column block that writes output renders it" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <% t.column(:name) do |p| %><% p.tags.each do |tag| %><%= tag %>;<% end %><% end %>
      <% end %>
    ERB
    tagged = Struct.new(:tags).new(%w[a b])
    render_erb(source, people: [tagged])
    assert_select "tbody td", text: "a;b;"
  end

  test "erb: the column block receives only the record" do
    source = <<~ERB
      <%= table_for(people) do |t| %>
        <% t.column(:surname) do |*args| %><%= args.size %>:<%= args.first.surname %><% end %>
      <% end %>
    ERB
    render_erb(source, people: [john])
    assert_select "tbody td", text: "1:Doe"
  end

  test "haml: simplest example" do
    render_haml(SIMPLE_HAML, people: [john])
    assert_select "thead th", count: 2
    assert_select "thead th:nth-child(1)", text: "name"
    assert_select "tbody tr:nth-child(1) td:nth-child(2)", text: "Doe"
  end

  test "haml: classes and procs" do
    render_haml(CLASSES_HAML, people: [john, alice])
    assert_select "table.people"
    assert_select "tbody tr:nth-child(1) td.name", text: "john"
    assert_select "tbody tr:nth-child(2) td.surname.long", text: "COOPER"
  end

  test "haml: spans" do
    render_haml(SPANS_HAML, people: [john])
    assert_select "thead tr:nth-child(1) th[colspan='2'][scope='col']", count: 2
    assert_select "thead tr:nth-child(2) th", count: 4
    assert_select "tbody td", count: 4
  end

  test "haml: nothing leaks outside the table" do
    html = render_haml(SIMPLE_HAML, people: [john])
    assert_match(/\A<table>.*<\/table>\s*\z/m, html)
  end

  test "erb: a column block that writes output still fills the cell" do
    render_erb(<<~ERB, people: [john])
      <%= table_for(people) do |t| %>
        <% t.column(:name) do |p| %><b><%= p.name %></b><% end %>
      <% end %>
    ERB
    assert_select "tbody td b", text: "John"
  end
end
