module AresMUSH
  module Website
    mattr_accessor :sidebar_cache
    
    class GetSidebarInfoRequestHandler
      def handle(request)
        enactor = request.enactor
        
        error = Website.check_login(request, true)
        return error if error
                
        if (!Website.sidebar_cache)
          Website.sidebar_cache = {}
        end

        # All anon users can share a cache
        enactor_cache_id = enactor ? "#{enactor.id}" : "#-1"
        enactor_cache = Website.sidebar_cache[enactor_cache_id]

        if (enactor_cache && (Time.now - enactor_cache[:timestamp] <= 60))
          Global.logger.debug "Returning cached sidebar for #{enactor_cache_id}"
          return enactor_cache
        else
          Global.logger.debug "Building new sidebar cache for #{enactor_cache_id}"
          sidebar_data = build_sidebar_data(enactor, request)
          Website.sidebar_cache[enactor_cache_id] = sidebar_data
          return sidebar_data
        end
      end
      
      def build_sidebar_data(enactor, request)
        if (enactor && enactor.token_secs_remaining < (8 * 60 * 60) && enactor.token_secs_remaining > 0)
          token_expiry_warning = TimeFormatter.format(enactor.token_secs_remaining)
        else
          token_expiry_warning = nil
        end
        
        {
          timestamp: Time.now.getutc,
          game: GetGameInfoRequestHandler.new.handle(request),
          upcoming_events: Events::UpcomingEventsRequestHandler.new.handle(request),
          recent_scenes: Scenes.get_recent_scenes_web_data,
          recent_forum: Forum.get_recent_forum_posts_web_data(enactor),
          recent_changes: Website.recent_changes(enactor, true, 10),
          left_sidebar: Global.read_config('website', 'left_sidebar'),
          hide_searchbox: Global.read_config('website', 'hide_searchbox'),
          top_navbar: Website.build_top_navbar(enactor),
          registration_required: Global.read_config("login", "portal_requires_registration"),
          server_time: OOCTime.server_timestr,
          jobs_admin: Jobs.can_access_jobs?(enactor),
          token_expiry_warning: token_expiry_warning,
          motd: Game.master.login_motd ? Website.format_markdown_for_html(Game.master.login_motd) : nil,
          allow_web_tour: Login.allow_web_tour?,
          allow_web_registration: Login.allow_web_registration?          
        }
      end
    end
  end
end