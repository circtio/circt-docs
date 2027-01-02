# frozen_string_literal: true

# Run with no arguments for pure Ruby, or supply the name of a compiled backend.
backend = ARGV.fetch(0, 'ruby').to_sym
require 'circt' unless backend == :ruby
require 'circt/components'
require 'circt/test'

class BufferedAdder < CIRCT::Component
  clocked!
  parameter :bits, default: 8
  io :requests, -> { flipped(decoupled(bundle(a: uint(bits), b: uint(bits)))) }
  io :results, -> { decoupled(uint(bits + 1)) }

  behavior do
    fifo = instance(:buffer, CIRCT::IP::Queue, entries: 1, type: uint(bits + 1), pipe: true)
    requests.ready <= fifo.enq.ready
    fifo.enq.valid <= requests.valid
    fifo.enq.bits <= requests.bits.a.add_full(requests.bits.b)
    results <= fifo.deq
  end
end

[4, 8].each do |bits|
  CIRCT::Test.simulate(BufferedAdder, backend: backend, parameters: {bits: bits}) do |dut|
    # Fill the single slot while the consumer is stalled.
    dut.poke(:results, ready: false)
    dut.poke(:requests, valid: true, bits: {a: (1 << bits) - 1, b: 1})
    dut.expect([:requests, :ready], true)
    dut.step
    # Change the input. The buffered sum must stay put under backpressure.
    dut.poke(:requests, valid: true, bits: {a: 2, b: 3})
    dut.expect([:requests, :ready], false)
    dut.expect_partial(:results, valid: true, bits: 1 << bits)
    dut.step
    # Consume the first result and replace it on the same clock edge.
    dut.poke(:results, ready: true)
    dut.expect([:requests, :ready], true)
    dut.expect_partial(:results, valid: true, bits: 1 << bits)
    dut.step
    dut.poke([:requests, :valid], false)
    dut.expect_partial(:results, valid: true, bits: 5)
    dut.step
    dut.expect([:results, :valid], false)
    puts "#{backend} verified #{bits}-bit operands, carry and backpressure"
  end
end
