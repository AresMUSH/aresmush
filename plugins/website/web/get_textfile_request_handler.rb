module AresMUSH
  module Website
    class GetTextFileRequestHandler
      def handle(request)
        file = Website.sanitize_filename(request.args['file'])
        file_type = request.args['file_type']
        enactor = request.enactor
        
        error = Website.check_login(request)
        return error if error
        
        if (file.blank? || file_type.blank?)
          return { error: t('webportal.missing_required_fields', :fields => "file, file_type") }
        end

        if (!Website.can_manage_textfile?(enactor, file_type))
          return { error: t('dispatcher.not_allowed') }
        end
        
        case file_type
        when "text"
          path = File.join(AresMUSH.game_path, 'text', file)
        when "config"
          path = File.join(AresMUSH.game_path, 'config', file)
        when "style"
          path = File.join(AresMUSH.website_styles_path, file)
        when "code"
          path = Website.find_code_file_path(file)
        end
        
        if (!File.exist?(path))
          return { error: "Config file does not exist."}
        end
        
        text = File.read(path)
        
          { file: file, text: Website.format_input_for_html(text), file_type: file_type }

      end
    end
  end
end