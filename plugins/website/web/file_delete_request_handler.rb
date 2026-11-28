require 'open-uri'

module AresMUSH
  module Website
    
    class FileDeleteRequestHandler
      def handle(request)
        enactor = request.enactor
        name = Website.sanitize_filename(request.args['name'])
        folder = Website.sanitize_filename(request.args['folder'])
        
        error = Website.check_login(request)
        return error if error
        
        request.log_request
        
        if (name.blank? || folder.blank?)
          return { error: t('webportal.missing_required_fields', :fields => "name and folder") }
        end
        
        if (!Website.can_edit_wiki_file?(enactor, folder))
          return { error: t('webportal.no_folder_permissions') }
        end
        
        path = Website.build_uploads_path(folder, name)
        
        if (!File.exist?(path))
          return { error: t('webportal.not_found') }
        end
        
        file_meta = WikiFileMeta.find_meta(folder, name)
        if (file_meta)
          file_meta.delete
        end

        Website.add_to_recent_changes('file', t('webportal.file_deleted', :name => "#{folder}/#{name}"), { name: name, folder: folder }, enactor.name)
        
        File.delete(path)
        
        {
        }
      end
    end
  end
end