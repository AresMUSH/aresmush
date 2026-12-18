module AresMUSH
  module Login
    class LoginInfoRequestHandler
      def handle(request)      
        tos = Login.terms_of_service
        tos_md = tos ? Website.format_markdown_for_html(tos, true) : nil  # Allow HTML
        turnstile = AresMUSH::Website::TurnstileHelper.new
          
        {
          turnstile: turnstile.is_enabled? ? turnstile.site_key : nil,
          terms_of_service: tos_md,
          allow_registration: Login.allow_web_registration?,
          allow_tour: Login.allow_web_tour?
        }
      end
    end
  end
end