require "active_support/core_ext/object/blank"
require "active_support/core_ext/string/inflections"

module EasyTable
  # Pure functions from spec nodes and records to plain values. No view, no I18n:
  # the column label lookup comes in as a callable taking a column name.
  module Layout
    Header = Data.define(:label, :attrs)

    TR_PREFIX = "tr_".freeze
    MODEL_KEY = :model
    ROWSPAN = "rowspan".freeze

    module_function

    # => [table_attrs, row_attrs]; row attrs have the `tr_` prefix stripped.
    # `model:` is for the renderer, not an HTML attribute.
    def split_options(options)
      row, table = options.except(MODEL_KEY).partition { |k, _v| k.to_s.start_with?(TR_PREFIX) }.map(&:to_h)
      [table, row.transform_keys { |k| k.to_s.delete_prefix(TR_PREFIX) }]
    end

    def leaves(nodes)
      nodes.flat_map do |node|
        case node
        when Column then [node]
        when Span then leaves(node.children)
        end
      end
    end

    # One row per depth, left to right. A column above the last row gets a
    # `rowspan` down to it, so every column header ends on the last row. A
    # `header_rowspan` on the column wins.
    def header_rows(nodes, label:)
      levels = Enumerator.produce(nodes) { |level| level.flat_map { |node| children(node) } }.take_while(&:any?)
      levels.each_with_index.map do |level, depth|
        level.map { |node| header(node, label, levels.size - depth) }
      end
    end

    def row_attrs(record, attrs)
      eval_procs(attrs, record)
    end

    def cell_attrs(column, record)
      eval_procs(column.attrs, record)
    end

    def children(node)
      case node
      when Column then []
      when Span then node.children
      end
    end
    private_class_method :children

    def header(node, label, rows_left)
      case node
      when Column
        attrs = node.header_attrs
        attrs = attrs.merge(ROWSPAN => rows_left) if rows_left > 1 && !attrs.key?(ROWSPAN)
        Header.new(label: node.label || label.call(node.name), attrs: attrs)
      when Span
        text = node.label || node.name&.to_s
        scope = node.attrs.find { |k, _v| k.to_s == "scope" }&.last || "col"
        attrs = node.attrs.reject { |k, _v| %w[colspan scope].include?(k.to_s) }
        Header.new(label: text, attrs: attrs.merge(colspan: leaves(node.children).size, scope: scope))
      end
    end
    private_class_method :header

    def eval_procs(attrs, record)
      attrs.transform_values { |v| v.is_a?(Proc) ? v.call(record) : v }
    end
    private_class_method :eval_procs
  end
end
