module EasyTable
  module ActionViewExtensions
    module TableHelper
      HTML_COMMENT = /<!--.*?-->/m

      def table_for(collection, options = {}, &block)
        raise ArgumentError, "table_for options #{options.inspect} must be a Hash" unless options.is_a?(Hash)
        raise ArgumentError, "table_for collection #{collection.inspect} must respond to each" unless collection.respond_to?(:each)
        options = options.symbolize_keys
        options.each do |key, value|
          next unless value.is_a?(Proc) && !key.to_s.start_with?(EasyTable::Layout::TR_PREFIX)
          raise ArgumentError, "table option #{key.inspect} is a proc; procs work on td and tr_ options only"
        end
        if options.key?(:model) && !options[:model].respond_to?(:human_attribute_name)
          raise ArgumentError, "model: #{options[:model].inspect} does not respond to human_attribute_name"
        end
        nodes = nil
        # The DSL block runs inside `capture` so template text in it cannot reach
        # the page. Whitespace and HTML comments are expected there (and dropped);
        # any other text is a mistake.
        stray = capture do
          nodes = EasyTable::Definition.build(&block)
          nil
        end.to_s.gsub(HTML_COMMENT, "")
        raise ArgumentError, "text in table_for block outside a column: #{stray.strip.inspect}" if stray.present?
        raise ArgumentError, "table_for needs at least one column" if nodes.empty?
        EasyTable::Renderer.new(self, nodes, collection, options).render
      end
    end
  end
end

ActiveSupport.on_load(:action_view) { include EasyTable::ActionViewExtensions::TableHelper }
