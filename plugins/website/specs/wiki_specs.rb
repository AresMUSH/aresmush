require "plugin_test_loader"

module AresMUSH
  module Website
    describe Website do
      include GlobalTestHelper
      
      describe :can_edit_wiki_file? do 
        before do
          stub_global_objects      
          @enactor = double
          allow(@enactor).to receive(:name) { "Bob" }
          allow(Website).to receive(:can_manage_wiki?).with(@enactor) { false }
          allow(Website).to receive(:can_manage_theme?).with(@enactor) { false }
          allow(AresCentral).to receive(:alts).with(@enactor) { [ @enactor ] }
          allow(Global).to receive(:read_config).with("website", "public_wiki_folders") { [ "misc" ] }
        end
        
        it "should allow a wiki manager to manage anything" do
          allow(Website).to receive(:can_manage_wiki?).with(@enactor) { true }
          expect(Website.can_edit_wiki_file?(@enactor, "anyfolder")).to be true
          expect(Website.can_edit_wiki_file?(@enactor, "theme_images")).to be true
        end

        it "should allow a theme manager to manage a theme file" do
          allow(Website).to receive(:can_manage_theme?).with(@enactor) { true }
          expect(Website.can_edit_wiki_file?(@enactor, "theme_images")).to be true
        end

        it "should NOT allow a theme manager to manage another random file" do
          allow(Website).to receive(:can_manage_theme?).with(@enactor) { true }
          expect(Website.can_edit_wiki_file?(@enactor, "anyfolder")).to be false
        end

        it "should NOT allow a random person to manage a random file" do
          expect(Website.can_edit_wiki_file?(@enactor, "anyfolder")).to be false
        end

        it "should NOT allow a random person to manage a theme image" do
          expect(Website.can_edit_wiki_file?(@enactor, "theme_images")).to be false
        end
        
        it "should allow a random person to manage their own files" do
          expect(Website.can_edit_wiki_file?(@enactor, "bob")).to be true
          expect(Website.can_edit_wiki_file?(@enactor, "BOB")).to be true
        end
        
        it "should allow a random person to manage their alt's files" do
          alt = double
          allow(alt).to receive(:name) { "susan" }
          allow(AresCentral).to receive(:alts).with(@enactor) { [ @enactor, alt ] }
          expect(Website.can_edit_wiki_file?(@enactor, "susan")).to be true
        end
        
        it "should allow a random person to manage a public folder" do
          expect(Website.can_edit_wiki_file?(@enactor, "misc")).to be true
          expect(Website.can_edit_wiki_file?(@enactor, "MISC")).to be true
        end
        
      end
      
      describe :is_restricted_wiki_page? do
        context "single page" do
          it "should return true if page is restricted" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'test' ] }
            page = WikiPage.new(name: 'test')
            expect(Website.is_restricted_wiki_page?(page)).to be true
          end

          it "should return true for restricted page even if case is weird" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'TEST' ] }
            page = WikiPage.new(name: 'test')
            expect(Website.is_restricted_wiki_page?(page)).to be true
          end
        
          it "should return true for sanitized page name that's restricted" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'my test' ] }
            page = WikiPage.new(name: WikiPage.sanitize_page_name('my test'))
            expect(Website.is_restricted_wiki_page?(page)).to be true
          end
          
          it "should not restrict an open page" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'test' ] }
            page = WikiPage.new(name: 'foo')
            expect(Website.is_restricted_wiki_page?(page)).to be false
          end
        end
        
        context "page category" do
          it "should return true if category is restricted" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'test', 'policy:*'] }
            page = WikiPage.new(name: 'policy:test')
            expect(Website.is_restricted_wiki_page?(page)).to be true
          end
          
          it "should return false for a different category" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'test', 'policy:*'] }
            page = WikiPage.new(name: 'theme:test')
            expect(Website.is_restricted_wiki_page?(page)).to be false
          end
          
          it "should still check for single pages even if category specified" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'test', 'policy:*'] }
            page = WikiPage.new(name: 'test')
            expect(Website.is_restricted_wiki_page?(page)).to be true
          end
          
          it "should return false for an open page even if category specified" do
            allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ 'test', 'policy:*'] }
            page = WikiPage.new(name: 'foo')
            expect(Website.is_restricted_wiki_page?(page)).to be false
          end
          
        end
        
      end
      
      describe :build_uploads_path do 
        it "should sanitize folder names" do
          expected_result = File.join(AresMUSH.website_uploads_path, "anyfolder____test")
          expect(Website.build_uploads_path("anyfolder/   test")).to eq expected_result
        end
        
        it "should sanitize file names" do
          expected_result = File.join(AresMUSH.website_uploads_path, "anyfolder/anyfile___test")
          expect(Website.build_uploads_path("anyfolder", "anyfile / test")).to eq expected_result
        end
        
        it "should not allow escaping the upload dir with a folder name" do
          expected_result = File.join(AresMUSH.website_uploads_path, "anyfolder_.._.._oops")
          expect(Website.build_uploads_path("anyfolder/../../oops")). to eq expected_result
        end
        
        it "should not allow escaping the upload dir with a file name" do
          expected_result = File.join(AresMUSH.website_uploads_path, "anyfolder", "_._.._oops")
          expect(Website.build_uploads_path("anyfolder", "../../oops")). to eq expected_result
        end
        
      end
      
      describe :allow_html do
        before do 
          allow(Global).to receive(:read_config).with("website", "restricted_pages") { [ "home" ] }
        end
        
        context "restricted page" do
          it "should allow html if the restricted setting is true" do
            page = WikiPage.new(name: "home")
            expect(Global).to receive(:read_config).with("website", "allow_html_in_restricted_wiki") { true }
            expect(Global).to receive(:read_config).with("website", "allow_html_in_markdown") { false }
            expect(page.allow_html?).to eq true
          end
          
          it "should not allow html if the restricted setting is false" do
            page = WikiPage.new(name: "home")
            expect(Global).to receive(:read_config).with("website", "allow_html_in_restricted_wiki") { false }
            expect(Global).to receive(:read_config).with("website", "allow_html_in_markdown") { true }
            expect(page.allow_html?).to eq false
          end          
        end
        
        context "normal page" do
          it "should allow html if the global setting is true" do
            page = WikiPage.new(name: "test")
            expect(Global).to receive(:read_config).with("website", "allow_html_in_restricted_wiki") { false }
            expect(Global).to receive(:read_config).with("website", "allow_html_in_markdown") { true }
            expect(page.allow_html?).to eq true
          end
          
          it "should not allow html if the global setting is false" do
            page = WikiPage.new(name: "test")
            expect(Global).to receive(:read_config).with("website", "allow_html_in_restricted_wiki") { true }
            expect(Global).to receive(:read_config).with("website", "allow_html_in_markdown") { false }
            expect(page.allow_html?).to eq false
          end          
        end
        
        
      end
      
      describe :html_tag_block do
        it "should handle an empty div block" do
          matches = "[[div]]".match(StartHtmlBlockMarkdownExtension.regex)
          str = StartHtmlBlockMarkdownExtension.parse(matches)
          expect(str).to eq "<div>"
        end

        it "should handle a simple div block" do
          matches = "[[div class=\"foo\"]]".match(StartHtmlBlockMarkdownExtension.regex)
          str = StartHtmlBlockMarkdownExtension.parse(matches)
          expect(str).to eq "<div class=\"foo\">"
        end

        it "should handle a div block with multiple classes and wacky spacing" do
          matches = "[[div class=  \"foo bar  \"  ]]".match(StartHtmlBlockMarkdownExtension.regex)
          str = StartHtmlBlockMarkdownExtension.parse(matches)
          expect(str).to eq "<div class=  \"foo bar  \">"
        end
        
        it "should ignore style in div block" do
          matches = "[[div style=\"baz\" class=\"foo-bar\"]]".match(StartHtmlBlockMarkdownExtension.regex)
          str = StartHtmlBlockMarkdownExtension.parse(matches)
          expect(str).to eq "<div class=\"foo-bar\">"
        end
      end
      
      describe :image_block do
        it "should handle image with just a local source" do
          matches = "[[image pic.jpg]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container \"]]\n![](/game/uploads/pic.jpg)\n[[/div]]"
        end
        
        it "should handle image with a title" do
          matches = "[[image pic.jpg title=\"My Picture\"]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container \"]]\n![My Picture](/game/uploads/pic.jpg)\n[[/div]]"
        end
        
        it "should handle image with a url" do
          matches = "[[image pic.jpg url=\"https://example.com\"]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container \"]]\n[![](/game/uploads/pic.jpg)](https://example.com)\n[[/div]]"
        end
        
        it "should handle image with some classes" do
          matches = "[[image pic.jpg class=\"img-center img-tiny\"]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container img-center img-tiny\"]]\n![](/game/uploads/pic.jpg)\n[[/div]]"
        end
        
        it "should handle image with full options" do
          matches = "[[image pic.jpg url=\"https://example.com\" class=\"img-center img-tiny\" title=\"My Picture\"]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container img-center img-tiny\"]]\n[![My Picture](/game/uploads/pic.jpg)](https://example.com)\n[[/div]]"
        end
        
        it "should handle an absolute image source" do
          matches = "[[image https://example.com/pic.jpg]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container \"]]\n![](https://example.com/pic.jpg)\n[[/div]]"
        end
        
        it "should handle an unnecessary game uploads image source" do
          matches = "[[image /game/uploads/pic.jpg]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container \"]]\n![](/game/uploads/pic.jpg)\n[[/div]]"
        end
        
        it "should handle a game uploads image source missing a leading slash" do
          matches = "[[image game/uploads/pic.jpg]]".match(ImageMarkdownExtension.regex)
          str = ImageMarkdownExtension.parse(matches)
          expect(str).to eq "[[div class=\"image-container \"]]\n![](/game/uploads/pic.jpg)\n[[/div]]"
        end

      end
    end
  end
end
