module AresMUSH
  module Website
    mattr_accessor :emoji_regex
    
    def self.is_restricted_wiki_page?(page)
      restricted_pages = Global.read_config("website", "restricted_pages") || ['home']
      restricted_pages.each do |p|
        if (p =~ /.+\:\*/) 
          category = WikiPage.sanitize_page_name(p.before(':'))
          return true if category == page.category
        else
          restrict = WikiPage.sanitize_page_name(p)
          return true if restrict == page.name
        end
      end
      false
    end
    
    def self.can_manage_wiki?(actor)
      actor && actor.has_permission?("manage_wiki")
    end
    
    def self.can_manage_textfile?(enactor, file_type)
      case file_type
      when "text"
        Website.can_manage_theme?(enactor) || Manage.can_manage_game?(enactor)
      when "style"
        Website.can_manage_theme?(enactor)
      when "config"
        Manage.can_manage_game?(enactor)
      when "code"
        enactor.is_coder?
      else
        false
      end
    end
    
    def self.check_login(request, allow_anonymous = false)
      return nil if allow_anonymous
      return { error: "You need to log in first." } if !request.enactor
      token = request.token
      if !request.enactor.is_valid_api_token?(token)
        return { error: t('webportal.session_expired') } 
      end
      if !Website.is_valid_api_key?(request.enactor, request.api_key)
        return { error: t('webportal.invalid_api_key') } 
      end
      return nil
    end
    
    def self.is_valid_api_key?(enactor, api_key)
      return true if Website.engine_api_keys.include?(api_key)
      player_key = Game.master.player_api_keys[api_key]
      return false if !player_key
      player_key == enactor.id.to_s
    end
    
    def self.get_file_info(file_path)
      return nil if !file_path
      relative_path = file_path.gsub(AresMUSH.website_uploads_path, '')
      folder = File.dirname(relative_path).gsub(AresMUSH.website_uploads_path, '').gsub('/', '')
      name = File.basename(relative_path)
      file_meta = WikiFileMeta.find_meta(folder, name)
      description = (file_meta && file_meta.description) ? file_meta.description : '' 
      
      {
        path: relative_path,
        name: name,
        folder: folder.blank? ? '/' : folder,
        description: description,
        title: description.blank? ? '' : description
      }
    end
    
    
    def self.rebuild_css
      begin
        Global.logger.debug "Rebuilding CSS."
        engine_styles_path = File.join(AresMUSH.engine_path, 'styles')
        scss_path = File.join(engine_styles_path, 'ares.scss')
        css_path = File.join(AresMUSH.website_styles_path, 'ares.css')
        load_paths = [ engine_styles_path, AresMUSH.website_styles_path ]
        css = SassC::Engine.new(File.read(scss_path), { load_paths: load_paths }).render
        File.open(css_path, "wb") {|f| f.write(css) }
	return nil
      rescue Exception => e
        Global.logger.error "Error loading CSS: error=#{e} backtrace=#{e.backtrace[0,10]}."
        return t('webportal.error_compiling_styles')
      end
    end
    
    def self.deploy_portal(client = nil)
      Website.redeploy_portal(nil, false)
    end
    
    def self.redeploy_portal(enactor, from_web)
      Global.dispatcher.spawn("Deploying website", nil) do
        style_error = Website.rebuild_css
       
        install_path = Global.read_config('website', 'website_code_path')
        Dir.chdir(install_path) do

          output = `bin/deploy 2>&1`
          Global.logger.info "Deployed web portal: #{output} #{style_error}"
          message = t('webportal.portal_deployed', :output => output)
          if (from_web)
            Global.client_monitor.notify_web_clients(:manage_activity, Website.format_markdown_for_html(message), false) do |c|
               c && c == enactor
            end
          elsif (enactor) # Enactor should always be specified except in the backwards-compatibility example.
            Login.emit_ooc_if_logged_in enactor, message
          end
        end
      end
    end
    
    def self.welcome_text
      text = Global.config_reader.get_text('website.txt')
      Website.format_markdown_for_html(text)
    end
    
    def self.engine_api_keys
      Global.read_config("secrets", "engine_api_keys") || []
    end
    
    def self.can_edit_wiki_file?(actor, folder)
      folder = (folder || "").downcase
      return false if !actor
      return true if Website.can_manage_wiki?(actor)
      return true if AresCentral.alts(actor).map { |a| Website.sanitize_filename(a.name) }.include?(folder)
      return true if ((folder == "theme_images") && Website.can_manage_theme?(actor))
      return true if (Global.read_config("website", "public_wiki_folders") || [ "misc" ]).map { |f| f.downcase }.include?(folder)
      return false
    end
    
    # Raises error if the root folder is outside the expected path
    def self.check_root_folder(actual, expected)
      expanded = File.expand_path(actual)
      if (File.dirname(expanded) != expected)
        Global.logger.error "Path outside uploads dir: actual=#{actual} expanded=#{expanded} expected=#{expected}"
        raise "Invalid file path."
      end
    end
    
    def self.build_uploads_path(folder, file = nil)      
      folder = Website.sanitize_filename(folder)
      folder_path = File.join(AresMUSH.website_uploads_path, folder)

      # The sanitizer should prevent shenanigans, but just make sure we're still in the uploads folder
      Website.check_root_folder(folder_path, AresMUSH.website_uploads_path)
      
      if (file)
        file = Website.sanitize_filename(file)
        file_path = File.join(AresMUSH.website_uploads_path, folder, file)
        Website.check_root_folder(file_path, folder_path)
      end      
      
      return file ? file_path : folder_path
    end
    
    def self.folder_size_kb(folder)
      files = Dir["#{folder}/*"].select { |f| File.file?(f) }
      files.sum { |f| File.size(f) } / 1024
    end
    
    def self.webportal_version
      install_path = Global.read_config('website', 'website_code_path')
      version_path = File.join(install_path, 'public', 'scripts', 'aresweb_version.js')
      version = File.read(version_path)
      version = version.gsub('var aresweb_version = "', '').gsub('";', '').chomp
    end
    
    def self.wiki_templates
      templates = WikiPage.all.select { |p| p.category == "template" }.sort_by { |p| p.name.downcase }.map { |p| {
        title: p.title.gsub("template:", "").gsub("Template:", ""),
        name: p.name.gsub("template:", "").gsub("Template:", ""),
        text: p.text
      }
      }
      templates.unshift({ title: 'blank', name: 'blank', text: '' })
      templates
    end
    
    def self.get_emoji_regex
      if (!Website.emoji_regex)
        Website.emoji_regex = EmojiFormatter.emoji_regex
      end
      Website.emoji_regex
    end
    
    def self.export_wiki(client = nil)
      Global.dispatcher.spawn("Performing wiki export.", client) do
        Global.logger.debug "Exporting wiki."
        error = AresMUSH::Website::WikiExporter.export
        if (error)
          Global.logger.error "Error performing wiki export: #{error}"
          if (client)
            client.emit_failure t('webportal.wiki_export_error')
          end
        else
          Global.logger.debug "Wiki export successful."
          if (client)
            client.emit_success t('webportal.wiki_export_success')
          end
        end
      end
    end
    
    def self.find_code_file_path(search_name)
      Website.editable_code_files.each do |section|
        section[:files].each do |name, path|
          if (name == search_name)
            return path
          end
        end
      end
      raise "File #{search_name} not found in editable file list."
    end    
    
    def self.editable_code_files
      web_code_path = File.join(AresMUSH.website_code_path, 'app')
      plugin_code_path = AresMUSH.plugin_path
      
      [
        {
          name: "Profile Display",
          help: "https://aresmush.com/tutorials/code/hooks/char-fields.html",
          files: {
            'profile-custom-tabs.hbs' => File.join(web_code_path, 'components', 'profile-custom-tabs.hbs'),  
            'profile-custom.hbs' => File.join(web_code_path, 'components', 'profile-custom.hbs'),  
            'profile-custom.js' => File.join(web_code_path, 'components', 'profile-custom.js'),
            'custom_char_fields.rb' => File.join(plugin_code_path, 'profile', 'custom_char_fields.rb'),
            'custom_icon_classes.rb' => File.join(plugin_code_path, 'website', 'custom_icon_classes.rb'),
          }
        },

        {
          name: "Profile Editing",
          help: "https://aresmush.com/tutorials/code/hooks/char-fields.html",
          files: {
            'char-edit-custom-tabs.hbs' => File.join(web_code_path, 'components', 'char-edit-custom-tabs.hbs'),
            'char-edit-custom.hbs' => File.join(web_code_path, 'components', 'char-edit-custom.hbs'),
            'char-edit-custom.js' => File.join(web_code_path, 'components', 'char-edit-custom.js'),
            'custom_char_fields.rb' => File.join(plugin_code_path, 'profile', 'custom_char_fields.rb'),
          }
        },

        
        {
          name: "Chargen",
          help: "https://aresmush.com/tutorials/code/hooks/char-fields.html",
          files: {
            'chargen-custom.hbs' => File.join(web_code_path, 'components', 'chargen-custom.hbs'),  
            'chargen-custom-tabs.hbs' => File.join(web_code_path, 'components', 'chargen-custom-tabs.hbs'),  
            'chargen-custom.js' => File.join(web_code_path, 'components', 'chargen-custom.js'),
            'custom_char_fields.rb' => File.join(plugin_code_path, 'profile', 'custom_char_fields.rb'),
          }
        },
        
        {
          name: "Chargen App Review",
          help: "https://aresmush.com/tutorials/code/hooks/app-review.html",
          files: {
            'custom_app_review.rb' => File.join(plugin_code_path, 'chargen', 'custom_app_review.rb'),
          }
        },
        
        {
          name: "Chargen Approval Triggers",
          help: "https://aresmush.com/tutorials/code/hooks/approval-triggers.html",
          files: {
            'custom_approval.rb' => File.join(plugin_code_path, 'chargen', 'custom_approval.rb'),
          }
        },
        
        {
          name: "Scene Actions",
          help: "https://aresmush.com/tutorials/code/hooks/scene-buttons.html",
          files: {
            'live-scene-custom-play.hbs' => File.join(web_code_path, 'components', 'live-scene-custom-play.hbs'),  
            'live-scene-custom-play.js' => File.join(web_code_path, 'components', 'live-scene-custom-play.js'),
            'live-scene-custom-scenepose.hbs' => File.join(web_code_path, 'components', 'live-scene-custom-scenepose.hbs'),  
            'live-scene-custom-scenepose.js' => File.join(web_code_path, 'components', 'live-scene-custom-scenepose.js'),
            'play-custom-sidebar.hbs' => File.join(web_code_path, 'components', 'play-custom-sidebar.hbs'),  
            'play-custom-sidebar.js' => File.join(web_code_path, 'components', 'play-custom-sidebar.js'),
            'custom_scene_data.rb' => File.join(plugin_code_path, 'scenes', 'custom_scene_data.rb'),
            
          }
        },
        
        {
          name: "Scene Character Cards",
          help: "https://aresmush.com/tutorials/code/hooks/char-cards.html",
          files: {
            'char-card-custom.hbs' => File.join(web_code_path, 'components', 'char-card-custom.hbs'),  
            'char-card-custom-tabs.hbs' => File.join(web_code_path, 'components', 'char-card-custom-tabs.hbs'),  
            'char-card-custom-tabs-content.hbs' => File.join(web_code_path, 'components', 'char-card-custom-tabs-content.hbs'),  
            'char-card-custom.js' => File.join(web_code_path, 'components', 'char-card-custom.js'),
            'char-card-custom-tabs.js' => File.join(web_code_path, 'components', 'char-card-custom-tabs.js'),
            'char-card-custom-tabs-content.js' => File.join(web_code_path, 'components', 'char-card-custom-tabs-content.js'),
            'custom_char_card.rb' => File.join(plugin_code_path, 'scenes', 'custom_char_card.rb'),
          }
        },
        
        {
          name: "Combat Actions",
          help: "https://aresmush.com/tutorials/code/hooks/fs3-actions.html",
          files: {
            'custom_hooks.rb' => File.join(plugin_code_path, 'fs3combat', 'custom_hooks.rb'),
            }
        },
        
        {
          name: "Combat New Turn Triggers",
          help: "https://aresmush.com/tutorials/code/hooks/fs3-new-turn.html",
          files: {
            'custom_hooks.rb' => File.join(plugin_code_path, 'fs3combat', 'custom_hooks.rb'),
          }
        },
        
        {
          name: "Job Actions",
          help: "https://aresmush.com/tutorials/code/hooks/job-menu.html",
          files: {
            'job-menu-custom.hbs' => File.join(web_code_path, 'components', 'job-menu-custom.hbs'),  
            'job-menu-custom.js' => File.join(web_code_path, 'components', 'job-menu-custom.js'),
            'custom_job_data.rb' => File.join(plugin_code_path, 'jobs', 'custom_job_data.rb'),            
          },
        },
          
        {
          name: "Custom Routes",
          help: "https://aresmush.com/tutorials/code/hooks/custom-routes.html",
          files: {
            'custom-routes.js' => File.join(web_code_path, 'custom-routes.js')
          }
        },
        
        {
          name: "Web Portal Sidebar",
          help: "https://aresmush.com/tutorials/code/hooks/sidebar.html",
          files: {
            'sidebar-custom.hbs' => File.join(web_code_path, 'components', 'sidebar-custom.hbs'),  
            'sidebar-custom.js' => File.join(web_code_path, 'components', 'sidebar-custom.js'),
            'custom_web_data.rb' => File.join(plugin_code_path, 'website', 'custom_web_data.rb'),
          },
        },
        
        {
          name: "Who Fields",
          help: "https://aresmush.com/tutorials/code/hooks/who-fields.html",
          files: {
            'custom_who_fields.rb' => File.join(plugin_code_path, 'who', 'custom_who_fields.rb'),
          }
        },
          
        {
          name: "Wiki Character Export",
          help: "https://aresmush.com/tutorials/code/hooks/wiki-export.html",
          files: {
            'custom_wiki_char_export.rb' => File.join(plugin_code_path, 'website', 'custom_wiki_char_export.rb'),
          }
        },
        
      ]
    end
    
    def self.build_top_navbar(viewer)
      navbar = Global.read_config('website', 'top_navbar')
      navbar.select { |n| !n['roles'] || (viewer && viewer.has_any_role?(n['roles'])) }
    end
    
    def self.export_char(char)
      exporter = WikiCharExporter.new(char)
      result = exporter.export
      error = result[:error]
      if (error)
        return error
      end
      
      backup = WikiCharBackup.create(char: char, file: result[:file])
      char.update(wiki_char_backup: backup)
      nil
    end
      
      
  end
end
