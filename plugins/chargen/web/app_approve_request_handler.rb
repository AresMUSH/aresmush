module AresMUSH
  module Chargen
    class AppApproveRequestHandler
      def handle(request)
        enactor = request.enactor
        char = Character[request.args['id'] || ""]
        notes = request.args['notes']
        
        error = Website.check_login(request)
        return error if error

        request.log_request

        if (!char)
          return { error: t('webportal.not_found') }
        end

        if (!Chargen.can_approve?(enactor))
          return { error: t('dispatcher.not_allowed') }
        end

        error = Chargen.approve_char(enactor, char, notes)
        if (error)
          return { error: error }
        end
          
        {
        }
      end
    end
  end
end


