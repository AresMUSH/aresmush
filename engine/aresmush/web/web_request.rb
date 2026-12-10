module AresMUSH
  class WebRequest
    attr_accessor :ip_addr, :hostname, :cmd, :args, :api_key, :auth, :json
    
    def initialize(json)
      @json = json
      @cmd = json["cmd"]
      @args = (json["args"] || {})
      @api_key = json["api_key"]
      @auth = (json["auth"] || {}) #.transform_keys(&:to_sym)
    end
    
    def check_api_key
      return Website.check_api_key(self.api_key)
    end
    
    def token
      @auth['token']
    end
    
    def enactor
      id = @auth['id']
      id ? Character[id] : nil
    end
    
    def log_request
      Global.logger.debug "Web Request: #{cmd} #{@auth["id"]} #{redact(args)} #{enactor ? enactor.name : "Anonymous"}"
    end
    
    def redacted_json
      stripped = Hash.redact(json, "api_key")
      stripped = stripped.merge("auth" => redact(json["auth"]))
      stripped = stripped.merge("args" => redact(json["args"]))
      stripped
    end
    
    # Redact common arg/auth params. Only works on top-level keys. Does not modify original.
    def redact(input_hash)
      Hash.redact(input_hash, "api_key", "token", "password", "confirm_password", "link_code")
    end
  end
end