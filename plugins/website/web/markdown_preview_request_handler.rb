module AresMUSH
  module Website
    class MarkdownPreviewRequestHandler
      def handle(request)
        text = request.args['text']
        
        error = Website.check_login(request)
        return error if error
        
        {
          text: Website.format_markdown_for_html(text)
        }
      end
    end
  end
end