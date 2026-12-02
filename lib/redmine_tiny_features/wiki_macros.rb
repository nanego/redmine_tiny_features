module RedmineTinyFeatures
  module WikiMacros
    # redmine_scn provides its own (sanitized) html macro, which must prevail
    def self.provided_by_scn?
      Redmine::Plugin.installed?(:redmine_scn)
    end

    def self.html_macro_enabled?
      Setting["plugin_redmine_tiny_features"]["html_macro_in_wiki"] == '1'
    end

    # Wiki pages, their history, and wiki previews (a new page has no content object yet)
    def self.wiki_context?(obj, view)
      obj.is_a?(WikiContent) || obj.is_a?(WikiContentVersion) ||
        (obj.nil? && view.respond_to?(:controller_name) && view.controller_name == 'wiki')
    end
  end
end

unless RedmineTinyFeatures::WikiMacros.provided_by_scn?
  Redmine::WikiFormatting::Macros.register do
    desc "Inserts raw HTML (including styles and scripts) in a wiki page. " \
         "Must be enabled in the Tiny Features plugin settings. Example:\n\n" \
         "<pre>{{html\n<p style=\"color: red\">Hello</p>\n}}</pre>"
    macro :html, parse_args: false do |obj, args, text|
      raise l(:error_html_macro_disabled) unless RedmineTinyFeatures::WikiMacros.html_macro_enabled?
      raise l(:error_html_macro_outside_wiki) unless RedmineTinyFeatures::WikiMacros.wiki_context?(obj, self)

      text.to_s.html_safe
    end
  end
end
