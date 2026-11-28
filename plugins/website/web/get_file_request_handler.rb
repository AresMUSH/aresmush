module AresMUSH
  module Website
    class GetFileRequestHandler
      def handle(request)
        enactor = request.enactor
        name = Website.sanitize_filename(request.args['name'])
        folder = Website.sanitize_filename(request.args['folder'])
        edit_mode = (request.args['edit_mode'] || "").to_bool
        
        error = Website.check_login(request, true)
        return error if error
      
        if (name.blank? || folder.blank?)
          return { error: t('webportal.missing_required_fields', :fields => "name, folder") }
        end
        
        path = File.join(folder, name)
        
        if (!File.exist?( Website.build_uploads_path(folder, name)))
          return { error: t('webportal.not_found') }
        end
        
        file_meta = WikiFileMeta.find_meta(folder, name)
        if (file_meta && file_meta.uploaded_by)
          uploaded_by = {
              name: file_meta.author_name,
              avatar: Website.avatar_info(file_meta.uploaded_by)
            }
        else
          uploaded_by = nil
        end
               
        if (edit_mode)
          description = file_meta ? Website.format_input_for_html(file_meta.description) : ''
        else
          description = file_meta ? Website.format_markdown_for_html(file_meta.description) : ''
        end
        
        {
          name: name,
          folder: folder,
          description: description,
          uploaded_by: uploaded_by,
          path: path,
          portal_url: Game.web_portal_url,
          can_edit: Website.can_edit_wiki_file?(enactor, folder)
        }
      end
    end
  end
end