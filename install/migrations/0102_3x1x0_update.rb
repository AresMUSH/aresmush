module AresMUSH  

  module Migrations
    class Migration3x1x0Update
      def require_restart
        false
      end
      
      def migrate
        Global.logger.debug "Add web exit option."
        config = DatabaseMigrator.read_config_file("rooms.yml")
        config['rooms']['show_exits_on_web'] = false
        DatabaseMigrator.write_config_file("rooms.yml", config)    
        
        Global.logger.debug "Add restricted wiki edit option."
        config = DatabaseMigrator.read_config_file("website.yml")
        config['website']['allow_html_in_restricted_wiki'] = Website.allow_html?
        
        Global.logger.debug "Add cleanup sidebar cache cron."
        config['website']['cleanup_sidebar_cache_cron'] = { 'minute' => [0, 15, 30, 45] }
        
        DatabaseMigrator.write_config_file("website.yml", config)
      end
    end
  end    
end