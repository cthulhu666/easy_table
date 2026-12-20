module EasyTable
  module ActionViewExtensions
    module TableHelper
      def table_for(collection, options = {}, &block)
        t = EasyTable::TableBuilder.new(collection, self, options)
        block.yield(t) if block_given?
        t.build
      end
    end
  end
end

ActiveSupport.on_load(:action_view) { include EasyTable::ActionViewExtensions::TableHelper }
