require "active_support/core_ext/array/extract_options"

module EasyTable
  # A leaf. `block` is opaque here; only the renderer calls it.
  Column = Data.define(:name, :label, :attrs, :header_attrs, :block)

  # Never empty: `Definition#span` rejects a span without children.
  Span = Data.define(:name, :label, :attrs, :children)

  # The object the user's block receives as `t` / `s`. It is the only mutable
  # thing in the spec and never escapes `build`; callers get frozen nodes.
  class Definition
    HEADER_PREFIX = "header_".freeze

    def self.build(&block)
      definition = new
      block&.call(definition)
      definition.nodes
    end

    def initialize
      @nodes = []
    end

    def nodes
      @nodes.dup.freeze
    end

    def column(name, label_or_opts = nil, opts = {}, &block)
      raise ArgumentError, "column name #{name.inspect} must be a Symbol or String" unless name.is_a?(Symbol) || name.is_a?(String)
      if label_or_opts.is_a?(Hash) && label_or_opts.extractable_options?
        label = nil
        opts = label_or_opts
      else
        label = label_or_opts
      end
      raise ArgumentError, "column #{name.inspect} options #{opts.inspect} must be a Hash" unless opts.is_a?(Hash)
      reject_proc_label(label, "column #{name.inspect}")
      header_attrs = opts.select { |k, _v| k.to_s.start_with?(HEADER_PREFIX) }
      reject_procs(header_attrs, "header option")
      attrs = opts.except(*header_attrs.keys)
      @nodes << Column.new(
        name: name,
        label: label,
        attrs: attrs.freeze,
        header_attrs: header_attrs.transform_keys { |k| k.to_s.delete_prefix(HEADER_PREFIX) }.freeze,
        block: block
      )
      nil
    end

    def span(*args, &block)
      attrs = args.last.is_a?(Hash) ? args.pop : {}
      name, label, *extra = *args
      raise ArgumentError, "span takes a name, a label and options; unexpected #{extra.map(&:inspect).join(", ")}" unless extra.empty?
      raise ArgumentError, "span name #{name.inspect} must be nil, a Symbol or a String" unless name.nil? || name.is_a?(Symbol) || name.is_a?(String)
      reject_proc_label(label, "span #{name.inspect}")
      children = self.class.build(&block)
      raise ArgumentError, "span #{name.inspect} has no columns or spans" if children.empty?
      reject_procs(attrs, "span option")
      @nodes << Span.new(name: name, label: label, attrs: attrs.dup.freeze, children: children)
      nil
    end

    private

    def reject_proc_label(label, owner)
      raise ArgumentError, "#{owner} label is a proc; a label is text" if label.is_a?(Proc)
    end

    # A header has no record to call a proc with.
    def reject_procs(attrs, kind)
      attrs.each do |key, value|
        raise ArgumentError, "#{kind} #{key.inspect} is a proc; procs work on td and tr_ options only" if value.is_a?(Proc)
      end
    end
  end
end
