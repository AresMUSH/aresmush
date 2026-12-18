module AresMUSH
  module Who
    class WhoRequestHandler
      def handle(request)
        enactor = request.enactor

        error = Website.check_login(request, true)
        return error if error
        
        who = {}
        online_chars = Who.all_online
        
        
        online_chars.each do |char|
          who[char.name] = build_web_who_data(char)
        end
        
        # Sometimes the web client isn't activated yet if you refresh while on the who page, so manually
        # add the enactor to the list.
        if (enactor && !who.has_key?(enactor.name))
          who[enactor.name] = build_web_who_data(enactor)
          who[enactor.name][:status] = "web-active"
        end
          
        {
          who_count: who.count,
          who: who.values.sort_by { |v| v[:name] },
          can_boot: Login.can_boot?(enactor)
        }
      end

      def build_web_who_data(char)
        {
          name: char.name,
          avatar: Website.avatar_info(char),
          status: Website.activity_status(char)
        }
      end
      
    end
  end
end


