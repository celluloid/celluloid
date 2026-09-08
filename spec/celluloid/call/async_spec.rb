RSpec.describe Celluloid::Call::Async, actor_system: :global do
  it "logs and swallows AbortError raised during dispatch instead of crashing the actor" do
    actor = CallExampleActor.new
    logger = Specs::FakeLogger.current
    logger.define_singleton_method(:format_exception) { |ex| ex.to_s }

    expect(logger).to receive(:debug).with(/async call `actual_method` aborted!/)
    actor.async.actual_method("with too many arguments")
    sleep Specs::TIMER_QUANTUM * 2

    expect(actor).to be_alive
  end
end
