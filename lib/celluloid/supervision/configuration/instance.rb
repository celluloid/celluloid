module Celluloid
  module Supervision
    class Configuration
      # A single actor's (or actor-tree's) configuration: the raw options
      # Hash, plus the bookkeeping (state, dynamic accessors) around it.
      class Instance
        attr_accessor :configuration

        def initialize(configuration = {})
          @state = :initializing # :ready
          resync_accessors
          @configuration = configuration
          define(configuration) if configuration.any?
        end

        # The configuration Hash, minus the keys that shouldn't be exported
        # (see Configuration::REMOVE_AT_EXPORT).
        def export
          @configuration.reject { |k, _v| REMOVE_AT_EXPORT.include? k }
        end

        # Whether this instance's configuration is complete and valid.
        # Validating (with `fail`) transitions it to `:ready` on success.
        def ready?(fail = false)
          @state = :ready if @state != :ready && Configuration.valid?(@configuration, fail)
          @state == :ready
        end

        # Set this instance's configuration. Raises if it's already defined.
        def define(instance, fail = false)
          raise Configuration::Error::AlreadyDefined if ready? fail
          invoke_injection(:before_configuration)
          @configuration = Configuration.options(instance)
          ready?
        end

        # Register a proc to run at the given injection point.
        def injection!(key, proc)
          @configuration[:injections] ||= {}
          @configuration[:injections][key] = proc
        end

        # Intended to bulk-replace the registered injection procs.
        def injections!(_procs)
          @configuration[:injections] = proces
        end

        # Rebuild the dynamic accessor methods (mandatory/optional/plugins/
        # meta parameters, plus aliases) so they reflect the current
        # parameter set.
        def resync_accessors
          # methods for setting and getting the usual defaults
          Configuration.parameters(:mandatory, :optional, :plugins, :meta).each do |key|
            self.class.instance_eval do
              remove_method :"#{key}!" rescue nil # avoid warnings in tests
              define_method(:"#{key}!") { |value| @configuration[key] = value }
            end
            self.class.instance_eval do
              remove_method :"#{key}=" rescue nil # avoid warnings in tests
              define_method(:"#{key}=") { |value| @configuration[key] = value }
            end
            self.class.instance_eval do
              remove_method :"#{key}?" rescue nil # avoid warnings in tests
              define_method(:"#{key}?") { !@configuration[key].nil? }
            end
            self.class.instance_eval do
              remove_method :"#{key}" rescue nil # avoid warnings in tests
              define_method(:"#{key}") { @configuration[key] }
            end
          end

          Configuration.aliases.each do |_alias, _original|
            ["!", :"=", :"?", :""].each do |m|
              self.class.instance_eval do
                remove_method :"#{_alias}#{m}" rescue nil # avoid warnings in tests
                alias_method :"#{_alias}#{m}", :"#{_original}#{m}"
              end
            end
          end
          true
        end

        # Merge values into the configuration, in place.
        def merge!(values)
          @configuration = @configuration.merge(values)
        end

        # Merge values into the configuration, returning a new Hash.
        def merge(values)
          if values.is_a? Configuration
            @configuration.merge(values.configuration)
          elsif values.is_a? Hash
            @configuration.merge(values)
          else
            raise Error::Invalid
          end
        end

        # Whether the given key is present in the configuration.
        def key?(k)
          @configuration.key?(k)
        end

        # Set a value directly by key.
        def set(key, value)
          @configuration[key] = value
        end
        alias []= set

        # Get a value directly by key.
        def get(key)
          @configuration[key]
        end
        alias [] get

        # Remove a key from the configuration.
        def delete(k)
          @configuration.delete(k)
        end

        private

        def invoke_injection(_point)
          # de puts "injection? #{point}"
        end
      end
    end
  end
end
