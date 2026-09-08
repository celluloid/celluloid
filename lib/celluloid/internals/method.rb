module Celluloid
  module Internals
    # Method handles that route through an actor proxy
    class Method
      def initialize(proxy, name)
        raise NoMethodError, "undefined method `#{name}'" unless proxy.respond_to? name

        @proxy = proxy
        @name = name
        @klass = @proxy.class
      end

      # The arity of the wrapped method
      def arity
        @proxy.method_missing(:method, @name).arity
      end

      # The name of the wrapped method
      def name
        @proxy.method_missing(:method, @name).name
      end

      # The parameters of the wrapped method
      def parameters
        @proxy.method_missing(:method, @name).parameters
      end

      # Invoke the wrapped method on the actor
      def call(*args, &block)
        @proxy.__send__(@name, *args, &block)
      end

      # String representation of this method handle
      def inspect
        "#<Celluloid::Internals::Method #{@klass}##{@name}>"
      end
    end
  end
end
