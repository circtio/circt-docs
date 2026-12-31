---
title: "Signals, widths and signed values"
tags:
  - basics
  - ruby
  - signals
---

Every hardware signal has a fixed number of bits, called its **width**. Ruby integers grow as needed, but a signal doesn't: if you add 255 and 1 and store the answer in eight bits, you get zero. This guide shows how to keep the bits you need and how to work with negative numbers.

<a id="split-a-carry-from-the-result"></a>

## Keep the carry from an addition

To avoid losing the top bit, add the numbers in nine bits and then split the answer into a byte and a carry. Save this as `byte_sum.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby byte_sum.rb`.

```ruby
require 'circt/dsl'

class ByteSum < CIRCT::Component
  input :left, width: 8
  input :right, width: 8
  output :byte, width: 8
  output :carry

  behavior do
    zero = lit(0, width: 1)
    total = local(:total, cat(zero, left) + cat(zero, right), width: 9)
    byte <= total[7..0]
    carry <= total[8]
  end
end

dut = ByteSum.new('adder')
dut.set_input(:left, 255)
dut.set_input(:right, 1)
dut.propagate
result = [dut.get_output(:carry), dut.get_output(:byte)]
raise 'lost carry' unless result == [1, 0]
puts "carry #{result[0]}, byte #{result[1]}"
```

```text
carry 1, byte 0
```

`cat` joins signals together, with the first argument in the highest position, so `cat(zero, left)` is the same number in nine bits. `local` names the nine-bit sum. The last two lines of `behavior` take bits 7 to 0 as the byte and bit 8 as the carry.

## Expression reference

This table gives the width of each expression before you assign it. Here `a` is `m` bits wide and `b` is `n` bits wide, and both are unsigned. If the destination is narrower than the expression, it keeps the low bits.

| Expression | Result |
| --- | --- |
| `a[i]`, `a[high..low]` | One bit, or a range that includes both ends. Bit 0 is the least significant. |
| `cat(a, b)`, `a.replicate(k)` | `m + n` bits or `k * m` bits |
| `a & b`, `a \| b`, `a ^ b`, `~a` | Bitwise AND, OR, XOR and inversion. The first three use the wider of the two widths. |
| `a + b`, `a - b` | The wider width plus one for addition, the wider width for subtraction |
| `a * b` | `m + n` bits |
| `a / b`, `a % b` | `m` bits. Dividing by zero gives zero. |
| `a << amount`, `a >> amount` | `m` bits. Widen first if you need to keep the high bits. |
| `reduce_and(a)`, `reduce_or(a)`, `reduce_xor(a)` | One bit: all bits set, any bit set, or an odd number of bits set |
| `a == b`, `a != b`, `a < b`, `a > b`, `a.ule(b)`, `a.uge(b)` | One bit. Use `ule` for "less than or equal", because `<=` on an output means assignment. |
| `mux(sel, a, b)` | `a` when the one-bit `sel` is high, otherwise `b`. Use the same width for both. |

<a id="signed-and-unsigned-interpretation"></a>

## Compare signed and unsigned values

A signal is only a pattern of bits, and it's the circuit that decides whether to read it as signed. The byte `0xFF` is 255 when unsigned, and −1 in two's complement, the usual encoding for negative numbers. The library's `Comparator` has a pin for choosing. This program compares the same two bytes both ways.

```ruby
require 'circt/components'
require 'circt/test'

cmp = CIRCT::HDL::Comparator.new('cmp')
CIRCT::Test.check(cmp, [
  { inputs: { a: 255, b: 1, signed_cmp: 0 }, outputs: { gt: 1, lt: 0 } },
  { inputs: { a: 255, b: 1, signed_cmp: 1 }, outputs: { gt: 0, lt: 1 } }
])
puts 'unsigned: 255 > 1', 'signed: -1 < 1'
```

```text
unsigned: 255 > 1
signed: -1 < 1
```

To make a signed value wider, use `CIRCT::HDL::SignExtend`, which copies the top bit into the new positions. For an unsigned value use `ZeroExtend`, which fills them with zeros. When testing, include values around `0x7F`, `0x80` and `0xFF`, since that is where the two readings differ. The [ALU example](../components/combinational-logic.md#read-the-carry-and-overflow-flags) shows why signed overflow and unsigned carry are separate flags.

## Shift or divide a negative number

There are two ways to halve a number, and they disagree for negative odd values. This component computes both. The methods `slt`, `sle`, `sgt` and `sge` compare two signals of equal width as signed numbers.

```ruby
require 'circt/dsl'
require 'circt/test'

class Scale < CIRCT::Component
  input :a, width: 8
  output :shifted, width: 8
  output :quotient, width: 8
  output :remainder, width: 8
  output :negative

  behavior do
    two = lit(2, width: 8)
    shifted <= a.shrs(lit(1, width: 8))
    quotient <= a.divs(two)
    remainder <= a.mods(two)
    negative <= a.slt(lit(0, width: 8))
  end
end

CIRCT::Test.check(Scale.new('scaler'), [
  { inputs: { a: 5 },
    outputs: { shifted: 2, quotient: 2, remainder: 1, negative: 0 } },
  { inputs: { a: 0xfb },
    outputs: { shifted: 0xfd, quotient: 0xfe, remainder: 0xff, negative: 1 } }
])
puts '-5 shifted right: -3', '-5 divided by 2:  -2 remainder -1'
```

```text
-5 shifted right: -3
-5 divided by 2:  -2 remainder -1
```

The second test uses the byte `0xfb`, which is −5. The arithmetic right shift copies the sign bit and gives −3 (`0xfd`). Signed division rounds toward zero, so it gives −2 (`0xfe`) with a remainder of −1 (`0xff`). Ruby's own integer division rounds down instead, so don't use it to work out the expected value. Testing at least one negative odd number will catch the difference.

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md)
