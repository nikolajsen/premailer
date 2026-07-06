# frozen_string_literal: true
# Helpers for the inline-class attribute, shared by all adapters.

module AdapterHelper
  # Classes listed in an element's +inline-class+ attribute take part in CSS
  # rule matching during inlining, exactly as if they were in the +class+
  # attribute. Afterwards the original +class+ attribute is restored and the
  # +inline-class+ attribute is removed from the output.
  #
  # This makes it possible to use classes purely for inlining (and have them
  # stripped from the result) while keeping the +class+ attribute intact for
  # e.g. media queries in a preserved style tag.
  module InlineClasses
    INLINE_CLASS_ATTRIBUTE = 'inline-class'

    # Merge inline-class tokens into the class attribute so that CSS
    # selectors match them during rule merging.
    #
    # @return [Hash] a map of each affected element to its original class
    #   attribute value (nil if it had none), for #restore_inline_classes!
    def merge_inline_classes!(doc)
      originals = {}
      doc.search("*[@#{INLINE_CLASS_ATTRIBUTE}]").each do |el|
        original = el['class']
        originals[el] = original
        tokens = original.to_s.split(/\s+/) | el[INLINE_CLASS_ATTRIBUTE].to_s.split(/\s+/)
        el['class'] = tokens.join(' ')
      end
      originals
    end

    # Restore the class attributes recorded by #merge_inline_classes! and
    # remove the inline-class attribute from the document.
    def restore_inline_classes!(originals)
      originals.each do |el, original|
        if original
          el['class'] = original
        else
          el.remove_attribute('class')
        end
        el.remove_attribute(INLINE_CLASS_ATTRIBUTE)
      end
    end
  end
end
