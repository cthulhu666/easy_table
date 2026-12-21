require "test_helper"

class OnLoadTest < ActiveSupport::TestCase
  test "the on_load hook adds table_for to views" do
    assert_includes ActionView::Base.ancestors, EasyTable::ActionViewExtensions::TableHelper
  end
end
