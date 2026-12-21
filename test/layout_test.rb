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
    assert_equal([
      %w[span1 span4 COL7],
      %w[span2 span3 COL5 COL6],
      %w[COL1 COL2 COL3 COL4]
    ], rows.map { |row| row.map(&:label) })
    assert_equal([4, 2, nil], rows[0].map { |h| h.attrs[:colspan] })
    assert_equal([2, 2, nil, nil], rows[1].map { |h| h.attrs[:colspan] })
    assert_equal "col", rows[0][0].attrs[:scope]
  end

  # Lays the header cells out as a browser would; => the grid of labels, nil where
  # nothing covers a slot. Raises on an overlap.
  def header_grid(rows)
    grid = {}
    rows.each_with_index do |row, r|
      c = 0
      row.each do |h|
        c += 1 while grid.key?([r, c])
        rowspan = (h.attrs["rowspan"] || h.attrs[:rowspan] || 1).to_i
        colspan = (h.attrs[:colspan] || 1).to_i
        rowspan.times do |dr|
          colspan.times do |dc|
            raise "overlap at #{[r + dr, c + dc]}" if grid.key?([r + dr, c + dc])
            grid[[r + dr, c + dc]] = h.label
          end
        end
        c += colspan
      end
    end
    width = grid.keys.map(&:last).max + 1
    Array.new(rows.size) { |r| Array.new(width) { |c| grid[[r, c]] } }
  end

  def rowspans(rows) = rows.map { |row| row.map { |h| h.attrs["rowspan"] } }

  test "rowspan: a flat table has none" do
    n = nodes do |t|
      t.column :a
      t.column :b
    end
    assert_equal [[nil, nil]], rowspans(EasyTable::Layout.header_rows(n, label: label))
  end

  test "rowspan: a column beside a span reaches the last header row" do
    n = nodes do |t|
      t.column :a
      t.span(:s) { |s| s.column :b }
    end
    rows = EasyTable::Layout.header_rows(n, label: label)
    assert_equal [[2, nil], [nil]], rowspans(rows)
    assert_equal [["A", "s"], ["A", "B"]], header_grid(rows)
  end

  test "rowspan: nested spans, three levels" do
    rows = EasyTable::Layout.header_rows(nested, label: label)
    assert_equal [[nil, nil, 3], [nil, nil, 2, 2], [nil, nil, nil, nil]], rowspans(rows)
    assert_equal [
      %w[span1 span1 span1 span1 span4 span4 COL7],
      %w[span2 span2 span3 span3 COL5 COL6 COL7],
      %w[COL1 COL2 COL3 COL4 COL5 COL6 COL7]
    ], header_grid(rows)
  end

  test "rowspan: uneven spans, the shallow span's columns stretch down" do
    n = nodes do |t|
      t.span(:shallow) { |s| s.column :a }
      t.span(:deep) do |s|
        s.span(:inner) { |i| i.column :b }
        s.column :c
      end
    end
    rows = EasyTable::Layout.header_rows(n, label: label)
    assert_equal [[nil, nil], [2, nil, 2], [nil]], rowspans(rows)
    assert_equal [
      %w[shallow deep deep],
      %w[A inner C],
      %w[A B C]
    ], header_grid(rows)
  end

  test "rowspan: an explicit header_rowspan wins" do
    n = nodes do |t|
      t.column :a, header_rowspan: 1
      t.column :b, header_class: "h", header_rowspan: 5
      t.span(:s) { |s| s.column :c }
    end
    row = EasyTable::Layout.header_rows(n, label: label).first
    assert_equal([1, 5, nil], row.map { |h| h.attrs["rowspan"] })
    assert_equal "h", row[1].attrs["class"]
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

  test "header label: explicit label wins over the lookup, which gets the column name" do
    n = nodes do |t|
      t.column :a, "Given"
      t.column :b
    end
    assert_equal ["Given", "B"], EasyTable::Layout.header_rows(n, label: label).first.map(&:label)
  end

  test "header label: a span title is used as is, never looked up" do
    n = nodes do |t|
      t.span(:title) { |s| s.column :a }
      t.span("Plain", "Given") { |s| s.column :b }
      t.span(nil) { |s| s.column :c }
    end
    assert_equal ["title", "Given", nil], EasyTable::Layout.header_rows(n, label: label).first.map(&:label)
  end

  test "header label: the lookup is any callable, e.g. a model's human_attribute_name" do
    model = Class.new {
      def self.human_attribute_name(name) = {name: "Full name"}.fetch(name)
    }
    n = nodes { |t| t.column :name }
    header = EasyTable::Layout.header_rows(n, label: model.method(:human_attribute_name)).first.first
    assert_equal "Full name", header.label
  end

  test "split_options drops model: from the table attrs" do
    table, row = EasyTable::Layout.split_options(class: "easy", model: Object, tr_class: "fun")
    assert_equal({class: "easy"}, table)
    assert_equal({"class" => "fun"}, row)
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

  test "span header: scope defaults to col and the user's scope wins" do
    header = ->(opts) { EasyTable::Layout.header_rows(nodes { |t| t.span(:s, opts) { |s| s.column :a } }, label: label).first.first }
    assert_equal "col", header.call({}).attrs[:scope]
    assert_equal "colgroup", header.call(scope: "colgroup").attrs[:scope]
    assert_equal "colgroup", header.call("scope" => "colgroup").attrs.values_at(:scope, "scope").compact.first
  end

  test "span header: colspan is computed, not overridable" do
    rows = EasyTable::Layout.header_rows(nodes { |t| t.span(:s, colspan: 9) { |s| s.column :a } }, label: label)
    assert_equal({colspan: 1, scope: "col"}, rows.first.first.attrs)
  end
end
