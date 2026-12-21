require "test_helper"

class TableHelperTest < ActionView::TestCase
  Person = Struct.new(:id, :name, :surname, :email, :phone)

  def render_simple_table
    concat(table_for(%w[foo bar buzz], class: "easy", tr_class: "fun",
      tr_foo: ->(e) { e.length > 3 }) do |t|
             t.column :downcase
             t.column(:upcase) { |e| e.upcase }
           end)
  end

  def render_complex_table
    collection = [
      Person.new(1, "John", "Doe", "jdoe@gmail.com", "500600700"),
      Person.new(2, "Barack", "Obama", "bobama@polskieobozy.com", "501601701")
    ]
    concat(table_for(collection) do |t|
      t.span(:names) do |s|
        s.column :name, class: "name", header_class: "name_head"
        s.column(:surname) { |person| content_tag(:span, person.surname.capitalize) }
      end
      t.span(:contact_data) do |s|
        s.column :email, class: ->(person) { ["foo", "bar", person.email =~ /gmail/ && "gmail"].compact }
        s.column :phone
      end
    end)
  end

  def render_nested_spans_table
    concat(
      table_for([]) do |t|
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
        t.column :col7, header_rowspan: 3
      end
    )
  end

  test "a column options hash shared by two columns keeps its header_ keys" do
    shared = {class: "c", header_class: "h"}
    concat(table_for(%w[foo]) do |t|
      t.column :downcase, shared
      t.column :upcase, shared
    end)
    assert_select "thead th.h", 2
    assert_equal({class: "c", header_class: "h"}, shared)
  end

  test "a column named after a private method raises NoMethodError" do
    record = Class.new {
      def self.name = "Secretive"

      private

      def secret = "hidden"
    }.new
    assert_raises(NoMethodError) do
      table_for([record]) { |t| t.column :secret }
    end
  end

  test "model: that does not respond to human_attribute_name raises ArgumentError naming it" do
    error = assert_raises(ArgumentError) do
      table_for(%w[foo], model: String) { |t| t.column :downcase }
    end
    assert_includes error.message, "String"
    assert_includes error.message, "human_attribute_name"
  end

  test "a nil model: raises too" do
    assert_raises(ArgumentError) { table_for(%w[foo], model: nil) { |t| t.column :downcase } }
  end

  test "a table has 'easy' class" do
    render_simple_table
    assert_select "table.easy"
  end

  test "a table has 3 rows" do
    render_simple_table
    rows = css_select "table tbody tr"
    assert_equal 3, rows.size
  end

  test "a table has rows with 'fun' class" do
    render_simple_table
    rows = css_select "table tbody tr.fun"
    assert_equal 3, rows.size
  end

  test "a table has 2 columns" do
    render_simple_table
    cols = css_select "table tbody tr:first-child td"
    assert_equal 2, cols.size
  end

  test "a table has proper headers" do
    render_simple_table
    headers = css_select "table thead tr th"
    assert_equal "<th>downcase</th>", headers[0].to_s.strip
    assert_equal "<th>upcase</th>", headers[1].to_s
  end

  test "a complex table has rows without id attributes" do
    render_complex_table
    assert_select "table tbody tr[id]", count: 0
  end

  test "a complex table has 2 th-s in thead's first row'" do
    render_complex_table
    row = css_select "table thead tr:first-child th"
    assert_equal 2, row.size
  end

  test "a complex table has 4 th-s in thead's second row'" do
    render_complex_table
    row = css_select "table thead tr:nth-child(2) th"
    assert_equal 4, row.size
  end

  test "a complex table has proper body content" do
    render_complex_table
    assert_select "table tbody tr:first-child td:first-child", count: 1, text: "John"
    assert_select "table tbody tr:first-child td:nth-child(2) span", count: 1, text: "Doe"
  end

  test "a complex table has proper td class in name column" do
    render_complex_table
    td = css_select("table tbody tr:first-child td:first-child").first
    assert_equal "name", td.attributes["class"].value
  end

  test "a complex table has proper th class in name column" do
    render_complex_table
    td = css_select("table thead tr:nth-child(2) th:first-child").first
    assert_equal "name_head", td.attributes["class"].value
  end

  test "a complex table has proper td class in first row in email column" do
    render_complex_table
    td = css_select("table tbody tr:nth-child(1) td:nth-child(3)").first
    assert_equal "foo bar gmail", td.attributes["class"].value
  end

  test "a complex table has proper td class in second row in email column" do
    render_complex_table
    td = css_select("table tbody tr:nth-child(2) td:nth-child(3)").first
    assert_equal "foo bar", td.attributes["class"].value
  end

  test "a table with nested spans has 3 rows in thead" do
    render_nested_spans_table
    assert_select "table thead tr", 3
  end

  test "a table with nested spans has rowspan=3 in last th of first tr" do
    render_nested_spans_table
    th = css_select("table thead tr:first-child th:last-child").first
    assert_equal "3", th.attributes["rowspan"].value
  end

  test "a table with nested spans has 11 th elements in thead" do
    render_nested_spans_table
    assert_select "table thead th", count: 11
  end

  test "a column block returning a String renders it" do
    concat(table_for([Person.new(1)]) { |t| t.column(:id) { |p| (p.id + 1).to_s } })
    assert_select "tbody td", text: "2"
  end

  test "a column block returning a non-String and writing nothing renders an empty cell (as Rails capture)" do
    [1, Date.new(2024, 1, 2), 1..2, Person.new(1), false, true, nil, [], [1], {a: 1}].each do |value|
      html = table_for([Person.new(1)]) { |t| t.column(:id) { |_p| value } }
      assert_includes html, "<td></td>", "for #{value.inspect}"
    end
  end

  test "a column block that writes output ignores its return value" do
    concat(table_for([Person.new(1)]) { |t| t.column(:id) { |_p| concat("written") && 99 } })
    assert_select "tbody td", text: "written"
  end

  class Model
    def self.human_attribute_name(name) = "Human #{name}"
  end

  test "string option keys behave like symbol keys" do
    concat(table_for([Person.new(1, "John")], "model" => Model, "data-x" => "y", "tr_class" => "row") do |t|
      t.column :name
    end)
    assert_select "table[data-x='y']"
    assert_select "table[model]", count: 0
    assert_select "thead th", text: "Human name"
    assert_select "tbody tr.row"
  end

  test "table_for options that are not a Hash raise ArgumentError naming them" do
    ["x", 1, [:a]].each do |options|
      error = assert_raises(ArgumentError) { table_for([Person.new(1)], options) { |t| t.column :id } }
      assert_includes error.message, options.inspect
    end
  end

  test "table_for collection that does not respond to each raises ArgumentError naming it" do
    [nil, 1, Object].each do |collection|
      error = assert_raises(ArgumentError) { table_for(collection) { |t| t.column :id } }
      assert_includes error.message, collection.inspect
    end
  end

  class EachOnly
    def each(&block) = [1, 2].each(&block)
  end

  test "table_for accepts any collection that responds to each" do
    [Set[1, 2], {1 => 2}.each, EachOnly.new].each do |collection|
      assert_includes table_for(collection) { |t| t.column(:to_s) }, "<td>"
    end
  end

  test "a proc in a table option other than tr_ raises ArgumentError naming the key" do
    error = assert_raises(ArgumentError) { table_for([Person.new(1)], class: ->(r) { r }) { |t| t.column :id } }
    assert_includes error.message, ":class"
    error = assert_raises(ArgumentError) { table_for([Person.new(1)], "data-x" => proc {}) { |t| t.column :id } }
    assert_includes error.message, ":\"data-x\""
    assert_includes table_for([Person.new(1)], tr_class: ->(_r) { "r" }) { |t| t.column :id }, 'class="r"'
  end

  test "table_for without a block or without columns raises ArgumentError" do
    [[Person.new(1)], []].each do |collection|
      error = assert_raises(ArgumentError) { table_for(collection) }
      assert_includes error.message, "at least one column"
      assert_raises(ArgumentError) { table_for(collection) { |t| } }
    end
  end
end
