module AresMUSH
  module Website
    def self.sanitize_filename(filename)
      filename = filename || ""
      filename = filename.strip
      # Replace leading dots
      filename = filename.sub(/\A\./, '_')
      # Replace all other unsupported chars
      filename = filename.gsub(/[^0-9A-Za-z.\-]/, '_')

      filename.downcase
    end
  end
end