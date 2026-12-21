module AresMUSH
  module Website
    
    class ImageExtensionTemplate < ErbTemplateRenderer
             
      attr_accessor :source, :classes, :url, :title
                     
      def initialize(source, classes, url, title)
        @source = source
        @classes = classes
        @url = url
        @title = title
        
        super File.dirname(__FILE__) + "/image.erb"        
      end      
    end
    
    class ImageMarkdownExtension
      def self.regex
        /\[\[image ([^\]]*)\]\]/i
      end
      
      def self.parse(matches)
        input = matches[1]
        return "" if !input
        
        classes = ""
        source = ""
        title = ""
        url = nil
        
        source = input.first(" ")
        options = input.rest(" ") || ""
        
        if (!source)
          raise "Image missing source attr."
        end
        
        if (options.match(/title=\"([^\"]+)\"/))
          title = $1
        end
        
        if (options.match(/url=\"([^\"]+)\"/))
          url = $1
        end
        
        if (options.match(/class=\"([^\"]+)\"/))
          classes = $1
        end
      
        source = source.downcase.strip
        if (source.start_with?("game/uploads"))
          # They forgot the leading slash
          source = "/#{source}"
        elsif (source.start_with?("https://") || source.start_with?("/game/uploads"))
          # Ignore - already formatted
        else
          source = "/game/uploads/#{source}"
        end
        
        template = ImageExtensionTemplate.new(source, classes, url, title)
        template.render
      end
    end
  end
end
