module EasyTable
  module ActionViewExtensions
    module TableHelper
      def table_for(collection, options = {}, &block)
        nodes = EasyTable::Definition.build(&block)
        EasyTable::Renderer.new(self, nodes, collection, options).render
      end
    end
  end
end

ActiveSupport.on_load(:action_view) { include EasyTable::ActionViewExtensions::TableHelper }
