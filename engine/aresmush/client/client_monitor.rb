module AresMUSH
  class ClientMonitor
    
    attr_accessor :hostname_cache
    
    def initialize(client_factory)
      @clients = []
      @hostname_cache = {}
      @client_factory = client_factory
    end

    attr_reader :clients, :client_id

    def emit_all(msg)
      self.game_clients.each do |c|
        c.emit msg
      end
    end

    def emit_all_ooc(msg, &trigger_block)
      self.game_clients.each do |c|
        if ( yield c.char )
          c.emit_ooc msg
        end
      end
    end
    
    def notify_web_clients(type, msg, is_data, &trigger_block)
      Global.dispatcher.spawn("Notifying web clients", nil) do
        self.web_clients.each do |c|    
          if ( yield c.character )
            c.send_web_notification type, msg, is_data
          end
        end
      end
    end
    
    def all_clients
      @clients
    end
    
    def game_clients
      @clients.select { |c| !c.is_web_client? }
    end
      
    def web_clients
      @clients.select { |c| c.is_web_client? }
    end

    def logged_in_clients
      self.game_clients.select { |c| c.logged_in? }
    end
    
    # Hash mapping client to char - only for logged in game clients.
    def client_to_char_map
      players = {}
      
      self.logged_in_clients.each do |client|
        players[client] = client.char
      end
      players
    end
    
    def find_game_client(char)
      self.game_clients.select { |c| c.char_id == char.id }.first
    end
    
    def find_web_client(char)
      self.web_clients.select { |c| c.char_id == char.id }.sort_by { |c| c.idle_secs }.first
    end
    
    def total_connections(ip_addr)
      self.all_clients.select { |c| c.ip_addr == ip_addr }.count
    end
    
    # @engineinternal true
    def connection_established(connection)
      begin
        max_connections = Global.read_config("sites", "max_connections") || 20
        if (self.total_connections(connection.ip_addr) > max_connections)
          Global.logger.debug "Too many connections from #{connection.ip_addr}."
          connection.close_connection
          return
        end
        
        client = @client_factory.create_client(connection)
        @clients << client
        client.connected
        
        if (!client.is_web_client?)
          Global.dispatcher.queue_event ConnectionEstablishedEvent.new(client)
        end
      rescue Exception => e
        Global.logger.debug "Error establishing connection Error: #{e.inspect}. \nBacktrace: #{e.backtrace[0,10]}"
      end
    end
        
    # @engineinternal true
    def connection_closed(client)
      @clients.delete client
      Global.dispatcher.queue_event ConnectionClosedEvent.new(client)
      if (client.logged_in?)
        Global.dispatcher.queue_event CharDisconnectedEvent.new(client, client.char.id)
      end        
    end

    def lookup_hostname(ip)
      begin
        cache = @hostname_cache[ip]
        if (cache && (Time.now - cache["time"] < 60 * 60 * 12))
          return cache["hostname"]
        end

        hostname = ""
        Resolv::DNS.open do |dns|
          dns.timeouts = 1
          dns.attempts = 1
          host = dns.getname(ip)
          hostname = "#{host}"
          add_to_hostname_cache(ip, hostname)          
        end
        return hostname
      rescue Exception => e
        Global.logger.debug "Couldn't get hostname for #{ip} #{e}"
        add_to_hostname_cache(ip, "")
        return ""
      end
    end
    
    def add_to_hostname_cache(ip, hostname)
      entry = { "hostname" => hostname, "time" => Time.now }
      
      # Deleting and re-adding the key keeps the cache in time order, and allows us
      # to do the 'shift' below instead of having to search the whole cache for the
      # oldest key
      @hostname_cache.delete ip
      @hostname_cache[ip] = entry

      if @hostname_cache.size > 50
        @hostname_cache.shift 
      end
      entry
    end
    
    
  end
end