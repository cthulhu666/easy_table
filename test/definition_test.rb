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
    block = proc { |r| }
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

  test "a proc in a header_ option raises ArgumentError naming the key" do
    error = assert_raises(ArgumentError) { build { |t| t.column :a, header_class: ->(r) { r } } }
    assert_includes error.message, "header_class"
    error = assert_raises(ArgumentError) { build { |t| t.column :a, "L", header_title: proc {} } }
    assert_includes error.message, "header_title"
  end

  test "a proc in a span option raises ArgumentError naming the key" do
    error = assert_raises(ArgumentError) { build { |t| t.span(:s, class: ->(r) { r }) { |s| s.column :a } } }
    assert_includes error.message, ":class"
  end

  test "a proc in a column option is allowed" do
    assert_equal 1, build { |t| t.column :a, class: ->(r) { r } }.size
  end

  test "a span with more than a name and a label raises ArgumentError naming the extras" do
    error = assert_raises(ArgumentError) { build { |t| t.span(:a, "L", "extra", :more, class: "c") { |s| s.column :b } } }
    assert_includes error.message, "extra"
    assert_includes error.message, ":more"
  end

  test "a column whose options are not a Hash raises ArgumentError naming them" do
    ["x", 1, [:a]].each do |opts|
      error = assert_raises(ArgumentError) { build { |t| t.column :a, "Label", opts } }
      assert_includes error.message, opts.inspect
    end
  end

  test "column and span return nil, not the builder's node list" do
    results = []
    build do |t|
      results << t.column(:a)
      results << t.span(:s) { |s| results << s.column(:b) }
    end
    assert_equal [nil, nil, nil], results
  end

  test "a proc as a column or span label raises ArgumentError" do
    assert_raises(ArgumentError) { build { |t| t.column :a, ->(r) { r } } }
    assert_raises(ArgumentError) { build { |t| t.column :a, proc {}, class: "c" } }
    assert_raises(ArgumentError) { build { |t| t.span(:s, -> {}) { |s| s.column :a } } }
  end

  test "a span name that is not nil, a Symbol or a String raises ArgumentError naming it" do
    [1, [:a], Object].each do |name|
      error = assert_raises(ArgumentError) { build { |t| t.span(name) { |s| s.column :a } } }
      assert_includes error.message, name.inspect
    end
    assert_equal 3, build { |t|
      t.span(nil) { |s| s.column :a }
      t.span(:a) { |s| s.column :a }
      t.span("a") { |s| s.column :a }
    }.size
  end

  test "a column name that is not a Symbol or String raises ArgumentError naming it" do
    [nil, 1, [:a]].each do |name|
      error = assert_raises(ArgumentError) { build { |t| t.column name } }
      assert_includes error.message, name.inspect
    end
    assert_equal 2, build { |t|
      t.column :a
      t.column "b"
    }.size
  end
end
