require "spec_helper"

describe ApplicationHelper, type: :helper do
  fixtures :projects, :users, :wikis, :wiki_pages, :wiki_contents, :wiki_content_versions, :issues

  let(:macro) { "{{html\n<style>p.demo { color: red; }</style>\n<p class=\"demo\">Hello</p>\n<script>window.demo = 1;</script>\n}}" }

  def with_html_macro(enabled, &block)
    settings = Setting["plugin_redmine_tiny_features"].merge("html_macro_in_wiki" => enabled ? '1' : '0')
    with_settings("plugin_redmine_tiny_features" => settings, &block)
  end

  def render_with(object)
    Nokogiri::HTML5.fragment(helper.textilizable(macro, object: object))
  end

  context "when redmine_scn is installed" do
    before { skip "redmine_scn is not installed" unless Redmine::Plugin.installed?(:redmine_scn) }

    it "keeps the sanitized html macro of redmine_scn even if the option is enabled" do
      with_html_macro(true) do
        html = render_with(WikiContent.find(1))

        expect(html.at_css('p.demo').text).to eq 'Hello'
        expect(html.at_css('script')).to be_nil
      end
    end
  end

  context "when redmine_scn is not installed" do
    before { skip "redmine_scn provides the html macro" if Redmine::Plugin.installed?(:redmine_scn) }

    context "when the html macro is enabled" do
      it "inserts the raw HTML, styles and scripts in a wiki page" do
        with_html_macro(true) do
          html = render_with(WikiContent.find(1))

          expect(html.at_css('p.demo').text).to eq 'Hello'
          expect(html.at_css('style').text).to include 'p.demo'
          expect(html.at_css('script').text).to eq 'window.demo = 1;'
          expect(html.at_css('.flash.error')).to be_nil
        end
      end

      it "inserts the raw HTML in a previous version of a wiki page" do
        with_html_macro(true) do
          expect(render_with(WikiContentVersion.first).at_css('script')).not_to be_nil
        end
      end

      it "inserts the raw HTML in the preview of a new wiki page" do
        with_html_macro(true) do
          allow(helper).to receive(:controller_name).and_return('wiki')

          expect(render_with(nil).at_css('script')).not_to be_nil
        end
      end

      it "refuses to insert HTML outside wiki pages" do
        with_html_macro(true) do
          [Issue.find(1), nil].each do |object|
            html = render_with(object)

            expect(html.at_css('script')).to be_nil
            expect(html.at_css('p.demo')).to be_nil
            expect(html.at_css('.flash.error').text).to include I18n.t(:error_html_macro_outside_wiki)
          end
        end
      end
    end

    context "when the html macro is disabled" do
      it "does not insert any HTML in a wiki page" do
        with_html_macro(false) do
          html = render_with(WikiContent.find(1))

          expect(html.at_css('script')).to be_nil
          expect(html.at_css('p.demo')).to be_nil
          expect(html.at_css('.flash.error').text).to include I18n.t(:error_html_macro_disabled)
        end
      end
    end
  end
end
