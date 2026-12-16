module AresMUSH  

  module Migrations
    class Migration3x0x0Update
      def require_restart
        true
      end
      
      def migrate
        Global.logger.debug "Update web security options."
        config = DatabaseMigrator.read_config_file("website.yml")
        if (!config['website']['max_body_size_kb'])
          config['website']['allow_html_in_markdown'] = false
          config['website']['max_body_size_kb'] = 500
          config['website']['permitted_hosts'] = []
        end
        DatabaseMigrator.write_config_file("website.yml", config)
        
        Global.logger.debug "Remove login blacklist cron."
        config = DatabaseMigrator.read_config_file("login.yml")
        config['login'].delete('blacklist_cron')
        DatabaseMigrator.write_config_file("login.yml", config)
        
        Global.logger.debug "Remove ban proxy option."
        config = DatabaseMigrator.read_config_file("sites.yml")
        config['sites'].delete('ban_proxies')
        DatabaseMigrator.write_config_file("sites.yml", config)
      end
    end
  end    
end