module AresMUSH
  module Chargen
    class ChargenInfoRequestHandler
      def handle(request)
        
        if (FS3Skills.is_enabled?)
          fs3 = FS3Skills::ChargenInfoRequestHandler.new.handle(request)
        else
          fs3 = nil
        end
        
        {
          fs3: fs3,
          group_options: Demographics::GroupInfoRequestHandler.new.handle(request),
          demographics: Demographics.public_demographics.map { |d| d.titlecase },
          date_format: Global.read_config("datetime", "date_entry_format_help"),
          
          # allow HTML for all of these
          intro_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "intro_blurb"), true),
          bg_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "bg_blurb"), true),
          hooks_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "hooks_blurb"), true),
          desc_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "desc_blurb"), true),
          groups_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "groups_blurb"), true),
          icon_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "icon_blurb"), true),
          demographics_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "demographics_blurb"), true),
          lastwill_blurb: Website.format_markdown_for_html(Global.read_config("chargen", "lastwill_blurb"), true),
          traits_blurb: Website.format_markdown_for_html(Global.read_config("traits", "traits_blurb"), true),
          rpg_blurb: Website.format_markdown_for_html(Global.read_config("rpg", "rpg_blurb"), true),
          
          allow_web_submit: Global.read_config("chargen", "allow_web_submit"),
          genders: Demographics.genders
        }
      end
    end
  end
end


