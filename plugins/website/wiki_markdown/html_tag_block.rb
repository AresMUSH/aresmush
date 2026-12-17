module AresMUSH
  module Website
    class StartHtmlBlockMarkdownExtension
      def self.regex
        /(<p>)?(<br>)?\[\[(div|span|table|th|tr|td|tbody|thead|pre|br)([^\]]*)\]\](<\/?br\/?>)?(<\/p>)?/i
      end
      
      def self.parse(matches)
        puts matches.inspect
        tag = matches[3]
        attrs = matches[4].split(" ").select { |a| a.start_with?("class=") }.join("")

        return "" if !tag
        
        puts "<#{tag} #{attrs}>"
        "<#{tag} #{attrs}>"
      end
    end
    
    class EndHtmlBlockMarkdownExtension
      def self.regex
        /(<p>)?(<br>)?\[\[\/(div|span|table|th|tr|td|tbody|thead|pre)\]\](<\/?br\/?>)?(<\/p>)?/i
      end
      
      def self.parse(matches)        
        tag = matches[3]

        return "" if !tag

        "</#{tag}>"
      end
    end
  end
end