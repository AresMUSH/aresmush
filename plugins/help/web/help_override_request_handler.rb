module AresMUSH
  module Help
    class HelpOverrideRequestHandler
      def handle(request)
        topic_id = request.args['topic']
        contents = request.args['contents']
        
        enactor = request.enactor
        
        error = Website.check_login(request)
        return error if error

        if (topic_id.blank?)
          return { error: t('webportal.missing_required_fields', :fields => "topic_id") }
        end

        Global.logger.info "#{enactor.name} overriding help topic: #{topic_id}."
        
        if (!Manage.can_manage_game?(enactor))
          return { error: t('dispatcher.not_allowed') }
        end
      
        filename = Website.sanitize_filename("#{topic_id}.md")
      
        help_dir = File.join(AresMUSH.game_path, "help", "en")
        FileUtils.mkpath(help_dir) unless File.exist?(help_dir)
        path =  File.join(help_dir, filename)
        
        
        File.open(path, "wb") { |f| f.write(contents) }
        Help.reload_help
        
        {
          topic: topic_id
        }
      end
    end
  end
end