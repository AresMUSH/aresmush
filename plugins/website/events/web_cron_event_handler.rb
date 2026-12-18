module AresMUSH
  module Website
    class WebCronEventHandler
      def on_event(event)
        config = Global.read_config("website", "char_backup_cleanup_cron")
        if Cron.is_cron_match?(config, event.time)
          cleanup_char_backups
        end
        
        config = Global.read_config("website", "cleanup_sidebar_cache_cron")
        if Cron.is_cron_match?(config, event.time)
          cleanup_sidebar_cache
        end
      end      
      
      def cleanup_char_backups
        WikiCharBackup.all.each do |backup|
          if (backup.hours_old > WikiCharBackup.retention_hours)
            Global.logger.debug "Deleting old backup #{backup.file}"
            backup.delete
          end
        end
      end
      
      def cleanup_sidebar_cache
        return if !Website.sidebar_cache
        Global.logger.debug "Cleaning up sidebar cache."
        Website.sidebar_cache.delete_if { |k, v| Time.now - v[:timestamp] > 60 }
      end
      
    end
  end
end