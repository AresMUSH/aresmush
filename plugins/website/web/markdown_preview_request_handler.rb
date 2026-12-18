module AresMUSH
  module Website
    class MarkdownPreviewRequestHandler
      def handle(request)
        text = request.args['text']
        preview_html = request.args['previewHtml'] ? request.args['previewHtml'].to_bool : Website.allow_html?           
        
        error = Website.check_login(request)
        return error if error              
        
        {
          text: Website.format_markdown_for_html(text, preview_html)
        }
      end
    end
  end
end