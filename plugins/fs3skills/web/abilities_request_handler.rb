module AresMUSH
  module FS3Skills
    class AbilitiesRequestHandler
      def handle(request)
        attrs = FS3Skills.attrs.map { |a| { name: a['name'].titleize, description: a['desc'] } }
        backgrounds = FS3Skills.background_skills.map { |name, desc| { name: name, description: desc } }
        action_skills = FS3Skills.action_skills.sort_by { |a| a['name'] }.map { |a| {
          name: a['name'].titleize,
          linked_attr: a['linked_attr'],
          description: a['desc'],
          specialties: a['specialties'] ? a['specialties'].join(', ') : nil,
        }}
        languages = FS3Skills.languages.sort_by { |a| a['name'] }.map { |a| { name: a['name'], description: a['desc'] } }
        advantages = FS3Skills.advantages.sort_by { |a| a['name'] }.map { |a| { name: a['name'], description: a['desc'] } }
        
        {
          # Allow HTML in all the blurbs
          attrs_blurb: Website.format_markdown_for_html(FS3Skills.attr_blurb, true),
          action_blurb: Website.format_markdown_for_html(FS3Skills.action_blurb, true),
          background_blurb: Website.format_markdown_for_html(FS3Skills.bg_blurb, true),
          language_blurb: Website.format_markdown_for_html(FS3Skills.language_blurb, true),
          advantages_blurb:  Website.format_markdown_for_html(FS3Skills.advantages_blurb, true),         
          
          attrs: attrs,
          action_skills: action_skills,
          backgrounds: backgrounds,
          languages: languages,
          advantages: advantages,
          use_advantages: FS3Skills.use_advantages?
        } 
      end
    end
  end
end


