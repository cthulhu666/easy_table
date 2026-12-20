require 'bundler/setup'

require 'minitest/autorun'

require 'action_controller'
require 'action_view'
require 'action_view/test_case'

$LOAD_PATH.unshift File.expand_path('../../lib', __FILE__)
require 'easy_table'

I18n.default_locale = :en

class ActionView::TestCase
  include EasyTable::ActionViewExtensions::TableHelper
end

# Top-level, so row ids are stable (`charperson-<id>`).
CharPerson = Struct.new(:id, :name, :surname, :email, :phone)
