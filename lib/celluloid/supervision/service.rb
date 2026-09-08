module Celluloid
  module Supervision
    # Top-level, per-actor-system supervision trees.
    module Service
      # The root of the actor system's supervision tree: supervises the
      # system's root-level services (see Actor::System::ROOT_SERVICES).
      class Root < Container
        class << self
          # Build (but don't deploy) the Configuration for the root tree.
          def define
            super({
              supervise: Celluloid.actor_system.root_configuration,
              as: :root_supervisor,
              accessors: [:root],
              branch: :root,
              type: self
            })
          end

          # Build and deploy a Configuration supervising the given instances
          # directly under the root branch.
          def deploy(instances)
            super(supervise: instances, branch: :root, as: :root, type: self)
          end
        end

        # Intended to resolve the actor system's root services tree.
        def provider
          Celluloid.root_services
        end
      end

      # The container for user-facing, publicly supervised services (as
      # opposed to the root system services). See Actor::System::ROOT_SERVICES.
      class Public < Container; end
    end
  end
end
