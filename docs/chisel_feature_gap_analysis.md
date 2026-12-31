# Chisel HDL Feature Gap Analysis for RHDL

> [!NOTE]
> **This page has moved.** Read [Chisel HDL Feature Gap Analysis for RHDL](contributing/archive/chisel-review.md) instead.

This old address is kept so that existing links still work. If you followed a link to a section, find its new location in the table.

| Old section | New location |
| --- | --- |
| <a name="executive-summary"></a>Executive Summary | [Chisel HDL Feature Gap Analysis for RHDL · Executive Summary](contributing/archive/chisel-review.md#executive-summary) |
| <a name="1-type-system-enhancements"></a>1. Type System Enhancements | [Chisel HDL Feature Gap Analysis for RHDL · 1. Type System Enhancements](contributing/archive/chisel-review.md#1-type-system-enhancements) |
| <a name="11-aggregate-types-bundle-p0--implemented"></a>1.1 Aggregate Types: Bundle (P0) ✅ IMPLEMENTED | [Chisel HDL Feature Gap Analysis for RHDL · 1.1 Aggregate Types: Bundle (P0) ✅ IMPLEMENTED](contributing/archive/chisel-review.md#11-aggregate-types-bundle-p0--implemented) |
| <a name="12-aggregate-types-vec-p0--implemented"></a>1.2 Aggregate Types: Vec (P0) ✅ IMPLEMENTED | [Chisel HDL Feature Gap Analysis for RHDL · 1.2 Aggregate Types: Vec (P0) ✅ IMPLEMENTED](contributing/archive/chisel-review.md#12-aggregate-types-vec-p0--implemented) |
| <a name="13-mixedvec-p2"></a>1.3 MixedVec (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 1.3 MixedVec (P2)](contributing/archive/chisel-review.md#13-mixedvec-p2) |
| <a name="14-flipped-p1--implemented"></a>1.4 Flipped (P1) ✅ IMPLEMENTED | [Chisel HDL Feature Gap Analysis for RHDL · 1.4 Flipped (P1) ✅ IMPLEMENTED](contributing/archive/chisel-review.md#14-flipped-p1--implemented) |
| <a name="15-signed-types-sint-p1"></a>1.5 Signed Types (SInt) (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 1.5 Signed Types (SInt) (P1)](contributing/archive/chisel-review.md#15-signed-types-sint-p1) |
| <a name="2-control-flow-constructs"></a>2. Control Flow Constructs | [Chisel HDL Feature Gap Analysis for RHDL · 2. Control Flow Constructs](contributing/archive/chisel-review.md#2-control-flow-constructs) |
| <a name="21-whenelsewhenotherwise-p0"></a>2.1 when/elsewhen/otherwise (P0) | [Chisel HDL Feature Gap Analysis for RHDL · 2.1 when/elsewhen/otherwise (P0)](contributing/archive/chisel-review.md#21-whenelsewhenotherwise-p0) |
| <a name="22-switchis-p1"></a>2.2 switch/is (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 2.2 switch/is (P1)](contributing/archive/chisel-review.md#22-switchis-p1) |
| <a name="3-sequential-logic"></a>3. Sequential Logic | [Chisel HDL Feature Gap Analysis for RHDL · 3. Sequential Logic](contributing/archive/chisel-review.md#3-sequential-logic) |
| <a name="31-regnext--reginit--regenable-p1"></a>3.1 RegNext / RegInit / RegEnable (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 3.1 RegNext / RegInit / RegEnable (P1)](contributing/archive/chisel-review.md#31-regnext--reginit--regenable-p1) |
| <a name="32-shiftregister-utility-p2"></a>3.2 ShiftRegister Utility (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 3.2 ShiftRegister Utility (P2)](contributing/archive/chisel-review.md#32-shiftregister-utility-p2) |
| <a name="33-asynchronous-vs-synchronous-reset-p1"></a>3.3 Asynchronous vs Synchronous Reset (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 3.3 Asynchronous vs Synchronous Reset (P1)](contributing/archive/chisel-review.md#33-asynchronous-vs-synchronous-reset-p1) |
| <a name="34-multiple-clock-domains-p1"></a>3.4 Multiple Clock Domains (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 3.4 Multiple Clock Domains (P1)](contributing/archive/chisel-review.md#34-multiple-clock-domains-p1) |
| <a name="4-memories"></a>4. Memories | [Chisel HDL Feature Gap Analysis for RHDL · 4. Memories](contributing/archive/chisel-review.md#4-memories) |
| <a name="41-mem--syncreadmem-p1"></a>4.1 Mem / SyncReadMem (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 4.1 Mem / SyncReadMem (P1)](contributing/archive/chisel-review.md#41-mem--syncreadmem-p1) |
| <a name="42-memory-masking-p2"></a>4.2 Memory Masking (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 4.2 Memory Masking (P2)](contributing/archive/chisel-review.md#42-memory-masking-p2) |
| <a name="5-parameterization--generators"></a>5. Parameterization & Generators | [Chisel HDL Feature Gap Analysis for RHDL · 5. Parameterization & Generators](contributing/archive/chisel-review.md#5-parameterization--generators) |
| <a name="51-scala-level-generators-p0"></a>5.1 Scala-Level Generators (P0) | [Chisel HDL Feature Gap Analysis for RHDL · 5.1 Scala-Level Generators (P0)](contributing/archive/chisel-review.md#51-scala-level-generators-p0) |
| <a name="52-functional-collection-operations-p1"></a>5.2 Functional Collection Operations (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 5.2 Functional Collection Operations (P1)](contributing/archive/chisel-review.md#52-functional-collection-operations-p1) |
| <a name="53-elaboration-time-vs-hardware-time-p1"></a>5.3 Elaboration-Time vs Hardware-Time (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 5.3 Elaboration-Time vs Hardware-Time (P1)](contributing/archive/chisel-review.md#53-elaboration-time-vs-hardware-time-p1) |
| <a name="6-standard-library"></a>6. Standard Library | [Chisel HDL Feature Gap Analysis for RHDL · 6. Standard Library](contributing/archive/chisel-review.md#6-standard-library) |
| <a name="61-decoupledio--ready-valid-interface-p1"></a>6.1 DecoupledIO / Ready-Valid Interface (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 6.1 DecoupledIO / Ready-Valid Interface (P1)](contributing/archive/chisel-review.md#61-decoupledio--ready-valid-interface-p1) |
| <a name="62-queue-fifo-with-backpressure-p1"></a>6.2 Queue (FIFO with Backpressure) (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 6.2 Queue (FIFO with Backpressure) (P1)](contributing/archive/chisel-review.md#62-queue-fifo-with-backpressure-p1) |
| <a name="63-arbiter--rrarbiter-p1"></a>6.3 Arbiter / RRArbiter (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 6.3 Arbiter / RRArbiter (P1)](contributing/archive/chisel-review.md#63-arbiter--rrarbiter-p1) |
| <a name="64-counter-utility-p2"></a>6.4 Counter Utility (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 6.4 Counter Utility (P2)](contributing/archive/chisel-review.md#64-counter-utility-p2) |
| <a name="65-popcount--priorityencoder--ohtouint-p2"></a>6.5 PopCount / PriorityEncoder / OHToUInt (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 6.5 PopCount / PriorityEncoder / OHToUInt (P2)](contributing/archive/chisel-review.md#65-popcount--priorityencoder--ohtouint-p2) |
| <a name="7-connections--bulk-operations"></a>7. Connections & Bulk Operations | [Chisel HDL Feature Gap Analysis for RHDL · 7. Connections & Bulk Operations](contributing/archive/chisel-review.md#7-connections--bulk-operations) |
| <a name="71-bulk-connect--p1"></a>7.1 Bulk Connect (<>) (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 7.1 Bulk Connect (<>) (P1)](contributing/archive/chisel-review.md#71-bulk-connect--p1) |
| <a name="72--vs--vs--operators-p2"></a>7.2 := vs :>= vs :<= Operators (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 7.2 := vs :>= vs :<= Operators (P2)](contributing/archive/chisel-review.md#72--vs--vs--operators-p2) |
| <a name="73-dontcare-p1"></a>7.3 DontCare (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 7.3 DontCare (P1)](contributing/archive/chisel-review.md#73-dontcare-p1) |
| <a name="74-donttouch-p2"></a>7.4 dontTouch (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 7.4 dontTouch (P2)](contributing/archive/chisel-review.md#74-donttouch-p2) |
| <a name="8-verification--debug"></a>8. Verification & Debug | [Chisel HDL Feature Gap Analysis for RHDL · 8. Verification & Debug](contributing/archive/chisel-review.md#8-verification--debug) |
| <a name="81-chiseltest-framework-p1"></a>8.1 ChiselTest Framework (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 8.1 ChiselTest Framework (P1)](contributing/archive/chisel-review.md#81-chiseltest-framework-p1) |
| <a name="82-printf-debugging-p1"></a>8.2 Printf Debugging (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 8.2 Printf Debugging (P1)](contributing/archive/chisel-review.md#82-printf-debugging-p1) |
| <a name="83-formal-verification-p2"></a>8.3 Formal Verification (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 8.3 Formal Verification (P2)](contributing/archive/chisel-review.md#83-formal-verification-p2) |
| <a name="84-temporal-assertions-p2"></a>8.4 Temporal Assertions (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 8.4 Temporal Assertions (P2)](contributing/archive/chisel-review.md#84-temporal-assertions-p2) |
| <a name="9-blackbox--external-module-integration"></a>9. BlackBox / External Module Integration | [Chisel HDL Feature Gap Analysis for RHDL · 9. BlackBox / External Module Integration](contributing/archive/chisel-review.md#9-blackbox--external-module-integration) |
| <a name="91-blackbox-p1"></a>9.1 BlackBox (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 9.1 BlackBox (P1)](contributing/archive/chisel-review.md#91-blackbox-p1) |
| <a name="92-extmodule-with-parameters-p2"></a>9.2 ExtModule with Parameters (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 9.2 ExtModule with Parameters (P2)](contributing/archive/chisel-review.md#92-extmodule-with-parameters-p2) |
| <a name="10-advanced-features"></a>10. Advanced Features | [Chisel HDL Feature Gap Analysis for RHDL · 10. Advanced Features](contributing/archive/chisel-review.md#10-advanced-features) |
| <a name="101-layers-optional-debug-p2"></a>10.1 Layers (Optional Debug) (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 10.1 Layers (Optional Debug) (P2)](contributing/archive/chisel-review.md#101-layers-optional-debug-p2) |
| <a name="102-annotations-p2"></a>10.2 Annotations (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 10.2 Annotations (P2)](contributing/archive/chisel-review.md#102-annotations-p2) |
| <a name="103-diplomacy-soc-integration-p3"></a>10.3 Diplomacy (SoC Integration) (P3) | [Chisel HDL Feature Gap Analysis for RHDL · 10.3 Diplomacy (SoC Integration) (P3)](contributing/archive/chisel-review.md#103-diplomacy-soc-integration-p3) |
| <a name="104-chiselenum-p1"></a>10.4 ChiselEnum (P1) | [Chisel HDL Feature Gap Analysis for RHDL · 10.4 ChiselEnum (P1)](contributing/archive/chisel-review.md#104-chiselenum-p1) |
| <a name="11-firrtl--ir-features"></a>11. FIRRTL / IR Features | [Chisel HDL Feature Gap Analysis for RHDL · 11. FIRRTL / IR Features](contributing/archive/chisel-review.md#11-firrtl--ir-features) |
| <a name="111-intermediate-representation-p2"></a>11.1 Intermediate Representation (P2) | [Chisel HDL Feature Gap Analysis for RHDL · 11.1 Intermediate Representation (P2)](contributing/archive/chisel-review.md#111-intermediate-representation-p2) |
| <a name="112-custom-transforms-p3"></a>11.2 Custom Transforms (P3) | [Chisel HDL Feature Gap Analysis for RHDL · 11.2 Custom Transforms (P3)](contributing/archive/chisel-review.md#112-custom-transforms-p3) |
| <a name="priority-summary"></a>Priority Summary | [Chisel HDL Feature Gap Analysis for RHDL · Priority Summary](contributing/archive/chisel-review.md#priority-summary) |
| <a name="p0-critical---core-language"></a>P0 (Critical - Core Language) | [Chisel HDL Feature Gap Analysis for RHDL · P0 (Critical - Core Language)](contributing/archive/chisel-review.md#p0-critical---core-language) |
| <a name="p1-high---productivity"></a>P1 (High - Productivity) | [Chisel HDL Feature Gap Analysis for RHDL · P1 (High - Productivity)](contributing/archive/chisel-review.md#p1-high---productivity) |
| <a name="p2-medium---advanced"></a>P2 (Medium - Advanced) | [Chisel HDL Feature Gap Analysis for RHDL · P2 (Medium - Advanced)](contributing/archive/chisel-review.md#p2-medium---advanced) |
| <a name="p3-low---specialized"></a>P3 (Low - Specialized) | [Chisel HDL Feature Gap Analysis for RHDL · P3 (Low - Specialized)](contributing/archive/chisel-review.md#p3-low---specialized) |
| <a name="sources"></a>Sources | [Chisel HDL Feature Gap Analysis for RHDL · Sources](contributing/archive/chisel-review.md#sources) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
