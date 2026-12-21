module EasyTable
  # The edge: turns layout values into tags through the view context. Column
  # blocks run here, inside `capture`, because they may write to the view buffer.
  class Renderer
    def initialize(view, nodes, collection, options)
      @view = view
      @nodes = nodes
      @collection = collection
      @options = options
    end

    def render
      table_attrs, row_attrs = Layout.split_options(@options)
      columns = Layout.leaves(@nodes)
      @view.content_tag(:table, table_attrs) do
        @view.safe_join([thead, tbody(columns, row_attrs)])
      end
    end

    private

    def thead
      rows = Layout.header_rows(@nodes, label: method(:label))
      @view.content_tag(:thead) do
        @view.safe_join(rows.map { |row|
          @view.content_tag(:tr) { @view.safe_join(row.map { |h| @view.content_tag(:th, h.label, h.attrs) }) }
        })
      end
    end

    def tbody(columns, row_attrs)
      @view.content_tag(:tbody) do
        @view.safe_join(@collection.map { |record|
          @view.content_tag(:tr, Layout.row_attrs(record, row_attrs)) do
            @view.safe_join(columns.map { |column| td(column, record) })
          end
        })
      end
    end

    def td(column, record)
      content = if column.block
        returned = nil
        captured = @view.capture { returned = column.block.call(record) }
        captured.presence || returned_text(returned)
      else
        record.public_send(column.name).to_s
      end
      @view.content_tag(:td, content, Layout.cell_attrs(column, record))
    end

    # `capture` drops a non-String return value; use it when nothing was written.
    # nil, booleans and collections (an ERB loop returns its array) are not content.
    def returned_text(value)
      (value.nil? || value == true || value == false || value.is_a?(Enumerable)) ? "" : value.to_s
    end

    def label(name)
      @options.key?(Layout::MODEL_KEY) ? @options[Layout::MODEL_KEY].human_attribute_name(name) : name.to_s
    end
  end
end
