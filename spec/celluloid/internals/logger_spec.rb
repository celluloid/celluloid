RSpec.describe Celluloid::Internals::Logger do
  before :each do
    Celluloid.logger = double
  end

  describe "#debug" do
    subject { -> { described_class.debug("debug message") } }
    context "when logger is nil" do
      before do
        Celluloid.logger = nil
      end
      it { is_expected.not_to raise_error }
    end

    context "when logger is a Logger object" do
      it do
        expect(Celluloid.logger).to receive(:debug).once
        subject.call
      end

      context "logging level is DEBUG" do
        before do
          Celluloid.logger = Logger.new(STDERR)
          Celluloid.logger.level = Logger::DEBUG
        end
        it { is_expected.to output.to_stderr_from_any_process }
      end

      context "logging level is INFO" do
        before do
          Celluloid.logger = Logger.new(STDERR)
          Celluloid.logger.level = Logger::INFO
        end
        it { is_expected.not_to output.to_stderr_from_any_process }
      end
    end
  end

  describe "#info" do
    subject { described_class.info("info message") }
    context "when logger is nil" do
      before do
        Celluloid.logger = nil
        expect { subject }.not_to raise_error
      end
      it { subject }
    end

    context "when logger is a Logger object" do
      before do
        expect(Celluloid.logger).to receive(:info).once
      end
      it { subject }
    end
  end

  describe "#warn" do
    subject { described_class.warn("warn message") }
    context "when logger is nil" do
      before do
        Celluloid.logger = nil
        expect { subject }.not_to raise_error
      end
      it { subject }
    end

    context "when logger is a Logger object" do
      before do
        expect(Celluloid.logger).to receive(:warn).once
      end
      it { subject }
    end
  end

  describe "#error" do
    subject { described_class.error("error message") }
    context "when logger is nil" do
      before do
        Celluloid.logger = nil
        expect { subject }.not_to raise_error
      end
      it { subject }
    end

    context "when logger is a Logger object" do
      before do
        expect(Celluloid.logger).to receive(:error).once
      end
      it { subject }
    end
  end

  # TODO
  describe "#crash" do
    let(:exception) { double }
    before do
      allow(exception).to receive(:backtrace).and_return(["Backtrace lines", "message"])
    end
    subject { described_class.crash("crash message", exception) }

    context "when logger is nil" do
      before do
        Celluloid.logger = nil
        expect { subject }.not_to raise_error
      end
      xit { subject }
    end

    context "when logger is a Logger object" do
      before do
        expect(Celluloid.logger).to receive(:error).once
      end
      xit { subject }
    end
  end

  # TODO
  describe "#with_backtrace" do
    subject { described_class.with_backtrace("backtrace") }

    context "when logger is nil" do
      before do
        Celluloid.logger = nil
        expect { subject }.not_to raise_error
      end
      xit { is_expected.to be_nil }
    end

    context "when logger is a Logger object" do
      let(:with_backtrace) { instance_double(Celluloid::Internals::Logger::WithBacktrace) }
      before do
        expect(Celluloid::Internals::Logger::WithBacktrace).to receive(:new).and_return(with_backtrace)
      end
      xit "is expected to yield object"
    end

    context "when logger is set" do
      it "yields a WithBacktrace decorator" do
        expect { |b| described_class.with_backtrace("backtrace", &b) }
          .to yield_with_args(an_instance_of(described_class::WithBacktrace))
      end
    end
  end

  describe Celluloid::Internals::Logger::WithBacktrace do
    subject(:decorator) { described_class.new("the backtrace") }

    describe "#decorate" do
      it "appends the backtrace to the given string" do
        expect(decorator.decorate("oops")).to eq("oops\n\tthe backtrace")
      end
    end

    describe "#debug" do
      it "sends the decorated string to Celluloid.logger" do
        expect(Celluloid.logger).to receive(:debug).with("oops\n\tthe backtrace")
        decorator.debug("oops")
      end
    end

    describe "#info" do
      it "sends the decorated string to Celluloid.logger" do
        expect(Celluloid.logger).to receive(:info).with("oops\n\tthe backtrace")
        decorator.info("oops")
      end
    end

    describe "#warn" do
      it "sends the decorated string to Celluloid.logger" do
        expect(Celluloid.logger).to receive(:warn).with("oops\n\tthe backtrace")
        decorator.warn("oops")
      end
    end

    describe "#error" do
      it "sends the decorated string to Celluloid.logger" do
        expect(Celluloid.logger).to receive(:error).with("oops\n\tthe backtrace")
        decorator.error("oops")
      end
    end
  end

  describe "#exception_handler" do
    before do
      @original_handlers = described_class.instance_variable_get(:@exception_handlers)
      described_class.instance_variable_set(:@exception_handlers, @original_handlers.dup)
    end

    after do
      described_class.instance_variable_set(:@exception_handlers, @original_handlers)
    end

    it "registers the given block and returns nil" do
      handlers = described_class.instance_variable_get(:@exception_handlers)
      result = described_class.exception_handler { |ex| ex }

      expect(handlers.last).to be_a(Proc)
      expect(result).to be_nil
    end
  end

  describe "#format_exception" do
    it "includes the backtrace when the exception has one" do
      exception = begin
                    raise "boom"
                  rescue => ex
                    ex
                  end

      formatted = described_class.format_exception(exception)

      expect(formatted).to start_with("RuntimeError: boom")
      expect(formatted).to include(exception.backtrace.first)
    end

    it "notes an empty backtrace when the exception has none" do
      exception = RuntimeError.new("boom")
      allow(exception).to receive(:backtrace).and_return(nil)

      formatted = described_class.format_exception(exception)

      expect(formatted).to include("EMPTY BACKTRACE")
    end
  end
end
