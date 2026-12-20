require "test_helper"

class SpanDslTest < ActionView::TestCase
  setup do
    @people = [CharPerson.new(1, "John", "Doe", "jdoe@example.com", "123456789")]
  end

  def span_header
    css_select("thead tr:first-child th").first
  end

  test "span(title, opts)" do
    concat(table_for(@people) { |t| t.span("title", class: "klazz") { |s| s.column :name } })
    assert_equal "title", span_header.text
    assert_equal "klazz", span_header["class"]
    assert_equal "1", span_header["colspan"]
  end

  test "span(title, label, opts)" do
    concat(table_for(@people) { |t| t.span("title", "label", class: "klazz") { |s| s.column :name } })
    assert_equal "label", span_header.text
    assert_equal "klazz", span_header["class"]
    assert_equal "1", span_header["colspan"]
  end

  test "span(opts) has an empty header" do
    concat(table_for(@people) { |t| t.span(class: "klazz") { |s| s.column :name } })
    assert_equal "", span_header.text
    assert_equal "klazz", span_header["class"]
    assert_equal "1", span_header["colspan"]
  end

  test "span with only a block has an empty header" do
    concat(table_for(@people) { |t| t.span { |s| s.column :name } })
    assert_equal "", span_header.text
    assert_nil span_header["class"]
    assert_equal "1", span_header["colspan"]
  end

  test "span without columns raises ArgumentError naming the span" do
    [@people, []].each do |collection|
      error = assert_raises(ArgumentError) do
        table_for(collection) { |t| t.span(:empty) { |s| } }
      end
      assert_includes error.message, ":empty"
    end
  end
end
