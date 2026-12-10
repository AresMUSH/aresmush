module AresMUSH

  class EngineApiLoader
    def run(opts = {})

      # define some defaults for our app
      server  = opts[:server] || 'thin'
      host    = opts[:host]   || '0.0.0.0'
      port    = opts[:port]   || '8181'
      web_app = EngineApiServer
      
      dispatch = Rack::Builder.app do
        map '/' do
          run web_app
        end
      end

      Rackup::Server.start({
        app:    dispatch,
        server: server,
        Host:   host,
        Port:   port,
        signals: false        
      })
    end
  end

  class EngineApiServer < Sinatra::Base

    # threaded - False: Will take requests on the reactor thread
    #            True:  Will queue request for background thread
    configure do
      set :threaded, false
      enable :cross_origin
      # Removing host_authorization will cause sinatra to block all hosts.
      # Real host name is not available here but may be set leter.
      set :host_authorization, { message: "Unrecognized server host." }
    end    
    
    before do
       add_cors_headers
     end
  
     # routes...
     options "*" do
       
       response.headers["Allow"] = "GET, POST, OPTIONS"
       response.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type, Accept, X-User-Email, X-Auth-Token"
       add_cors_headers

           
       200
     end
     
     post '/request/?' do
       content_type :json
       handle_request
     end

     post '/api/request/?' do
       content_type :json
       handle_request
     end

     post '/api/webhook' do
       content_type :json
       handle_webhook
     end
          
     post '/webhook' do
       content_type :json
       handle_webhook
     end
     
     def add_cors_headers
       website_url = Game.web_portal_url
       response.headers["Access-Control-Allow-Origin"] = website_url
       
       if (request.env['HTTP_ORIGIN'] == website_url ||
           request.env['HTTP_ORIGIN'] == "http:/localhost:4200")
           response.headers["Access-Control-Allow-Origin"] =  request.env['HTTP_ORIGIN']
         end
     end
     
     def json_body_from_request
       unless request.media_type == 'application/json'
         halt 415, { error: 'Content-Type must be application/json' }.to_json
       end
       
       max_body_size_bytes = (Global.read_config("website", "max_body_size_kb") || 500) * 1024
       if request.content_length && request.content_length.to_i > max_body_size_bytes
         halt 413, { error: 'Payload too large' }.to_json
       end
       
       body = request.body.read(max_body_size_bytes + 1) || ""
       
       begin
         JSON.parse(body)
       rescue JSON::ParserError
         halt 400, { error: 'Invalid JSON' }.to_json
       end
     end

     def handle_request
       AresMUSH.with_error_handling(nil, "Web Request") do
             
         json_body = json_body_from_request
         web_request = WebRequest.new(json_body)
         if (!web_request.check_api_key)
           return { error: t('webportal.invalid_api_key') }.to_json
         end        
         web_request.ip_addr = request.ip
         web_request.hostname = Client.lookup_hostname(request.ip)
         response = Global.dispatcher.on_web_request(web_request)
         return response.to_json
       end
       return { error: "Sorry, something went wrong with the web request." }.to_json
     end
     
     def handle_webhook
       AresMUSH.with_error_handling(nil, "Web Request") do
         json_body = json_body_from_request

         request_params = {
           "cmd" => 'webhook',
           "args" => json_body
         }
         web_request = WebRequest.new(request_params)
         web_request.ip_addr = request.ip
         web_request.hostname = Client.lookup_hostname(request.ip)
         
         response = Global.dispatcher.on_web_request(web_request)
         return response.to_json
       end
       return { error: "Sorry, something went wrong with the webhook request." }.to_json
     end
    
     def self.set_permitted_hosts(hosts)
       return if !hosts       
       if hosts.class == Array
         return if hosts.empty?
       else
         return if hosts.blank?
         hosts = [ hosts ]
       end
       
       Global.logger.debug "Set permitted hosts to #{hosts}"
       set :host_authorization, {
         permitted_hosts: hosts,
         message: "Unrecognized server host."
       }
     end
  end
end