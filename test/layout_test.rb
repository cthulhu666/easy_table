require "test_helper"

class LayoutTest < ActiveSupport::TestCase
  Plain = Struct.new(:name)
  Named = Class.new {
    def self.model_name = "Widget"

    def to_param = "7"
  }

  def nodes(&block) = EasyTable::Definition.build(&block)

  def label = ->(name) { name.to_s.upcase }

  def nested
    nodes do |t|
      t.span :span1 do |s1|
        s1.span :span2 do |s2|
          s2.column :col1
          s2.column :col2
        end
        s1.span :span3 do |s3|
          s3.column :col3
          s3.column :col4
        end
      end
      t.span :span4 do |s4|
        s4.column :col5
        s4.column :col6
      end
      t.column :col7
    end
  end

  test "leaves are the columns in order" do
    assert_equal %i[col1 col2 col3 col4 col5 col6 col7], EasyTable::Layout.leaves(nested).map(&:name)
  end

  test "header rows: one row per depth, colspan counts leaves under a span" do
    rows = EasyTable::Layout.header_rows(nested, label: label)
    assert_equal [
      %w[SPAN1 SPAN4 COL7],
      %w[SPAN2 SPAN3 COL5 COL6],
      %w[COL1 COL2 COL3 COL4]
    ], rows.map { |row| row.map(&:label) }
    assert_equal [4, 2, nil], rows[0].map { |h| h.attrs[:colspan] }
    assert_equal [2, 2, nil, nil], rows[1].map { |h| h.attrs[:colspan] }
    assert_equal "col", rows[0][0].attrs[:scope]
  end

  test "header label: explicit label wins, nameless span has none" do
    n = nodes do |t|
      t.column :a, "Given"
      t.span("x", "Span label", class: "k") { |s| s.column :b }
      t.span { |s| s.column :c }
    end
    headers = EasyTable::Layout.header_rows(n, label: label).first
    assert_equal ["Given", "Span label", nil], headers.map(&:label)
    assert_equal({class: "k", colspan: 1, scope: "col"}, headers[1].attrs)
  end

  test "header_ keys are split off the cell attrs, prefix stripped" do
    column = nodes { |t| t.column :a, class: "c", header_class: "h", header_rowspan: 2 }.first
    assert_equal({class: "c"}, column.attrs)
    assert_equal({"class" => "h", "rowspan" => 2}, column.header_attrs)
    header = EasyTable::Layout.header_rows([column], label: label).first.first
    assert_equal({"class" => "h", "rowspan" => 2}, header.attrs)
  end

  test "split_options separates tr_ options and strips the prefix" do
    table, row = EasyTable::Layout.split_options(class: "easy", tr_class: "fun", tr_foo: 1)
    assert_equal({class: "easy"}, table)
    assert_equal({"class" => "fun", "foo" => 1}, row)
  end

  test "row attrs: no id unless the caller passes one" do
    assert_equal({}, EasyTable::Layout.row_attrs(CharPerson.new(3), {}))
    assert_equal({}, EasyTable::Layout.row_attrs(Named.new, {}))
  end

  test "row attrs evaluate procs on the record" do
    attrs = EasyTable::Layout.row_attrs(CharPerson.new(3, "Al"), {class: ->(r) { r.name.downcase }, x: "y"})
    assert_equal({class: "al", x: "y"}, attrs)
  end

  test "row attrs: tr_id is a value or a proc" do
    _, row = EasyTable::Layout.split_options(tr_id: ->(r) { "p-#{r.id}" })
    assert_equal({"id" => "p-3"}, EasyTable::Layout.row_attrs(CharPerson.new(3), row))
    _, row = EasyTable::Layout.split_options(tr_id: "fixed")
    assert_equal({"id" => "fixed"}, EasyTable::Layout.row_attrs(CharPerson.new(3), row))
  end

  test "cell attrs evaluate procs on the record and leave the column alone" do
    column = nodes { |t| t.column :a, class: ->(r) { r.name }, data: "d" }.first
    assert_equal({class: "Al", data: "d"}, EasyTable::Layout.cell_attrs(column, Plain.new("Al")))
    assert_kind_of Proc, column.attrs[:class]
  end
end
