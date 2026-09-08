RSpec.describe Celluloid::Supervision::Configuration do
  class ValidationTestActor
    include Celluloid
  end

  describe(".valid?") do
    it("raises Error::Incomplete for a missing mandatory key when fails is true") do
      expect {
        described_class.valid?({}, true)
      }.to raise_exception(
        Celluloid::Supervision::Configuration::Error::Incomplete,
        /Missing `:.*` in supervision configuration/
      )
    end

    it("returns false, without raising, for an arity mismatch when fails is false") do
      expect(
        described_class.valid?({ type: ValidationTestActor, args: [:unexpected] }, false)
      ).to be_falsey
    end
  end
end
