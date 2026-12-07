

require "aresmush"

module AresMUSH

  describe ClientMonitor do
    include GlobalTestHelper
   
    before do
      stub_global_objects
      
      @factory = double(ClientFactory).as_null_object
      @client_monitor = ClientMonitor.new(@factory)

      # Set up a couple of test clients
      @client1 = double(Client).as_null_object
      @client2 = double(Client).as_null_object
      @client_monitor.clients << @client1
      @client_monitor.clients << @client2
      allow(@client1).to receive(:is_web_client?) { false }
      allow(@client2).to receive(:is_web_client?) { false }
    end
    
    describe :emit_all do
      it "should notify all the clients" do
        expect(@client1).to receive(:emit).with("Hi")
        expect(@client2).to receive(:emit).with("Hi")
        @client_monitor.emit_all "Hi"
      end
    end

    
    describe :emit_all_ooc do
      it "should emit ooc to all the clients matching the specified trigger block" do
        expect(@client1).to receive(:emit_ooc).with("Hi")
        expect(@client2).to_not receive(:emit_ooc)
        @client_monitor.emit_all_ooc "Hi" do |c|
          c == @client1
        end
      end
      
      it "should not emit to a web client" do
        allow(@client2).to receive(:is_web_client?) { true }
        expect(@client1).to receive(:emit_ooc).with("Hi")
        expect(@client2).to_not receive(:emit_ooc)
        @client_monitor.emit_all_ooc "Hi" do |c|
          true
        end
      end
    end    

    describe :connection_closed do
      it "should remove the client from the list" do
        allow(dispatcher).to receive(:queue_event)
        @client_monitor.connection_closed(@client1)
        expect(@client_monitor.clients).to eq [@client2]
      end
      
      it "should notify the dispatcher of an anonymous client disconnected" do
        allow(@client1).to receive(:logged_in?) { false }
        expect(dispatcher).to receive(:queue_event) do |event|
          expect(event.class).to eq ConnectionClosedEvent
          expect(event.client).to eq @client1
        end
        @client_monitor.connection_closed(@client1)
      end

      it "should notify the dispatcher of a client disconnected with a char logged in" do
        allow(@client1).to receive(:logged_in?) { true }
        expect(dispatcher).to receive(:queue_event) do |event|
          expect(event.class).to eq ConnectionClosedEvent
          expect(event.client).to eq @client1
        end
        expect(dispatcher).to receive(:queue_event) do |event|
          expect(event.class).to eq CharDisconnectedEvent
          expect(event.client).to eq @client1
        end
        @client_monitor.connection_closed(@client1)
      end
    end
    
    describe :connection_established do
      before do
        @client3 = double(Client)
        @connection = double(Connection)

        allow(@connection).to receive(:ip_addr) { "123.45.678" }
        allow(@client_monitor).to receive(:total_connections).with("123.45.678") { 0 }


        allow(Global).to receive(:read_config).with("sites", "max_connections") { 5 }
      end

      describe :success do
        before do
          allow(dispatcher).to receive(:queue_event)
          allow(@client3).to receive(:is_web_client?) { false }
          allow(@client3).to receive(:connected)
        end
        
        it "should create a client" do
          expect(@factory).to receive(:create_client).with(@connection) { @client3 }
          @client_monitor.connection_established(@connection)
        end

        it "should add the client to the list" do
          allow(@factory).to receive(:create_client) { @client3 }
          @client_monitor.connection_established(@connection)
          expect(@client_monitor.clients).to include @client3
        end

        it "should tell the client it has connected" do
          allow(@factory).to receive(:create_client) { @client3 }
          expect(@client3).to receive(:connected)
          @client_monitor.connection_established(@connection)
        end
        
        it "should notify the dispatcher for a game client" do
          allow(@factory).to receive(:create_client) { @client3 }
          expect(dispatcher).to receive(:queue_event) do |event|
            expect(event.class).to eq ConnectionEstablishedEvent
            expect(event.client).to eq @client3
          end
          expect(Global.logger).to_not receive(:debug)
          @client_monitor.connection_established(@connection)
        end
      
        it "should NOT notify the dispatcher for a web client" do
          allow(@factory).to receive(:create_client) { @client3 }
          allow(@client3).to receive(:is_web_client?) { true }
          expect(dispatcher).to_not receive(:queue_event)
          @client_monitor.connection_established(@connection)
        end
      end
      
      it "should reject too many connections" do
        expect(@client_monitor).to receive(:total_connections).with("123.45.678") { 20 }
        expect(@factory).to_not receive(:create_client)
        expect(dispatcher).to_not receive(:queue_event)
        expect(@connection).to receive(:close_connection)
        @client_monitor.connection_established(@connection)
      end
    end
    
    describe :logged_in_clients do
      it "should count logged in people" do
        client3 = double
        allow(client3).to receive(:is_web_client?) { false }
        allow(@client1).to receive(:logged_in?) { false }
        allow(@client2).to receive(:logged_in?) { true }
        allow(client3).to receive(:logged_in?) { true }
        @client_monitor.clients << client3
        expect(@client_monitor.logged_in_clients).to eq [@client2, client3]
      end
      
      it "should not count web clients" do
        client3 = double
        allow(client3).to receive(:is_web_client?) { false }
        allow(@client1).to receive(:logged_in?) { false }
        allow(@client2).to receive(:logged_in?) { true }
        allow(client3).to receive(:logged_in?) { false }
        @client_monitor.clients << client3
        expect(@client_monitor.logged_in_clients).to eq [@client2]
      end
    end
    
    describe :find_game_client do
      it "should find a client with a matching character" do
        char = double
        allow(char).to receive(:id) { 123 }
        allow(@client1).to receive(:char_id) { 123 }
        expect(@client_monitor.find_game_client(char)).to eq @client1
      end
      
      it "should return nil if no client found" do
        char = double
        allow(char).to receive(:id) { 123 }
        allow(@client1).to receive(:char_id) { 456 }
        expect(@client_monitor.find_game_client(char)).to eq nil
      end
      
      it "should not find a web client" do
        char = double
        allow(char).to receive(:id) { 123 }
        allow(@client1).to receive(:char_id) { 123 }
        allow(@client1).to receive(:is_web_client?) { true }
        expect(@client_monitor.find_game_client(char)).to eq nil
      end
      
    end
    
    describe :find_web_client do
      it "should find a client with a matching character" do
        char = double
        allow(char).to receive(:id) { 123 }
        allow(@client1).to receive(:char_id) { 123 }
        allow(@client1).to receive(:is_web_client?) { true }
        expect(@client_monitor.find_web_client(char)).to eq @client1
      end
      
      it "should return nil if no client found" do
        char = double
        allow(char).to receive(:id) { 123 }
        allow(@client1).to receive(:char_id) { 456 }
        expect(@client_monitor.find_web_client(char)).to eq nil
      end
      
      it "should not find a game client" do
        char = double
        allow(char).to receive(:id) { 123 }
        allow(@client1).to receive(:char_id) { 123 }
        allow(@client1).to receive(:is_web_client?) { false }
        expect(@client_monitor.find_web_client(char)).to eq nil
      end
    end
    
    
    describe :lookup_hostname do 
      before do
        @dns_stub = double("DNS stub")
        allow(@dns_stub).to receive(:timeouts=)
        allow(@dns_stub).to receive(:attempts=)
        @ip = "123.45.678.9"
      end
      
      it "should call resolv with a single 1-sec timeout" do
        expect(@dns_stub).to receive(:timeouts=).with(1)
        expect(@dns_stub).to receive(:attempts=).with(1)
        expect(@dns_stub).to receive(:getname).with(@ip) { "example.com" }
        expect(Resolv::DNS).to receive(:open).and_yield(@dns_stub)
        expect(@client_monitor.lookup_hostname(@ip)).to eq "example.com"
      end
      
      it "should not call resolv if IP was already recently cached" do
        @client_monitor.hostname_cache[@ip] = { "hostname" => "example.com", "time" => Time.now - (60*60*5)}
        expect(Resolv::DNS).to_not receive(:open)
        expect(@client_monitor.lookup_hostname(@ip)).to eq "example.com"
      end
      
      it "should still call resolv if IP cache value is old" do
        @client_monitor.hostname_cache[@ip] = { "hostname" => "example.com", "time" => Time.now - (60*60*13)}
        expect(@dns_stub).to receive(:getname).with(@ip) { "newexample.com" }
        expect(Resolv::DNS).to receive(:open).and_yield(@dns_stub)
        expect(@client_monitor.lookup_hostname(@ip)).to eq "newexample.com"
      end
      
      it "should add a new lookup to the cache" do       
        expect(@dns_stub).to receive(:getname).with(@ip) { "example.com" }
        expect(Resolv::DNS).to receive(:open).and_yield(@dns_stub)
        expect(@client_monitor.lookup_hostname(@ip)).to eq "example.com"
        cache = @client_monitor.hostname_cache[@ip]
        expect(cache["hostname"]).to eq "example.com"
        expect(Time.now - cache["time"]).to be < 2
      end
      
      it "should replace an old lookup in the cache" do       
        @client_monitor.hostname_cache[@ip] = { "hostname" => "example.com", "time" => Time.now - (60*60*13)}
        expect(@dns_stub).to receive(:getname).with(@ip) { "newexample.com" }
        expect(Resolv::DNS).to receive(:open).and_yield(@dns_stub)
        expect(@client_monitor.lookup_hostname(@ip)).to eq "newexample.com"
        cache = @client_monitor.hostname_cache[@ip]
        expect(cache["hostname"]).to eq "newexample.com"
        expect(Time.now - cache["time"]).to be < 2
      end
    end
  end
end
