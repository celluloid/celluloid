module Celluloid
  module Supervision
    # Describes one or more actors (or trees of actors) to be supervised,
    # and resolves/deploys them onto a provider (a Container or similar).
    class Configuration
      class << self
        # Build a new Configuration from options and immediately deploy it.
        def deploy(options = {})
          define(options).deploy
        end

        # Build a new Configuration from options, without deploying it.
        def define(options = {})
          new(options)
        end
      end

      extend Forwardable

      def_delegators :current_instance,
                     :delete,
                     :key?,
                     :set,
                     :get,
                     :[],
                     :[]=,
                     :injection!,
                     :injections!

      attr_accessor :instances

      def initialize(options = {})
        @instances = [Instance.new]
        @branch = :services
        @i = 0 # incrementer of instances in this branch
        resync_accessors
        @configuration = options

        if options.is_a? Hash
          options[:configuration] ||= Container::Behavior.configure(options)
          @configuration = instance_eval(&options[:configuration])
          @supervisor ||= @configuration.fetch(:supervisor, :"Celluloid.services")
        end
        @supervisor ||= :"Celluloid.services"

        define(@configuration) if (@configuration.is_a?(Hash) || @configuration.is_a?(Array)) && @configuration.any?
      end

      # Resolve (and memoize) the actual object that will supervise the
      # configured instances: a Hash spins up a new instance of its `:type`,
      # a Symbol is resolved to a constant, a Class is run, and anything
      # already responding to `#supervise` is used as-is.
      def provider
        @provider ||= if @supervisor.is_a? Hash
                        @supervisor[:type].run!(@supervisor)
                      elsif @supervisor.is_a? Symbol
                        @supervisor = Object.module_eval(@supervisor.to_s)
                        provider
                      elsif @supervisor.is_a? Class
                        @supervisor.run!
                      elsif @supervisor.respond_to? :supervise
                        @supervisor
                      else
                        raise Error::InvalidSupervisor
                      end
      end

      # Define (if given options) and hand every configured instance off to
      # the provider, returning the provider.
      def deploy(options = {})
        define(options) if options.any?
        @instances.each do |instance|
          provider.add instance.merge(branch: @branch)
        end
        provider
      end

      # The number of instances configured so far.
      def count
        @instances.count
      end

      # Iterate over the configured instances.
      def each(&block)
        @instances.each(&block)
      end

      # Rebuild the dynamic accessor methods (mandatory/optional/plugins/meta
      # parameters, plus aliases) so they reflect the current parameter set.
      def resync_accessors
        # methods for setting and getting the usual defaults
        Configuration.parameters(:mandatory, :optional, :plugins, :meta).each do |key|
          [:"#{key}!", :"#{key}="].each do |m|
            self.class.instance_eval do
              remove_method :"#{m}" rescue nil # avoid warnings in tests
              define_method(m) { |p| current_instance.send(m, p) }
            end
          end
          [:"#{key}?", :"#{key}"].each do |m|
            self.class.instance_eval do
              remove_method :"#{m}" rescue nil # avoid warnings in tests
              define_method(m) { current_instance.send(m) }
            end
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
      end

      # Merge values into the current instance's configuration, in place.
      def merge!(values)
        if values.is_a?(Configuration) || values.is_a?(Hash)
          current_instance.merge!(values)
        else
          raise Error::Invalid
        end
      end

      # Merge values into the current instance's configuration, returning a
      # new Hash rather than mutating anything.
      def merge(values)
        if values.is_a?(Configuration) || values.is_a?(Hash)
          current_instance.merge(values)
        else
          raise Error::Invalid
        end
      end

      # Export the configuration(s) as plain Hash(es).
      def export
        return current_instance.to_hash if @i == 0
        @instances.map(&:export)
      end

      # Whether an instance with the given `:as` name is already configured.
      def include?(name)
        @instances.map(&:name).include? name
      end

      # Configure one instance (or, given an Array, each of several
      # instances). Retries under a new instance slot if `:as` collides
      # with an already-defined (and thus immutable) instance.
      def define(configuration, fail = false)
        if configuration.is_a? Array
          configuration.each { |c| define(c, fail) }
        else
          unless include? configuration[:as]
            begin
              current_instance.define(configuration, fail)
            rescue Error::AlreadyDefined
              increment
              retry
            end
          end
        end
        self
      end

      # Advance to the next instance slot in the current branch.
      def increment
        @i += 1
      end
      alias another increment

      # Define and immediately supervise the given configuration.
      def add(options)
        define(options)
        provider.supervise options if Configuration.valid? options
      end

      # Shut down the resolved provider.
      def shutdown
        @provider.shutdown
      end

      private

      def current_instance
        @instances[@i] ||= Instance.new
      end

      def invoke_injection(_point)
        # de puts "injection? #{point}"
      end
    end
  end
end
