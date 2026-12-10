require 'eventmachine'
require 'em-websocket'

module AresMUSH
  # @engineinternal true
  class Server
    def start
      EventMachine.error_handler{ |e|
        begin
          Global.logger.error "Error raised during event loop: error=#{e} backtrace=#{e.backtrace[0,10]}"
        rescue
          puts "Error handling error: #{e}"
        end
      }

      host = Global.read_config("server", "hostname")
      bind_address = Global.read_config("server", "bind_address")
      if (!bind_address.blank?)
        host = bind_address
      end

      EventMachine::run do
        port = Global.read_config("server", "port")
        EventMachine::add_periodic_timer(45) do
          AresMUSH.with_error_handling(nil, "Cron timer") do
            Cron.raise_event
          end
        end
           
        begin     
          EventMachine::start_server(host, port, Connection) do |connection|
            AresMUSH.with_error_handling(nil, "Connection established") do
              Global.client_monitor.connection_established(connection)
            end
          end
        rescue Exception => ex
          Global.logger.fatal "Couldn't start the game: error=#{ex} backtrace=#{ex.backtrace[0,10]}"
          EventMachine.stop_event_loop
          exit 1
        end
        
        engine_api_port = Global.read_config("server", "engine_api_port")
        web = EngineApiLoader.new
        
        permitted_hosts = Global.read_config("website", "permitted_hosts")
        if (permitted_hosts)
          EngineApiServer.set_permitted_hosts(permitted_hosts)
        end
        
        # In default operations, the API proxy runs engine requests through nginx, which needs localhost.
        # When the API proxy is turned off, this needs to listen on 0.0.0.0 to allow direct connections to the port.
        web.run(port: engine_api_port, host: (Global.use_api_proxy ? '127.0.0.1' : '0.0.0.0'))
        
        websocket_port = Global.read_config("server", "websocket_port")
        use_https = Global.read_config("server", "use_https")
        
        websocket_options = {
          :host => host,
          :port => websocket_port,
          :secure => use_https,
          :tls_options => use_https ? {
                :private_key_file => Global.read_config("server", "private_key_file_path"),
      	        :cert_chain_file => Global.read_config("server", "certificate_file_path")
                } : nil
            }
          
        begin     
          EventMachine::WebSocket.start(websocket_options) do |websocket|
            AresMUSH.with_error_handling(nil, "Web connection established") do
              WebConnection.new(websocket) do |connection|
	        # Connection will be nil if the connection attempt has been rejected
                if (connection)
                  Global.client_monitor.connection_established(connection)
                end
              end
            end
          end
        rescue Exception => ex
          Global.logger.fatal "Couldn't start the websocket server: error=#{ex} backtrace=#{ex.backtrace[0,10]}"
          EventMachine.stop_event_loop
          exit 1
        end
           
        Global.logger.info "Websocket started with options #{websocket_options}."
        Global.logger.info "Server started on #{host}:#{port}."
        Global.dispatcher.queue_event GameStartedEvent.new
      end
    end
  end
end
