require "active_support/core_ext/object/blank"
require "active_support/core_ext/string/inflections"

module EasyTable
  # Pure functions from spec nodes and records to plain values. No view, no I18n:
  # label lookup comes in as a callable taking a node name.
  module Layout
    Header = Data.define(:label, :attrs)

    TR_PREFIX = "tr_".freeze

    module_function

    # => [table_attrs, row_attrs]; row attrs have the `tr_` prefix stripped.
    def split_options(options)
      row, table = options.partition { |k, _v| k.to_s.start_with?(TR_PREFIX) }.map(&:to_h)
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

    # One row per depth, left to right. No automatic rowspan.
    def header_rows(nodes, label:)
      levels = Enumerator.produce(nodes) { |level| level.flat_map { |node| children(node) } }
      levels.take_while(&:any?).map { |level| level.map { |node| header(node, label) } }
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

    def header(node, label)
      case node
      when Column
        Header.new(label: node.label || label.call(node.name), attrs: node.header_attrs)
      when Span
        text = node.name.nil? ? nil : node.label || label.call(node.name)
        Header.new(label: text, attrs: node.attrs.merge(colspan: leaves(node.children).size, scope: "col"))
      end
    end
    private_class_method :header

    def eval_procs(attrs, record)
      attrs.transform_values { |v| v.is_a?(Proc) ? v.call(record) : v }
    end
    private_class_method :eval_procs
  end
end
