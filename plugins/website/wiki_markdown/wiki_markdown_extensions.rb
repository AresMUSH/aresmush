module AresMUSH
  
  module Website
    
    module WikiMarkdownExtensions
      
      # These ones must produce markdown, otherwise they will be broken if allow_html is off.
      def self.preprocess_tags
        [
          IncludeMarkdownExtension, # NOTE!!  Do includes first, otherwise any extensions inside them won't be expanded properly.
          WikidotExternalLinkMarkdownExtension,
          WikidotHeading,
          WikidotCenter,
          WikidotEndCenter,
          WikidotHtml,
          ImageMarkdownExtension,
          SpeechBracketExtension
        ]
      end
      
      def self.postprocess_tags
        [
          # Most of these are post tags because otherwise the text inside them ends up 
          # beng marked as HTML instead of markdown.
          
          WikidotItalics,
          WikidotAnchor,
          WikidotInternalLinkMarkdownExtension,
          CreateWikiPageButton,
                    
          MusicPlayerMarkdownExtension,
          SpotifyMarkdownExtension,
          YoutubeMarkdownExtension,
          PinterestMarkdownExtension,
          
          StartCollapsibleMarkdownExtension,
          EndCollapsibleMarkdownExtension,
          
          CharacterGalleryMarkdownExtension,
          PageListMarkdownExtension,
          CategoryListMarkdownExtension,
          SceneListMarkdownExtension,
          PlotSceneListMarkdownExtension,

          StartHtmlBlockMarkdownExtension,
          EndHtmlBlockMarkdownExtension
        ]
      end
      
      def self.is_dynamic_page?(page_text)
        page_text =~ /(\[\[scenelist)|(\[\[chargallery)|(\[\[pagelist)/i
      end
    end
    
  end
end