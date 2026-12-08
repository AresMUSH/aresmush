module AresMUSH  

  module Migrations
    class Migration2x17x0Update
      def require_restart
        true
      end
      
      def migrate
        Global.logger.debug "Disable HTML in markdown."
        config = DatabaseMigrator.read_config_file("website.yml")
        config['website']['allow_html_in_markdown'] = false
        config['website']['max_body_size_kb'] = 500
        config['website']['permitted_hosts'] = []
        DatabaseMigrator.write_config_file("website.yml", config)
      end
    end
  end    
end