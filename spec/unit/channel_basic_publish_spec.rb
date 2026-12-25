require "spec_helper"

describe Bunny::Channel do
  let(:session) { Bunny.new(host: "127.0.0.1", port: 65_534, logger: Logger.new(IO::NULL)) }
  let(:ch) { described_class.new(session, 1) }

  let(:delivery_modes) { [] }

  before do
    ch.instance_variable_set(:@status, :open)
    allow(session).to receive(:send_frameset)
    allow(AMQ::Protocol::Basic::Publish).to receive(:encode) { |*args| delivery_modes << args[2][:delivery_mode] }
  end

  describe "#basic_publish" do
    it "does not modify the options hash it is given" do
      opts = {persistent: false, type: "a.type"}
      ch.basic_publish("payload", "exchange", "key", opts)

      expect(opts).to eq({persistent: false, type: "a.type"})
    end

    it "accepts a frozen options hash" do
      ch.basic_publish("payload", "exchange", "key", {persistent: false}.freeze)

      expect(delivery_modes).to eq([1])
    end

    it "respects a changed :persistent option when the options hash is reused" do
      opts = {persistent: true}
      ch.basic_publish("payload", "exchange", "key", opts)
      opts[:persistent] = false
      ch.basic_publish("payload", "exchange", "key", opts)

      expect(delivery_modes).to eq([2, 1])
    end
  end
end
