require "test_helper"

class DefinitionTest < ActiveSupport::TestCase
  def build(&block) = EasyTable::Definition.build(&block)

  test "column(name, label, opts)" do
    column = build { |t| t.column :a, "Label", class: "c" }.first
    assert_equal [:a, "Label", {class: "c"}], [column.name, column.label, column.attrs]
  end

  test "column(name, opts) has no label" do
    column = build { |t| t.column :a, class: "c" }.first
    assert_nil column.label
    assert_equal({class: "c"}, column.attrs)
  end

  test "column keeps its block" do
    block = proc { |r, c| }
    assert_same block, build { |t| t.column :a, &block }.first.block
  end

  test "a hash shared by two columns is not changed" do
    shared = {class: "c", header_class: "h"}
    columns = build { |t|
      t.column :a, shared
      t.column :b, shared
    }
    assert_equal [{"class" => "h"}] * 2, columns.map(&:header_attrs)
    assert_equal({class: "c", header_class: "h"}, shared)
  end

  test "span(name, label, opts) and span(opts)" do
    named, anonymous = build { |t|
      t.span(:n, "L", class: "k") { |s| s.column :a }
      t.span(class: "k") { |s| s.column :a }
    }
    assert_equal [:n, "L", {class: "k"}], [named.name, named.label, named.attrs]
    assert_nil anonymous.name
    assert_equal({class: "k"}, anonymous.attrs)
  end

  test "results are frozen" do
    nodes = build { |t| t.span(:s) { |s| s.column :a } }
    assert_predicate nodes, :frozen?
    assert_predicate nodes.first.children, :frozen?
  end

  test "a span without columns or without a block raises ArgumentError naming it" do
    error = assert_raises(ArgumentError) { build { |t| t.span(:empty) { |s| } } }
    assert_includes error.message, ":empty"
    error = assert_raises(ArgumentError) { build { |t| t.span(:nobody) } }
    assert_includes error.message, ":nobody"
  end
end
