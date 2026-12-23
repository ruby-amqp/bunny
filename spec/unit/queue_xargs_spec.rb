require "spec_helper"

describe Bunny::Queue::XArgs do
  it "defines MAX_LENGTH as the x-max-length argument name" do
    expect(described_class::MAX_LENGTH).to eq("x-max-length")
  end

  it "encodes MAX_LENGTH as the x-max-length table key" do
    encoded = AMQ::Protocol::Table.encode({described_class::MAX_LENGTH => 1000})
    expect(AMQ::Protocol::Table.decode(encoded)).to eq({"x-max-length" => 1000})
  end
end
