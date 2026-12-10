module AresMUSH
  class Character < Ohm::Model
    include ObjectModel
    include FindByName
    
    attribute :name
    attribute :name_upcase
    attribute :alias
    attribute :alias_upcase
    attribute :color_mode, :default => "FANSI"
    attribute :screen_reader, :type => DataType::Boolean, :default => false
    attribute :ascii_mode_enabled, :type => DataType::Boolean, :default => false
    attribute :emoji_enabled, :type => DataType::Boolean, :default => true
    attribute :is_statue
    attribute :password_hash

    attribute :shortcuts, :type => DataType::Hash, :default => {}

    # DEPRECATED - use color_mode instead
    attribute :fansi_on

    index :name_upcase
    index :alias_upcase
    
    reference :room, "AresMUSH::Room"
    reference :handle, "AresMUSH::Handle"
    reference :read_tracker, "AresMUSH::ReadTracker"
    
    collection :blocks, "AresMUSH::BlockRecord", :owner
    
    set :roles, "AresMUSH::Role"
    
    before_save :save_upcase
    before_delete :engine_on_delete
    
    def is_statue?
      self.is_statue
    end
    
    # -----------------------------------
    # CLASS METHODS
    # -----------------------------------
    
    def self.find_any_by_name(name_or_id)
      return [] if name_or_id.blank?
            
      if (name_or_id.start_with?("#"))
        return find_any_by_id(name_or_id.upcase)
      end
      
      found = find(name_upcase: name_or_id.upcase).union(alias_upcase: name_or_id.upcase).to_a
      return found if found.any?
      
      found = Character.all.select { |c| c.name_upcase.start_with?(name_or_id.upcase) }
      if (found.count == 1)
        return found
      else
        return []
      end
    end

    def self.find_one_by_name(name_or_id)
      return nil if name_or_id.blank?
         
      char = Character[name_or_id]
      return char if char
      
      find_any_by_name(name_or_id).first
    end
    
    def self.found?(name)
      !!find_one_by_name(name)
    end
  
    # The engine doesn't enforce name checking, but the a plugin can override this.
    # Just be sure not to have multiple plugins trying to redefine this same method.
    def self.check_name(name)
      nil
    end
    
    def self.find_by_handle(handle)
      Handle.find_any_by_name(handle.name).map { |h| h.character }
    end

    def self.is_alt?(char1, char2)
      return false if !char1 || !char2
      return true if char1.name == char2.name
      return false if !char1.handle
      return false if !char2.handle
      char1.handle.name == char2.handle.name
    end
    
    # -----------------------------------
    # INSTANCE METHODS
    # -----------------------------------
    
    def compare_password(entered_password)
      hash = BCrypt::Password.new(self.password_hash)
      hash == entered_password
    end
    
    def self.hash_password(password)
      BCrypt::Password.create(password)
    end
    
    def change_password(raw_password)
      self.update(password_hash: Character.hash_password(raw_password))
    end

    def self.check_password(password)
      return t('validation.password_too_short') if (password.length < 8)
      return t('validation.password_cant_have_equals') if (password.include?("="))
      return t('validation.password_too_long') if (password.length > 64)
      return nil
    end
    
    def self.dbref_prefix
      "C"
    end
    
    def has_role?(name_or_role)
      return false if !self.roles
      
      if (name_or_role.class == Role)
        role = name_or_role
      else
        role = Role.find_one_by_name(name_or_role)
      end
      return false if !role
      self.roles.include?(role)
    end
        
    def has_any_role?(names)
      if (!names.respond_to?(:any?))
        has_role?(names)
      else
        names.any? { |n| has_role?(n) }
      end
    end
    
    def name_and_alias
      if (self.alias.blank?)
        name
      else
        "#{name} (#{self.alias})"
      end
    end
    
    def ooc_name
      if (self.handle)
        display_name = "#{self.name} (@#{self.handle.name})"
      else
        display_name = self.name
      end
      
      return display_name
    end  
    
    def is_blocked?(target, block_type)
      return false if !target
      
      self.blocks.select { |b| b.block_type == block_type }
         .any? { |b| b.blocked == target }
    end
    
    def delete_blocks
      self.blocks.each { |b| b.destroy }
      BlockRecord.all.select { |b| b.blocked == self }.each { |b| b.destroy }
    end    
    
    def self.random_link_code
      SecureRandom. alphanumeric(20)
    end 
    
    def get_or_create_read_tracker
      return self.read_tracker if self.read_tracker
      tracker = ReadTracker.create(character: self)
      self.update(read_tracker: tracker)
      return tracker
    end  

    def alt_of?(other_char)
      Character.is_alt?(self, other_char)
    end

    # -----------------------------------
    # CALLBACKS
    # -----------------------------------
    
    def save_upcase
      self.name_upcase = self.name ? self.name.upcase : nil
      self.alias_upcase = self.alias ? self.alias.upcase : nil
    end
    
    def engine_on_delete
      if self.read_tracker
        self.read_tracker.delete
      end
      
      if self.handle
        self.handle.delete
      end
      
      self.delete_blocks
    end
    
    
  end
end