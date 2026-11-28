module AresMUSH
  module Website
    class GetFilesRequestHandler
      def handle(request)
        enactor = request.enactor
        folder = Website.sanitize_filename(request.args['folder'])
        
        error = Website.check_login(request, true)
        return error if error
        
        if (folder.blank?)
          return { error: t('webportal.missing_required_fields', :fields => "name, folder") }
        end
        
        folder_path = Website.build_uploads_path(folder)
        files = Dir[File.join(folder_path, "**")]
                
        {
          folder: folder.gsub(AresMUSH.website_uploads_path, '').gsub('/', ''),
          folder_size: Website.folder_size_kb(folder_path),
          can_edit: Website.can_edit_wiki_file?(enactor, folder),
          default_folder: Global.read_config("website", "default_public_folder") || [],
          files: files.select { |f| !File.directory?(f) }.sort.map { |f| 
            {
             name: File.basename(f),
             size: File.size(f) / 1024,
             folder: folder.gsub(AresMUSH.website_uploads_path, '').gsub('/', ''),
             path: f.gsub(AresMUSH.website_uploads_path, '')
            }
          }
        }
      end
    end
  end
end