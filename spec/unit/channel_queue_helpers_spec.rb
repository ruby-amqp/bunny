require "spec_helper"

describe Bunny::Channel do
  let(:session) { Bunny.new(host: "127.0.0.1", port: 65_534, logger: Logger.new(IO::NULL)) }
  let(:ch) { described_class.new(session, 1) }

  before do
    allow(ch).to receive(:durable_queue) { |name, type, opts| opts }
  end

  describe "#delayed_queue" do
    it "does not modify the arguments hash it is given" do
      args = {"x-max-length" => 10}
      opts = ch.delayed_queue("q", arguments: args, delayed_retry_type: "failed", delayed_retry_min: 100, delayed_retry_max: 1000)

      expect(args).to eq({"x-max-length" => 10})
      expect(opts[:arguments]).to eq({
        "x-max-length" => 10,
        "x-delayed-retry-type" => "failed",
        "x-delayed-retry-min" => 100,
        "x-delayed-retry-max" => 1000
      })
    end

    it "accepts a frozen arguments hash" do
      opts = ch.delayed_queue("q", arguments: {"x-max-length" => 10}.freeze, delayed_retry_min: 100)

      expect(opts[:arguments]).to eq({"x-max-length" => 10, "x-delayed-retry-min" => 100})
    end
  end

  describe "#jms_queue" do
    it "does not modify the arguments hash it is given" do
      args = {"x-max-length" => 10}
      opts = ch.jms_queue("q", arguments: args, selector_fields: ["region"], selector_field_max_bytes: 64)

      expect(args).to eq({"x-max-length" => 10})
      expect(opts[:arguments]).to eq({
        "x-max-length" => 10,
        "x-selector-fields" => ["region"],
        "x-selector-field-max-bytes" => 64
      })
    end

    it "accepts a frozen arguments hash" do
      opts = ch.jms_queue("q", arguments: {"x-max-length" => 10}.freeze, selector_fields: ["*"])

      expect(opts[:arguments]).to eq({"x-max-length" => 10, "x-selector-fields" => ["*"]})
    end
  end
end
