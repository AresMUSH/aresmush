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
      end
    end
  end    
end