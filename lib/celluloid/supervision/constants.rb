module Celluloid
  module Supervision
    # TODO: Do not hard-code. Allow configurable values.
    INSTANCE_RETRY_WAIT = 3
    INSTANCE_RETRY_LIMIT = 5

    module Error
      class NoPublicService < Celluloid::Error; end
    end

    class Configuration
      module Error
        class AlreadyDefined < Celluloid::Error; end
        class InvalidSupervisor < Celluloid::Error; end
        class InvalidValues < Celluloid::Error; end
        class Incomplete < Celluloid::Error; end
        class Invalid < Celluloid::Error; end
      end

      # Using class variable so that parameters can be added by plugins.

      @@parameters = {

        mandatory: [:type],

        optional: %i[
          as
          args
          block
        ],

        # TODO: Move these into Behaviors.
        plugins: [
          # de :size,        # Supervision::Pool
          # de :routers,     # Supervision::Coordinator
          # de :supervises   # Supervision::Tree
        ],

        meta: %i[
          registry
          branch
          method
        ]
      }

      @@arity = {
        type: :args
      }

      @@aliases = {
        name: :as,
        kind: :type
        # de :pool => :size,   # TODO: Move into Behaviors.
        # de :supervise => :supervises
      }

      @@defaults = {}

      class << self
        # Snapshot the current parameters/aliases/arity as the defaults to
        # fall back to via #resync_parameters.
        def save_defaults
          @@defaults = {
            parameters: @@parameters.each_with_object({}) { |(k, v), p| p[k] = v.dup; },
            aliases: @@aliases.dup,
            arity: @@arity.dup
          }
        end

        # Reset parameters/aliases/arity back to the last saved defaults.
        def resync_parameters
          @@parameters = @@defaults[:parameters].each_with_object({}) { |(k, v), p| p[k] = v.dup; }
          @@aliases = @@defaults[:aliases].dup
          @@arity = @@defaults[:arity].dup
        end

        # The registered parameter names for the given categories
        # (:mandatory, :optional, :plugins, :meta).
        def parameters(*args)
          args.inject([]) { |parameters, p| parameters += @@parameters[p]; parameters }
        end

        # Register a new parameter name under the given category.
        def parameter!(key, value)
          @@parameters[key] << value unless @@parameters[key].include? value
        end

        # The Hash of parameter name => the key used to check its arity.
        def arity
          @@arity
        end

        # Register the arity-checked args key for a given parameter.
        def arity!(key, value)
          @@arity[key] = value
        end

        # The Hash of aliased parameter name => original parameter name.
        def aliases
          @@aliases
        end

        # Register an alias for an existing parameter name.
        def alias!(aliased, original)
          @@aliases[aliased] = original
        end
      end

      save_defaults
      resync_parameters

      # This was originally added for `#pool` and `PoolManager
      # `:before_initialize` was added to allow detecting `:size => N`
      # and turning that into a pool. Other uses could be for `coordinator`
      # appointing a `router` by detecting `:routers => N`, and many other uses.

      ################ These are applied inside Supervision::Member ################

      REMOVE_AT_EXPORT = %i[
        configuration
        behavior
      ].freeze

      INJECTIONS = %i[
        configuration
        before_initialization
        after_initialization
        before_start
        before_restart
      ].freeze
    end
  end
end
