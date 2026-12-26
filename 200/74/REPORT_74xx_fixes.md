# 74xx library: fixes and verification

Folder: `resources/components/74/74/`
Started: 2026-12-21 (from `~/simulide_74xx_bugs/REPORT_74xx_modified_chips.md`)
Last updated: 2026-12-23

Status keys:
- **Bench**: headless scripted test (SimulIDE 2.1.0-RC1, `build_L64`), results below. A chip that passes its bench counts as **tested**.
- **GUI**: confirmation by hand in the full GUI (not required for "tested"; "pending" = not confirmed yet).

---

## 1. Chips fixed

| Chip | Problem | Fix | Bench (tested) | GUI (confirmation) |
|---|---|---|---|---|
| 7401 | DIP pinout was the 7400 layout (A B Y) | 7402 layout: 1Y 1A 1B 2Y 2A 2B GND 3A 3B 3Y 4A 4B 4Y VCC (confirmed with datasheet) | OK: NAND 1,1,1,0 | OK |
| 7403 | 4 × `Or Gate` inverted = OC **NOR**; DIP pinout was the 7402 layout | 4 × `And Gate` inverted, open-collector (NAND); 7400 pinout: 1A 1B 1Y 2A 2B 2Y GND 3Y 3A 3B 4Y 4A 4B VCC (TI SN74HC03) | OK: 1,1,1,0 (was 1,0,0,0) | OK |
| 7425 | Strobe made with a `LatchD` (Enable): output **held** its value when G went low | `LatchD` replaced by a 2-input NAND: Y = NOT(G · (A+B+C+D)) | OK: 36/36 (original failed the "G falls while Y low" case) | pending |
| 7432 | DIP pinout was the 7402 layout (Y A B) | 7400 layout (fixed by hand in the GUI) | n/a | OK |
| 7448 | Blanking inverted: `BcdTo7S` reset (fed by BI/RBO, active-low) had `Reset_Inverted="false"`, so the display was blank in normal use and lit when it should blank. Open LT/RBI read low: open LT = lamp test on, open RBI = zero blanked | `Reset_Inverted="true"`; internal 20 kΩ pull-ups on LT and RBI (open input = high, as on real TTL) | OK (same design as 74248) | OK |
| 7449 | Open BI read low, so the display was blank unless BI was tied high (datasheet: BI "open or high" for normal display) | Internal 20 kΩ pull-up on BI. Logic, glyphs (no tails on 6/9), pinout and open-collector outputs were already correct | OK: 16 codes with BI high and with BI open; BI low blanks | OK |
| 7486 | DIP pinout was the 7402 layout (Y A B) | 7400 layout: 1A 1B 1Y 2A 2B 2Y GND 3Y 3A 3B 4Y 4A 4B VCC | OK: XOR 0,1,1,0 | OK |
| 7492 | ÷6 section was a 3-bit binary counter 0–5 (QD QC QB = 000,001,010,011,100,101) | ÷3 (`BinCounter` 2 bits, max 2) on QB/QC + toggle `Counter` on QD clocked by QC falling: 000,001,010,100,101,110 (datasheet) | OK: 16/16 (original failed 6) | pending |
| 74248 | Same blanking inversion as 7448; open LT/RBI read low | `Reset_Inverted="true"`; internal 20 kΩ pull-ups on LT and RBI | OK: 22/22 function-table steps; LT/RBI open: 16 codes OK | OK |
| 74590 | !RCO went through the output register (9th latch channel): changed only on CkR and switched off by !OE. Also never counted with the 2.x loader (see 3.1) | Output latch 9 → 8 channels; counter `Pin_rco` wired straight to `!RCO` (datasheet: RCO from the counter). Needs the engine fixes 3.1 and 3.2 | OK: 16/16 (count, register on CkR, !RCO at 255 before CkR, !RCO independent of !OE and CkR, !CE inhibit, wrap, reset at 255) | pending |
| 74591 | Same as 74590 (open-collector Q outputs) | Same as 74590 | OK: 16/16 | pending |
| 74249 | Was a 14-pin bare `BcdTo7S` (7449 pinout, BI only, no LT/RBI logic) and had 2 kΩ output pull-ups | Rebuilt from 74248: 16-pin, LT / RBI / BI-RBO logic, active-high open-collector outputs, **no** output pull-ups, glyphs with tails; blanking fix and LT/RBI pull-ups as 74248 (Motorola SN74LS249 datasheet) | OK: 22/22 function-table steps; LT/RBI open: 16 codes OK | OK |
| 74162 | Parallel load and RCO did nothing: the 1.x file used old BinCounter pin ids `Pin_ser` / `Pin_rso` (renamed `Pin_ldp` / `Pin_rco` in 2025), so those connections were dropped on load ("null endPin/startPin") | Pin ids renamed in the connectors | OK: 30/30 (count 0–9, ENP/ENT hold, RCO = ENT·9, sync load, sync clear, clear over load) | pending |
| 74163 | Same as 74162 | Same as 74162 | OK: 42/42 (count 0–15) | pending |
| 74176 | Counted on the rising clock edge (both internal counters `Clock_Inverted="false"`); datasheet: "transfer of information to the outputs occurs on the negative-going edge of the clock pulse"; direct clear active low (matches) | `Clock_Inverted="true"` on both counters | OK: 40/40 (÷2 and ÷5 on falling edges, no change on rising, async load, async clear over load) | pending |
| 74177 | Same as 74176 | Same as 74176 | OK: 46/46 (÷2 and ÷8) | pending |
| 74166 | Parallel load was **asynchronous** (`ShiftReg` loads whenever its load input is active, no clock): Q7 changed as soon as PL went low. Datasheet: synchronous load | `ShiftReg` `Sync_Load="true"` (new engine option, 3.4); PL wired straight to the load input again (the first fix used a clock-edge pulse gate, now removed) | OK: 51/51 (sync load, shift with DS, CE inhibits load and shift, no load without clock, async clear) | pending |
| 74168 | `!RCO` never went low at 0 when counting **down**: only the counter's `Pin_rco` (up carry) was used, `Pin_rbo` (down borrow) not connected | New Or Gate-RB (RCO OR RBO) feeding the `!RCO` gate; `!RCO` gate and tunnel moved 32 px right. Also needs engine fix 3.3 | OK: 62/62 (load, up/down through wrap, ENP/ENT hold, !RCO at 9 up and 0 down only with !ENT low, load with enables high) | pending |
| 74169 | Same as 74168 | Same as 74168 | OK: 86/86 (0–15) | pending |
| 74323 | No **hold** mode: with S1 S0 = 00 the register shifted on every clock (the clock edge pulse always reached the `ShiftReg`) | Register clock is now a gated edge pulse `CK AND NOT CK_delayed AND (S0 OR S1)` (new Buffer-HB, And Gate-HC, Or Gate-HS, internal tunnel `CKs`); sync reset and load paths unchanged | OK: 28/28 (sync reset, parallel load via IO, shift right/left with DS0/DS7, hold, IO high-Z with !OE1 or !OE2 high while Q0/Q7 stay valid) | pending |
| 744511 | Digits 6 and 9 shown **with** tails (`Custom_Segments` 125, 111). CD4511 datasheet (confirmed by user): no tails | `Custom_Segments` 6 → 124, 9 → 103 (also cleaned a stray `00` entry) | OK: 20/20 (codes 0–15, blank 10–15, !LE latch, !BL, !LT priority) | pending |
| 74173 | Data enable ignored: with E1 or E2 high the register still loaded (a transparent `LatchD` in front of the clocked one only froze D at its last enabled value) | Front latch set to `Trigger="None"`; register clock = `Ck AND !E1 AND !E2` (new 3-input And Gate-EC replaces And Gate-220) | OK: 52/52 (load only with E1 = E2 = low, hold otherwise, OE1/OE2 high-Z, async clear) | pending |
| 74178 | No **hold**: with S = LD = low it reloaded stale latched data on every falling clock edge | Load input = load mode `LD AND NOT S` with `Sync_Load="true"` (old load-pulse gate And Gate-84 and Buffer-87 removed); register clock = `Ck OR hold OR NOT Ck_delayed`, so it only falls right after a real falling edge and mode changes cannot make false edges (Or Gate-CK, Or Gate-HN, Buffer-CD) | OK: 32/32 (load, shift with DS, hold, no load without clock, no change on rising edge) | pending |
| 74179 | Same as 74178; also `!Q3` was not inverted (output buffer `Inverted="false"`) | Same as 74178; `!Q3` buffer `Inverted="true"` | OK: 32/32 (plus async clear and !Q3) | pending |
| 74194 | Parallel load was **asynchronous** (level from the mode decoder while S1 S0 = 11) | `Sync_Load="true"`; mode decoder output reaches the load input through internal tunnel `LDm`; clock no longer blocked in load mode | OK: 50/50 (sync load, shift right/left with DSR/DSL, hold, async clear) | pending |
| 74295 | Parallel load was **asynchronous** (S wired straight to the `ShiftReg` load input) | `Sync_Load="true"` (S still wired straight to the load input) | OK: 26/26 (sync load, shift, !OE high-Z) | pending |
| 74110 | Master-slave J-K **with data lockout** modelled as a plain rising-edge J-K: Q changed on the clock **rise** (datasheet: J/K accepted at the rising edge, locked out afterwards, Q changes on the **falling** edge) | 2-channel `LatchD` (Trigger Clock, rising) samples J/K (from the J1·J2·J3 / K1·K2·K3 gates, internal tunnels `Jm`, `Km`); `FlipFlopJK` `Clock_Inverted="true"` changes Q on the falling edge from the latched J/K; flip-flop and output tunnels moved 120 px right | OK: 100/100 (24 random J/K cycles: no change on rise, J/K changes while clock high ignored, Q on fall; async set/reset). Original fails 16 | pending |
| 74111 | Same as 74110 (dual) | Same latch + falling-edge flip-flop per half; J/K/C tunnels moved left to feed the latch, new `1C`/`2C` tunnels for the flip-flop clocks | OK: 102/102. Original fails 30 | pending |
| 74115 | Same as 74111 (no preset) | Same as 74111 | OK: 98/98. Original fails 44 | pending |
| 74158 | Disabled (!E high) gave all outputs **low**; datasheet: inverting outputs go **high**. The tri-stated `Mux` inverted output floated and the 4-channel buffer read it as 0 | Mux `Tristate="false"`; buffer `LatchD-81` and enable nodes replaced by 4 `Or Gate` (Y = !mux OR !E); Y tunnels moved | OK: 1024/1024 exhaustive (original: 512 fails, every disabled pattern) | layout OK (no changes), function pending |
| 74104, 74105 | Master-slave J-K: Q changed on the clock **rise** (datasheet: master-slave, Q changes on the falling edge) | `FlipFlopJK` `Clock_Inverted="true"` | OK: 98/98 each (30 random J/K cycles, async set/reset). Original: 14 / 16 fails | pending |
| 74137 | Address latch transparent with LE **high** (datasheet: G̅L low = transparent, high = latched) | `LatchD-2` `invertPins="Pin_clock"` (old-format toggle) | OK: 108/108 (latch, enables). Original: 33 fails | pending |
| 74245 | !OE high did **not** disable: both drivers on (A driver when !OE or !DIR, B driver when !OE or DIR), so the bus latched up instead of high-Z | Enable gates rewritten in place: And Gate-65 → NAND(OE, DIR) for the B driver, And Gate-61 → NAND(!DIR, OE) for the A driver (OE = NOT !OE) | OK: 14/14 (both directions, high-Z with each DIR). Original: 2 fails | pending |
| 74259 | Q6 cleared itself whenever it was deselected: Or Gate-352 (latch 6 reset) input 1 **not connected** to the !CLR chain | Node added on the !CLR line, wired to Or Gate-352 in1 | OK: 180/180 (addressable write, hold, clear, demux mode). Original: 65 fails | layout OK (no changes), function pending |
| 744017 | Counted modulo **8** (Q8, Q9 never active): BinCounter `Max_Value="7"` (copied from the 4022) | `Max_Value="9"` | OK: 36/36 (one-hot Q0–Q9, carry high for 0–4, !CE inhibit, count on !CE falling with CK high, reset). Original: 18 fails | pending |
| 744094 | Outputs off by one stage: internal tunnels named Q0..Q7 (Q0 = first stage) but DIP package uses Q1..Q8, so DIP Q1 showed stage 2 and DIP **Q8 was not connected** | Tunnels renamed Q1..Q8 (Q1 = first stage, as the CD4094); logic-symbol pin Q0 → Q8 | OK: 147/147 (shift, strobe latch, OE high-Z, QS, Q'S on falling edge). Original: 129 fails | pending |
| 7490 | Reset had priority over set-9 (datasheet: MS1·MS2 high gives 9 whatever MR1/MR2) | And Gate-117 (reset) now 3 inputs: MR1·MR2·NOT(MS1·MS2), new node on the set line; gate moved 4 px down | OK: 48/48 (÷2, ÷5, reset, set-9 priority, single MS/MR no effect). Original: 1 fail | layout OK (no changes), function pending |
| 74295 (OC) | Output control was active **low** (`!OE`); datasheet (confirmed by user): OC active **high** | ShiftReg-57 `invertPins="in3"` (old-format toggle); package pins: inversion bubble removed, label `OE` in all 3 packages. Pin **id kept `!OE`** so existing circuits stay connected | OK: 26/26 with OC high = enabled, low = high-Z (previous file: 24 fails with the corrected bench) | pending |
| 7457 | QA (÷6) high for counts 2–4: right 50 % duty but one clock early. Datasheet ('LS57 DIV6, CT>2): high for counts 3–5 | Toggle stage `Counter-164` `Clock_Inverted="true"` (toggles when the ÷3 stage wraps, at counts 3 and 6) | OK: 76/76 with the datasheet phase (previous file: 53 fails) | pending |
| 74184 | ROM incomplete: Y6–Y8 (BCD 9's / 10's complement, E = mode) never programmed (always low); invalid codes gave lows instead of highs (datasheet notes A, C: "don't care" conditions programmed high) | `Memory-2` `Mem` regenerated from the datasheet function tables (user's SN74184 datasheet): all 32 words | OK: 33/33, all 8 outputs on every input code + !G high (previous file: 29 fails). DIP pinout checked against the datasheet: correct | pending |
| 7446, 74158, 74157 (labels only) | 7446 pin 4 labelled `!BI` (is BI/RBO); 74158 DIP inverted outputs labelled `Y` instead of `!Y`; 74157 (non-inverting) logic symbol showed inversion bubbles on Y0–Y3 | Labels: 7446 `BI/RBO` / DIP `!BI/RBO`; 74158 DIP `!Y0`–`!Y3`; 74157 bubbles removed. Pin ids unchanged (existing circuits stay connected) | Benches still OK: 26/26, 1024/1024, 1024/1024 | pending |
| 74195 | J-K serial input wrong: a separate `FlipFlopJK` with its own state fed the register, so after a parallel load J=1, K̄=0 did not toggle QA (and J=K̄=0 etc. used the flip-flop's state, not QA) | Flip-flop replaced by gates: serial in = `(J AND NOT QA) OR (K̄ AND QA)` (And Gate-SJ, And Gate-SK, Or Gate-S); load already synchronous (pulse gate, unchanged) | OK: 39/39 (sync load, 16 random J/K̄ shifts, !QD, async clear) | pending |
| 74299 | No **hold** mode (same as the 74323 before its fix) | Same gated clock as 74323 (`CKs`); clear stays asynchronous as on the real 74299 | OK: 28/28 (async clear, load via IO, shift right/left, hold, IO high-Z) | pending |
| 744515 | Inhibit (!E high) drove all outputs **low**; CD4515: inhibit sets all outputs high | Decoder `Oen_Imped` 40 Ω → 1e16 Ω (disabled outputs really float) and 16 × 20 kΩ output pull-ups (ResistorDip-PU) | OK: 19/19 (16 addresses, LE latch, inhibit → all high) | pending |

Bench function table for 7448/74248/74249: codes 0–15, lamp test, lamp test with RBI low, ripple-blanking of 0 (RBO low), RBI low with non-zero code, BI low blanks, BI low overrides LT.

### Clock pin labels normalised to "Ck" (2026-12-23, user request)

156 labels in 58 chips. Only labels changed, ids kept, so old circuits still connect (checked per pin: every field except label is identical, apart from the 7499 type below). Script `~/simulide_74xx_bugs/bench/gen/ck_labels.py` (dry run by default, `-w` writes). Backup of the files before: `~/simulide_74xx_bugs/backup_ck_labels/`.

- `CK`, `CLK`, `Clk` → `Ck` everywhere, prefixes and suffixes kept: `>1CK` → `>1Ck`, `!CK` → `!Ck`, `1CKA` → `1CkA`, `CCK`/`RCK` → `CCk`/`RCk` (74592/74593), `CKO` → `CkO` (744060 oscillator outputs, no edge mark).
- `CP` → `Ck`: 74109 DIP (`1CP` → `1Ck`), 744518/744520 (`1CP0` → `1Ck0`, `!1CP1` → `!1Ck1`), 74502/74503/74504.
- 74597: `SHCP`/`STCP` → `SCk`/`RCk`, the same names as the 74594/74595.
- 7499: `CL`/`CR` → `CkL`/`CkR`. These clocks act on the falling edge (bench), so the logic symbol pins now have the bubble (type `inv`, drawing only) and the DIP labels are `!CkL`/`!CkR`, like the 7473.
- 7498 (earlier the same day): `!C` → logic symbol `>Ck` with bubble, DIP `!Ck`.
- Logic symbol edge mark `>` added where it was missing: 74295, 74298, 7473 (`2Ck`), 7474, 7456, 7457, 7468, 7469, 744518, 744520, 74502–74504, 7496, 7497. 744094 `<CK` → `>Ck`.
- Not changed: clock enables (`CkE`, `CCkE`, `RCkE`); the edge marks already present (`Ck<` on right-side pins of the Compact LS packages of 74160–74163, 74165, 74166, 74176, 74177; `>Ck` on some DIPs).
- 74502–74504: the internal circuit clocks on the **falling** edge of CP (inverting buffer before the flip-flops). User decision: the logic symbol clock now has the bubble (type `inv`), DIP label `!Ck`. **Superseded (2026-12-24):** the Am2502 datasheet gives the rising edge; chips rebuilt (4.6), bubble removed.
- 7472: DIP `CLK` → `Ck`. Master-slave, outputs change on the falling edge: clock now has the bubble (type `inv`, user request) in both symbol packages (Logic Symbol and Compact LS), DIP label `!Ck`, as on the 7473.
- Compact LS packages (27 chips have one): the clock labels match the main symbol. Right-side pins use `Ck<`, which is what the `Ck<` labels are. 74295 and 74298 compact packages lacked the edge mark: now `>Ck` (left side) and `Ck<` (right side).

Also found: the 74110 had a stray `/` in the `LatchD-JK0` item that I added for the J/K data lockout (`" / />`). SimulIDE loaded it anyway; fixed, re-bench 100/100. Some other files are not strict XML because of raw `<` or `&` in attribute values (`Ck<`, `A<B`, gate `Functions`). SimulIDE reads them; left as they are.

---

## 2. Chips checked OK (no change needed)

### Logic / behaviour
| Chip | Check |
|---|---|
| 7400 | Bench control run: NAND 1,1,1,0 |
| 7446, 7448, 7449, 74246, 74248, 74249 | `Custom_Segments` glyph tables match the datasheets (tails / no tails on 6 and 9, special glyphs 10–14, blank 15). 744511 was wrong (tails): see section 1 |
| 7449 | Bench: all 16 codes and BI blanking correct (only the open-BI pull-up was added) |
| 74688 | Bench 44/44 after the engine fix 3.1 (failed every check with the old loader: output inverted): equal/not equal on 22 P/Q pairs, !E high forces !P=Q high |
| 74109 | Bench 66/66: async reset/set, J-!K table on 30 random clocks per flip-flop, Q/!Q complementary |
| 74139 | Bench 16/16: both decoders, all addresses, enable on/off |
| 74175 | Bench 42/42: D on rising edge, no change without clock, Q/!Q, async clear |
| 74242 | Bench 13/13: inverting A→B and B→A, isolation (both sides high-Z) |
| 74354, 74355, 74356, 74357 | Bench 21/21 each: 8-input select, select latch (!LE), data latch (!E, 354/355) or data register (CK rising, 356/357), Y/!Y, high-Z or off with each of !OE1, !OE2, OE3; open-collector on 355/357 |
| 744060 | Bench 22/22: counts on falling CK edges up to 8200 (Q3–Q9, Q11–Q13 at 255/256, 1023/1024 … 8191/8192), no change on rising edge, reset |
| 744518, 744520 | Bench 71/71 and 95/95: count on CP0 rising with CP1 high and on CP1 falling with CP0 low, no count otherwise, MR async reset (decade / binary) |
| 744543 | Bench 36/36: codes 0–15 (6 and 9 with tails, 10–15 blank), PH inverts all outputs, LD latch, BI high blanks (so `Reset_Inverted="false"` is correct) |
| 74640, 74641, 74642, 74645 | Bench 14/14 each: A→B and B→A on 6 patterns, high-Z/off with !OE high; 640/642 inverting, 641/642 open-collector |
| 7495 | Bench 32/32: load on Ck2 falling with S high, shift on Ck1 falling with S low, the other clock ignored |
| 74165 | Bench 45/45: **asynchronous** load (correct for the 74165, `Sync_Load` left off), shift, CE inhibit, Q7/!Q7 |
| 74160, 74161 | Bench 39/39 and 51/51: count, ENP/ENT hold, RCO = ENT·top, sync load, async clear |
| Batch 1 (combinational), exhaustive when ≤ 11 inputs, else 162 random + all-0/all-1 patterns: | |
| 7402, 7404, 7405, 7406, 7407, 7408, 7409, 7410, 7411, 7412, 7413, 7414, 7415, 7418, 7420, 7421, 7422, 7424, 7426, 7427, 7430, 7432, 7433, 7434, 7435, 7436 | Gate truth tables, every input combination (open-collector outputs read with pull-ups) |
| 74365, 74366, 74367, 74368, 74540, 74541 | Buffers / inverters, high-Z (pull-up) with each output enable |
| 7442, 7445, 74141, 74145, 74138, 74238, 74159 | Decoders: all codes (BCD 10–15 → all off), every enable combination |
| 74151, 74251, 74157, 74257, 74258, 74352, 74353 | Multiplexers: every select/data/enable combination (251/257/258/353 high-Z when disabled; 157 disabled → low relies on the tri-stated Mux output reading 0 at the buffer, works but fragile) |
| 7482, 7483, 74283 | Adders: every A, B, Ci (7482: 32/32, 7483/74283: 512/512) |
| 7485 | Every A, B and cascade input combination (2048) |
| 74682, 74684 | P=Q, P>Q on 182 random + 20 equal pairs |
| Batch 2 (sequential, event-driven models, random stimulus with separate data and clock steps): | |
| 7470, 74101, 74102, 74103, 74106, 74107, 74112, 74113, 74114 | J-K: async set/clear, 30 random J/K cycles; edge-triggered: J/K change while clock high (7470 positive edge: ignored; negative-edge parts: sampled at the fall) |
| 7475, 74375, 74100, 74373, 74573 | Transparent latches: open/close per enable, data change while open, hold; !OE high-Z (373/573) |
| 74374, 74574, 74273, 74174 | D registers: rising edge, data change while clock high ignored; !OE (374/574), async clear (273/174) |
| 74298 | Word select stored on the falling edge of !CK |
| 7493, 7468, 7469, 74393 | Ripple counters: each section's modulus, resets |
| 7456 | Matches the 74LS56 datasheet waveforms (user's datasheet): QA CT=4 (20 %), QB CT=4,9 (20 %), QC CT≥5 (50 %), falling-edge clocks, CLR active high. Bench 72/72 |
| 744022, 744020, 744024, 744040 | 4022 one-hot + carry, CE; ripple counters at every power-of-two boundary up to 16384 |
| 74164 | Serial DA·DB, shift on rising edge, async clear |
| 74243 | A→B, B→A non-inverting, isolation |
| 74219 | Matches the SN74LS219 datasheet function table (user's datasheet): write → outputs high-Z, read → data as entered (not inverted), inhibit → high-Z; write ignored with !CS high. Bench 84/84. DIP pinout checked: correct (DI1–DI4 = D0–D3, DO1–DO4 = Q0–Q3) |
| 7446, 74246 | Codes 0–15 (tails: 74246 yes, 7446 no), LT, BI, RBI blanking with RBO low |
| 744514 | Strobe latch, 16 outputs, inhibit |
| 74185 | 6-bit binary→BCD on Y1–Y6, unused Y7/Y8 high (as the datasheet), !G off. Bench 33/33 |
| 74376 | Bench 85/85 after the engine fix 3.1 (old loader: outputs stuck high, clear did not work): J-!K truth table on 40 random clocks, no change without clock, async clear |

### DIP pinout (checked against the standard datasheet pinouts)
7400, 7402, 7404, 7405, 7406, 7407, 7408, 7409, 7410, 7411, 7412, 7413, 7414, 7415, 7418, 7420, 7421, 7422, 7425, 7426, 7427, 7430, 7433 (Y A B is correct), 7434, 7435, 7436, 7442, 7445, 7446, 7448, 7449, 7456, 7457 (74LS56 datasheet, user), 7470, 7475, 7482, 7483, 7485, 7490, 7492, 7493, 7495, 74100, 74102, 74107, 74109, 74110, 74111, 74112, 74113, 74114, 74137, 74138, 74139, 74141, 74145, 74151, 74157, 74158, 74159, 74160, 74161, 74162, 74163, 74164, 74165, 74166, 74168, 74169, 74173, 74174, 74175, 74176, 74177, 74184, 74185, 74194, 74195, 74219, 74238, 74242, 74243, 74245, 74246, 74248, 74251, 74257, 74258, 74259, 74273, 74283, 74295, 74298, 74299, 74323, 74352, 74353, 74365, 74366, 74367, 74368, 74373, 74374, 74375, 74376, 74393, 74540, 74541, 74573, 74574, 74590, 74591, 74640, 74641, 74642, 74645, 74682, 74684, 74688, 744017, 744020, 744022, 744024, 744040, 744060, 744094, 744511, 744514, 744515, 744518, 744520, 744543

Verified by user against datasheets (2026-12-21): 7424, 7468, 7469, 74101, 74103, 74104, 74105, 74106, 74178, 74179, 74354, 74355, 74356, 74357.

Not verified: 74115 (no datasheet found).

Cosmetic labels: fixed, see section 1 (7446, 74158, 74157).

---

## 3. Engine issues found and fixed (src)

All fixed in `src/` (2026-12-21), built in `build_L64` and bench-tested; all earlier chip benches re-run on the new build with no regressions.

### 3.1 `invertPins` clears every unlisted pin inversion (regression, 55096da6, 2025-06-02): FIXED
**Fix:** file revision check. `Component::s_fileRev` holds the `rev` of the file being loaded (0 = current format): set by `Circuit::loadStrDoc()` from the `<circuit>` header (paste/undo have no header → current format) and by `SubCircuit::loadSubCircuit()` from the subcircuit file's own header (restored afterwards, so a chip's internals use the chip file's revision). In `Component::setup()`, files with `0 < rev < 250602` use the old meaning (listed pins are toggled on top of properties and defaults); newer files keep the full-list meaning. Threshold: the rev-250602 library files (7470, 7495) already use the full-list format.
Bench: And Gate `Inverted="true" invertPins="in1"` is a NAND again in an old file (rev 2300) and unchanged in a new one (rev 261220).

**Problem (for reference):**
`Component::setup()` (`src/components/component.cpp`) does `pin->setInverted( pinList.contains(id) )` for **all** pins. Files saved before that commit list only the extra (context-menu) inversions in `invertPins`, so on load it wipes:
- inversions from legacy props handled in `propNotFound` (`Reset_Inverted`, `Clock_Inverted`),
- `Inverted` (outputs) and `Invert_Inputs`,
- default inversions set in constructors (e.g. BinCounter direction pin: an old 74590 counts **down**).

Confirmed by bench: And Gate `Inverted="true" invertPins="in1"` acts as AND (not NAND); with `invertPins="in1,out"` it is correct. 74590/74591 never count (reset held: `Pin_rst` inversion cleared); with `Pin_rco,Pin_rst` listed they count down.

Affected 74xx blocks (pre-2025-06 files with `invertPins` + any inversion), 29 chips:
All 29 now bench-tested on the new build (see sections 1 and 2):
74109, 74139 (list already complete: probably OK), 74162, 74163, 74166, 74168, 74169, 74175, 74176, 74177, 74242, 74323, 74354, 74355, 74356, 74357, 74376, 744060, 744511, 744518, 744520, 744543, 74590, 74591, 74640, 74641, 74642, 74645, 74688.
Files saved after the change (rev ≥ 2506xx, e.g. 74248/74249 rev 261220) store the full list and are fine. User circuits saved before 2025-06 with `invertPins` are affected too.

### 3.2 BinCounter: reset / parallel load do not update RCO/RBO: FIXED
**Fix:** new `BinCounter::updateCarry()`, called after reset and after parallel load: RCO = counting up and count == top; RBO = counting down and count == 0 (same rules as on clock edges). Bench: 74590 reset at 255 now drives !RCO high immediately.

**Problem (for reference):** `BinCounter::voltChanged()` (`src/components/logic/bincounter.cpp`): the reset and load branches set the count but leave `m_rcoPin`/`m_rboPin` as they were (RCO is only changed on clock edges). Reset at 255 leaves !RCO low until the next clock. Affects 74160, 74161, 74168, 74169, 74590, 74591.


### 3.3 BinCounter: RCO/RBO kept stale values on up/down counters: FIXED
Found with the 74168/74169 benches. On a clock edge RCO was only set at the top / cleared on wrap, RBO only set at 0 / cleared on wrap. So RBO stayed high when counting **up** from 0 (and RCO when counting down from the top), and neither followed a change of U/!D without a clock. Real up/down counters decode carry/borrow from the count and the direction.
**Fix:** RCO/RBO are now always decoded: `updateCarry()` after every clock edge, reset and load, and when the direction pin changes (`m_dirPin` callback enabled when the counter is bidirectional, direction kept in `m_countUp`). Up-only counters behave as before.


### 3.4 ShiftReg: new `Sync_Load` option (Synchronous Load)
`ShiftReg` parallel load was always asynchronous (level): while the load input is active it copies the inputs and follows them. That is right for the 74165 but not for the 74166, 74178/179, 74194, 74295 (bugs found by bench).
**Change:** new boolean property `Sync_Load` ("Synchronous Load", Main group, default false = old behaviour). When true, the parallel inputs are copied only on the active clock edge while the load input is active (load has priority over shift), and the inputs are not followed between edges. Used now in 74166, 74178, 74179, 74194, 74295. 74195, 7495, 74299 and 74323 keep their original pulse-gate designs (they work).


### 3.5 Clock pin listed twice by `LogicComponent::getPins()`: FIXED
Found in the GUI re-save of 74111/74115 (`invertPins="in2,in3,in4,in4,"`). `LogicComponent::getPins()` appended `m_clkPin` (and `m_oePin`) to the I/O pin list, but flip-flops, Counter and Servo use one of their input pins as clock (`m_clkPin = m_inpPin[n]`), so it was listed twice.
- New format: only a duplicate entry in the saved list (harmless).
- Old format (3.1 toggle meaning): a listed clock pin was toggled **twice**, cancelling the inversion. No library file has this (checked), but old user circuits could.
**Fix:** `getPins()` adds the clock / OE pin only if it is not already in the list. Test: original 74111 (rev 250528) with `invertPins="in4"` on both flip-flops: `build_22` (before the fix) still clocks on the rising edge, the new build on the falling edge. Files already saved with `in4,in4,` / `in0,in0,` load fine and are written without the duplicate on the next save.


### 3.6 Output pull-ups / pull-downs ignored on high-Z outputs: FIXED
Found on 744515: `BcdToDec` `Pullups` had no effect when the outputs were tri-stated. Affects every component with tri-state outputs (`Pullups` property of any IoComponent).
**Cause:** `IoPin::setStateZ(true)` stamped only the open impedance (`setImpedance( m_openImp )`), dropping the pull-up / pull-down admittances (`m_vddAdmEx`, `m_gndAdmEx`). `setPullup()`/`setPulldown()` in Z state called `updtState()`, which uses the output driver admittance (wrong in Z), and the next Z event overwrote it anyway. (The older `updtState()` version was dropped in 57387630 because it kept the output driver admittance, so a "Z" output still drove high.)
**Fix** (`src/gui/circuitwidget/iopin.cpp/.h`): new `IoPin::stampZ()`: open impedance to ground + pull-up to `m_outHighV` + pull-down, without touching `m_vddAdmit`/`m_gndAdmit` (leaving Z restores the pin mode as before). Used by `setStateZ(true)`, and by `setPullup()`, `setPulldown()`, `setOpenImp()` when the pin is in Z.
**Test:** 744515 with the external pull-ups removed and `BcdToDec` `Pullups="20 kΩ"`: inhibit gives all outputs high on the new build, all low on `build_22`. Full regression 152/152 benches OK.

---

## 4. New chips (added 2026-12-23)

Source: `SimulIDE_Comps/SimulIDE-Components-.old/components_2.0.0/74/74/` (another agent's `.sim1` → `.sim2` conversion, see `Components_1.1.0/ICs/REPORT_74xx_pending.md`). That folder was not modified: every chip was benched there, the failing ones were copied here and fixed in the copy. The 47 chips that exist in both places were **not** taken from it (ours are newer: the old bugs are still there).

Final regression from this folder: **64/64 pass** (`regress_new64.sh`).

Added: 64 chips, `parity_check/` (MCU used by 74180 and 74280) and 64 menu entries in `74IC.xml` (61 from the converted menu, new entries for 74379, 74395 and 74490). Library now: 216 chips.

### 4.1 Fixed in the copy

| Chip | Problem | Fix | Bench (tested) |
|---|---|---|---|
| 7471 | J-K flip-flop `Trigger="Enable"`: level-sensitive, Q followed J/K while C high | `Trigger="Clock"`, clock inverted (`invertPins="in2,in4,"`): master-slave, output changes at the falling edge | 94/94 |
| 7472 | Flip-flop clock not inverted: changed on the rising edge | Clock inverted (`in4`), falling edge | 98/98 (11 fails before) |
| 74148 | !GS ignored !I0 and !EI | `Or Gate-GS` added: !GS = AND(!A2, !A1, !A0, I0 OR EI) | 512/512 |
| 74150 | Mux for I8–I15 enabled with the wrong polarity on A3 | `Mux-7` `invertPins=" "` | 162/162 |
| 74189 | Data-input latch had inverted outputs: stored the complement, so the complement outputs read back the true data | `LatchD-41`: outputs not inverted | 84/84 (33 fails before) |
| 74289 | Same data-input latch bug as the 74189. Also the output stage was a holding latch (`Trigger="Enable"`): while writing it kept showing the last word read, instead of turning the outputs off; and it was not open-collector | `LatchD-41` outputs not inverted; output `LatchD-6` `Trigger="None"`, `Tristate="true"`, `Open_Collector="true"`, enabled by read (`And Gate-5` → `Pin_outEnable`, like the 74189) | 84/84 |
| 74200 | Same chip-select bug as the 74301 (found when the bench data changed) | `And Gate-20` `invertPins="in0,in1,in2,out,"` | 103/103 (3 fails before) |
| 74190, 74191 | !RC went low with !CE high (clock gate = CK·CE, low while disabled) | Clock gate `And Gate-314` → CK OR !CE (`invertPins="in0,in1,out,"`): internal clock stays high while disabled, !RC = low only when TC, CK low and !CE low | 93/93, 117/117 |
| 74197 | ÷8 section `Max_Value="8"`: counted ÷9 | `Max_Value="7"` | 50/50 |
| 74199 | Serial input went through an extra `FlipFlopJK` (one clock late), and CINH also gated the load | J-K input made with gates: SER = J·!Q0 + !K·Q0 (`And Gate-SJ`, `And Gate-SK`, `Or Gate-S`); clock = CLK OR CINH; `ShiftReg` `Sync_Load="true"` | 162/162 (159 fails before) |
| 74301 | Chip selects ANDed without inversion: selected unless all !CS are high | `And Gate-20` `invertPins="in0,in1,in2,out,"` | 103/103 (3 fails before) |
| 74390 | Reset inputs active low (toggle-era `invertPins` with `in0` twice): ÷2 sections stuck; ÷5 section b had `Max_Value="5"` (÷6) | `Counter` `invertPins="in0,"`, `BinCounter` `invertPins="Pin_clk,Pin_dir,"`, BinCounter-238 `Max_Value="4"` | 30/30 (23 fails before) |
| 74395 | Parallel load asynchronous (loaded while S high, without clock) | `ShiftReg` `Sync_Load="true"`: loads at the !CLK falling edge | 132/132 (18 fails before) |
| 74583 | Was a 4-bit **binary** full adder | `FullAdder` replaced by a BCD-adder ROM (`Memory-BCD`, 9 address bits A, B, Ci → S0–S3, Co) | 200/200 (valid BCD inputs) |
| 74593 | Register clock enable !RCkEn not inverted: stored when !RCkEn high | `And Gate-563` `invertPins="in1,"` | 119/119 (75 fails before) |
| 744510 | Counted in binary (`Max_Value="15"`); RCO only decoded counting up (9), not counting down (0) | `Max_Value="9"`; RCO = NOT((RCO OR RBO) AND NOT CE) with `Or Gate-RC` + `And Gate-RCO` | 67/67 |
| 7440102 | BCD preset loaded as binary: J = 12 (0x12) loaded 18 | BCD→binary ROM (`Memory-BCD`, 8→7 bits, 2 ns delay) between J and the preset latch | 67/67 |
| 74121 | Retrigger failed: after one pulse the timing capacitor kept ~0.3 V, RC never fell below the 0.7 V threshold of Buffer-27 before the trigger released, so the pulse latch never engaged (only a glitch). Pulse width also 1.1·R·C (22 µs with 2 kΩ, 10 nF) instead of ≈0.7·R·C | Buffer-27 (RC sense) thresholds 3.5/0.7 V → 2.5/2.0 V. Now every trigger gives 10–11 µs with 2 kΩ/10 nF (theory 13.9 µs; shortened a bit by the residual capacitor voltage) | 196/196 (18 fails before), external 10 nF, Rint to Vcc |

### 4.2 Passed unchanged (45)

7451, 7454, 7455, 7464, 7465, 7473, 7474, 7476, 7477, 7478, 7487, 7489, 7491, 7494, 74147, 74153, 74154, 74155, 74156, 74170, 74171, 74180, 74192, 74193, 74196, 74198, 74240, 74244, 74276, 74279, 74280, 74377, 74378, 74379, 74490, 74592, 74594, 74595, 7440103, 744016, 744028 (codes 0–9), 744051, 744052, 744053, 744067.

### 4.3 DIP pinouts to verify (user)

Confirmed by the user (2026-12-24): 7451, 7454, 7455. Unsure about: 7464, 7465, 7471, 7478, 7487, 74121, 74171, 74200, 74276, 74301, 74583.
74280: G and I swapped (harmless, parity is symmetric). 74595, 744051 checked OK.

### 4.4 Converted from `.sim1` (15 chips, 2026-12-23)

These existed only in `Components_1.1.0/ICs` (`.sim1` plus `<chip>.package` and `<chip>_LS.package`). Converter `gen/conv_sim1.py`: the two package files become `Package` items with embedded `Pins` (`1- Logic Symbol`, `2- DIP`; pin type `unused` → `nc`, `inverted` → `inv`), and the circuit items and header are kept verbatim. The headers have no `rev` (or an old one), so the old `invertPins` semantics still apply. Each chip was benched both as the old `.sim1` and as the converted `.sim2`, with identical results. Then fixes were made in the converted copy.

Sources: 74XX96/97/98/99, 74HC181 (working tree, which includes the maintainer's uncommitted tunnel rename `A&#x3DB` → `A=B`), 74HC182, 74XX381, 74XX382, 74XX502/503/504, 74XX582, 74HC597, 74HC643, 74HC670. The partial conversions in `Subcircuits/IC/74/` were not used.

Final regression from this folder: 15/15 pass (`~/simulide_74xx_bugs/bench/regress_conv15.sh`). Library now 231 chips; 15 menu entries added (descriptions written by Claude).

Bench models are written from the chip functions; where a model detail comes from memory of a datasheet rather than a datasheet in hand, it says "(from memory)".

| Chip | Result | Bench |
|---|---|---|
| 74182 | **Fixed**: !G and !P outputs were not connected (internal tunnels named `G`/`P`, package pins `!G`/`!P`). Renamed the tunnels | 512/512 (all inputs) |
| 74670 | **Fixed**: the read and write decoders were disabled through their enable pin, which leaves `BcdToDec` outputs floating (as found on the 744515): with !RE high every word drove the outputs; with !WE high the latch clocks floated (random reads). !RE and !WE now drive address bit `in2` of their decoder (high = unused outputs 4–7) | 62/62 (3-state checked with pull-ups) |
| 74181 | No change. F, Cn+4 and A=B match the active-high data function table. !G and !P match the gate equations of the TI logic diagram (from memory): P̄ = NAND of the NOR(A·B̄·S2, A·B·S3) terms, Ḡ = NOR chain. My first model of !G/!P was wrong, not the chip | 700 random of 16384 |
| 74381 | No change. F for all 8 functions and !G. The chip's !P uses propagate = A⊕B. A+B would also be valid: they differ only when a bit also generates, and give the same carries through a 74182. The bench checks !P only where both agree. Which one the real chip uses is not verified | 600 random |
| 74382 | No change. F, Cn+4, OVR | 600 random |
| 74582 | No change. F and Co/!Bo correct (add and subtract, all valid BCD inputs, both carry-in values). A=B observed high in subtract mode when the result is 0, and that is what the bench checks. **!P and !G not verified**: they look like binary-level internal signals (!G low for any digit sum ≥ 9; !P varies for the same sum), not BCD generate ≥ 10 / propagate = 9. Needs the datasheet | 400/400 |
| 7496 | No change. Async preset (sets only), clear, shift | 200/200 |
| 7497 | No change. Rate multiplier: count, Z/Y gating with !STB and U/!C, !EO. Model taken from the chip's own netlist (matches the TI structure as I remember it); !EI changed with CLK low | 670/670 |
| 7498 | No change. Word select, store at the falling edge of !C | 160/160 |
| 7499 | No change. Shift right on CR with J-!K, parallel load on CL, !QD. MODE is changed only with both clocks low (7495-family rule, from memory). Changing it with the clocks high makes a spurious edge and Q = !Q for one clock | 121/121 |
| 74597 | No change. Storage register (STCP), async parallel load (!PL), shift (SHCP), !MR | 267/267 |
| 74643 | No change. A→B inverting, B→A true, !OE high: both sides off | 30/30 (bidirectional) |
| 74502, 74503, 74504 | No change. Tested as SAR ADCs in a closed loop: the tester is an ideal comparator and DAC, and !S = !Qcc as in the old example circuit. Every conversion ends with Q = target (20 targets each, including 0, full scale and mid-scale); a negative control with the comparator inverted fails 20/20. Not checked: exact per-clock timing against the Am2502 table (the chip takes one more clock after the start than my model), DO, and !E high (74503/74504). **Rebuilt from the datasheet, see 4.6** | 20/20 each |

**74181 replaced by the scripted version (2026-12-23).** Source: `SimulIDE-Components-.old/Scripted/74181/` (`74181_core.as`, 2023). As found it was wrong: it complemented the data pins (active-low data) but used the active-high function table, so logic functions came out as their duals and the asymmetric arithmetic functions were wrong; !G and !P were never computed (always low); A=B was high when the F pins were all low. Benched: 650 of 700 checks failed. The core was rewritten (`74/alu181/alu181_core.as`) on pin levels with the same U/V equations as the gate version. Result: **16384/16384** (every input combination) for both the gate version and the scripted version, so the two are identical on every input. `74/74181.sim2` now holds the two packages, 22 tunnels and one scripted MCU (`alu181`, found in `74/alu181/` like `parity_check/`), instead of 432 items. The gate version is kept in `~/simulide_74xx_bugs/backup_74181_gates/74181_gates.sim2` (its A=B is push-pull). A=B of the scripted version is open collector, as the real chip (`setPinMode(2)`): with the subcircuit layout rearranged by the user, 16384/16384 with a pull-up, and without a pull-up A=B never goes high (700/700, 110 of them cases where it switches off). GUI: A=B needs a pull-up resistor.

DIP pinouts compared with standard pinouts from memory (not with datasheets): they look right for 74181, 74182, 74381, 74382, 7496, 7497, 74597, 74643, 74670, 74502, 74503. 74502, 74503, 74504 checked against the Am2502/3/4 datasheet: correct. 74582 checked against the datasheet: correct (labels now as the datasheet, see 4.6). 7498 and 7499 verified by the user against the datasheet (2026-12-23). Labels: 74381/74382 "Ucc" changed to "Vcc". 7498 clock (user: pinout OK): label `!C` → logic symbol `>Ck` (with bubble), DIP `!Ck` (id `!C` kept), the convention used by the 7473; bench 160/160. 74597 and 74643 use "Vdd" (left as is).

`74_full/` variants of 74280, 7454 and 7464: same items, same pinout and labels as the installed ones (layout only); they also pass the benches. Nothing to change.

### 4.5 Bench notes

Generators for the 15 converted chips: `bench18.py` (t*), `bench19.py` (74643), `bench20.py` (SAR closed loop, a*). Generators `bench13.py` (q*), `bench14.py` (r*), `bench15.py` (s*: sequential and memories), `bench16.py` (74593, bidirectional port), `bench17.py` (74121 with external RC). Re-run all 64: `~/simulide_74xx_bugs/bench/regress_new64.sh`. 74180/74280 need `parity_check/` in the bench `data/` folder (the script copies it). 74190/74191: !CE is changed only while CK is high (datasheet), otherwise it makes clock edges. 74199: CINH is changed only while CLK is high, for the same reason. Memories: before the chip-select checks the bench writes all ones, so a selected chip reads 0 (complement outputs) and "off" can not be mistaken for data.

### 4.6 Rebuilt with current components (2026-12-24)

**GUI build:** rearrange these in a build of this source tree (e.g. `build_22/executables/SimulIDE_2.1.0-RC1`), not in SimulIDE 2.0.0-. An older build drops properties it does not know (`Sync_Load`) when it saves. After any GUI save, the chip is benched again.

74597, 74182 and 7497 were also rearranged by the user in 2.0.0- (2026-12-24). Checked: no setting that matters was lost. The 74597 ShiftReg uses the asynchronous load (the default when `Sync_Load` is missing). Reset polarities are kept (now in `invertPins`). In the 74182 the user also edited the logic symbol (width, label spaces). Bench after the save: 74597 267/267, 74182 512/512, 7497 670/670 (and the !EI test 135/135).

7496, 7494, 74381 and 74382 also rearranged by the user in 2.0.0- (2026-12-24). Nothing that matters lost: ShiftRegs use the asynchronous load, reset polarities kept, script chips only got a package choice. Bench after the save: 7496 200/200 (preset test 146/146), 7494 240/240 (338/338), 74381 and 74382 4096/4096 (full tables).

Gate-level chips rebuilt with the components SimulIDE has now. The packages and pin ids are kept, so the pinout and old circuits are unchanged. Each chip is benched with the same generator as before. The old version is in git (components repo, commit `06d7dbb`). Builder `~/simulide_74xx_bugs/bench/gen/mkcirc.py`, one script per chip in `~/simulide_74xx_bugs/bench/rebuild/`. The new files have a current header (`rev="261220"`), so the old `invertPins` meaning no longer applies to them. The tunnels have no layout yet: rearrange in the GUI.

| Chip | Before | Now | Bench |
|---|---|---|---|
| 7499 | 173 items (gates, RS flip-flops) | ShiftReg (4 bits, parallel, synchronous load, falling-edge clock) + Function: serial in = J·!QA + !K·QA (J-!K first stage), clock = MODE ? CL : CR, !QD. 46 items. Rearranged by the user (2026-12-24) in SimulIDE 2.0.0- (`Simulide2/simulide/build_debug`), which has no "Synchronous Load" option: the save dropped `Sync_Load="true"` (16/121 fails: load as soon as MODE goes high) and listed the clock twice in `invertPins` (`in1,in4,in3,in1,`, the getPins bug of 3.x). Restored `Sync_Load="true"` and removed the duplicate, layout kept: 121/121 | 121/121 |
| 74597 | 227 items (16 D flip-flops, 24 AND) | LatchD (8 bits, clocked by STCP) → ShiftReg (8 bits, asynchronous load while !PL low, !MR clears the shift register only) + Function (inverter for !PL). 69 items | 267/267 |
| 74182 | 162 items (gates) | One Function with the lookahead equations (Cn+x, Cn+y, Cn+z, !G, !P). 31 items | 512/512 (all inputs) |
| 7497 | 275 items (6 J-K flip-flops, gates) | BinCounter (6 bits, MR clears) + LatchD (1 bit, holds !EI while CLK is high) + Function (rate gating, Z, Y, !EO, counter clock). Clock = CLK AND enabled: the latch stops an extra count when !EI goes low while CLK is high (as on the real chip, where !EI acts at the clock edge). Extra test: old and new pass, a version without the latch fails. 71 items | 670/670, extra 135/135 |
| 7496 | 93 items (5 D flip-flops, gates) | ShiftReg (5 bits, asynchronous load while PE high, !CLR clears) + Function: the load data is Q OR preset data, so a preset only sets bits, as on the real chip. 62 items | 200/200; extra test with presets over shifted-in data: old and new 146/146, a version loading only the preset data fails 104/146 |
| 7494 | 97 items (4 D flip-flops, gates) | Same structure: ShiftReg (4 bits, CLR active high) loads Q OR (P1·PE1) OR (P2·PE2) while PE1 or PE2 is high. 66 items | 240/240 (bench15); extra test: old and new 338/338 |
| 74381 | 208 non-connector items (46 AND, gates) | Script chip `alu381` (folder `74/alu381/`, like `alu181`): F for the 8 functions, !G and !P from the x,y carry chain with propagate = x xor y; in the logic modes the chain gets x = F, y = 0, as in the gate version | Full truth table of the old chip (all 4096 inputs, every output): 4096/4096 |
| 74382 | 213 non-connector items | Script chip `alu382`: F, Co, OVR (carry into bit 3 xor carry out); logic modes: Co = OVR = carry of F + Ci, as in the gate version | 4096/4096 (full table) |
| 74582 | 202 non-connector items | Script chip `alu582`, written from the 54F/74F582 datasheet (National Semiconductor, user's copy): add / subtract by 9's complement addition (C/!B high: A−B, low: A−B−1, borrow active low), binary to BCD conversion (A 10–15, B = 0), A=B open collector (as the datasheet; was push-pull). **Fixed:** !G was active for a digit sum of 9: through a 'F182 that gave a false carry into the next decade (e.g. 4 + 5, no carry in). Now !G = sum ≥ 10, !P = sum ≥ 9 (the old !P was missing at some even sums ≥ 10). Same as the old chip on valid BCD inputs for F, C/!Bn+4 and A=B, and on binary to BCD. With invalid B (10–15) the old results came from the gate structure; the datasheet does not define them, and they now follow the same arithmetic. Pin labels changed to the datasheet names (user, 2026-12-24): `S/!A` → `!A/S`, `Ci/!Bi` → `C/!B`, `Co/!Bo` kept (`C/!Bn+4` tried, too long); ids kept, so existing circuits still connect. Rearranged by the user (saved by 2.1.0-RC1), re-checked 1024/1024 | 1024/1024 against the model (all inputs); original bench 400/400; A=B without pull-up never high (1024/1024) |
| 74502, 74503, 74504 | 371 / 363 / 536 items (gates, flip-flops) | Script chips `sar502`, `sar503`, `sar504`, written from the AMD Am2502/3/4 datasheet (user's copy). Rising-edge clock: !S low at a clock rise starts (Q MSB L, others H, !CC H); each later rise enters D into the bit under test and sets the next bit L; when D goes into Q0, !CC goes L and the register holds. DO = D delayed one clock (74502, 74504). !E high (74503, 74504) forces the Q MSB output H at once and stops the conversion. **Fixed:** the old chips clocked on the falling edge and ran about one clock late (first data bit and DO); the datasheet (text and logic symbol) gives the LOW-to-HIGH edge. The clock bubble added on 2026-12-23 is removed (logic symbol `>Ck`, DIP `Ck`). Label `!Qcc` → `!CC` as the datasheet; ids kept. Pinouts of all three match the datasheet. Not defined by the datasheet, chosen here: a start while !E is high still resets (needed to restart an expanded chain during a conversion); !Q MSB is the complement of the Q MSB pin, also while !E forces it; power-up state = conversion complete (all H, !CC L), so continuous mode (!S = !CC) starts at the first clock. 31 / 31 / 41 items | Per clock against the datasheet (new `gen/bench21.py`; its model is first checked against the datasheet truth table): 486/486, 645/645, 882/882; old chips 485/486, 633/645, 877/882 fails. Closed-loop SAR ADC (bench20): 20/20 each. All three rearranged by the user (saved by 2.1.0-RC1), re-benched: all pass |
| 74643 | 160 items (19 buffers, 2 AND, 32 nodes, 87 connectors) | User's idea (2026-12-24): one LatchD per direction, 8 bits, `Trigger = None` (no clock: a transparent buffer), tristate. A→B with inverted outputs, B→A true; a Function makes the active-low output enables from !OE and AB/!BA (`I0\|!I1`, `I0\|I1`). The inverted outputs are listed in `invertPins`: in new-format files that list sets every pin and overrides the `Inverted` property. Direction (A→B inverting, B→A true) kept from the old chip, not checked against a datasheet. 81 items (38 connectors) | bench19 30/30; exhaustive (every AB/!BA and !OE setting, all 256 values, direction changing between steps, `rebuild/full643.py`): new and old 1024/1024. Rearranged by the user (saved by 2.1.0-RC1), re-benched 30/30 and 1024/1024 |

Combinational chips are compared with a truth table captured from the old chip (`gen/truth.py capture` / `check`, tables in `~/simulide_74xx_bugs/bench/rebuild/tt/`), so the new version matches on every input and every output, including outputs the bench models do not check.

Function component: write `&` raw in `Functions`, not `&amp;`. SimulIDE does not unescape it, and the script fails to compile (all outputs low).


### 4.7 New chips: quick wins (2026-12-24)

Common chips that were missing from the library (none existed anywhere in the components repo). Generator `~/simulide_74xx_bugs/bench/rebuild/mkquick.py`, benches added to `gen/bench8.py` and `gen/bench10.py`, re-bench all with `~/simulide_74xx_bugs/bench/regress_quick8.sh` (PASS 8/8 from the library).

| Chip | Made from | Notes | Bench |
|---|---|---|---|
| 7428 | copy of 7402 | quad 2-input NOR buffer, same pinout | 256/256 (all inputs) |
| 7437 | copy of 7400 | quad 2-input NAND buffer, same pinout | 256/256 |
| 7438 | copy of 7403 | quad 2-input NAND buffer, open collector, same pinout | 256/256 |
| 7440 | copy of 7420 | dual 4-input NAND buffer, same pinout | 256/256 |
| 74132 | copy of 7400 | quad 2-input Schmitt NAND: gate input thresholds 3 V / 2 V, the values the library 7414 uses (the real LS132 is about 1.7 V / 0.9 V) | 256/256 (logic; hysteresis not benched) |
| 7447 | copy of 7446 | BCD to 7-segment, open collector: same logic as the 7446 (the real chips differ only in output voltage rating, 15 V vs 30 V) | 26/26 (bench10, same test as the 7446) |
| 74125 | new: 4 tristate Buffer components | quad bus buffer, one active-low enable per gate (`!1OE`..`!4OE`, bubbles on the logic symbol) | 256/256; negative control (74126 benched as 74125): 240/256 fail |
| 74126 | new: 4 tristate Buffer components | as 74125 with active-high enables (`1OE`..`4OE`) | 256/256 |

The buffer gates (7428, 7437, 7438, 7440) behave as the plain gates: SimulIDE outputs have no current limit, so the higher drive of the real chips makes no difference here. **User (2026-12-24):** 74125 and 74126 rearranged (saved by 2.1.0-RC1, enables kept, re-bench PASS 8/8); the other six checked in the GUI: OK. Pinouts were written from memory (standard pinouts: 7428 = 7402, 7437/7438/74132 = 7400, 7440 = 7420, 7447 = 7446; 74125/74126: 1 !1OE, 2 1A, 3 1Y, 4 !2OE, 5 2A, 6 2Y, 8 3Y, 9 3A, 10 !3OE, 11 4Y, 12 4A, 13 !4OE). Added to `74IC.xml` in numeric order.


### 4.8 New chips: monostables 74122, 74123, 74221 (2026-12-24)

Script chips `mono122`, `mono123`, `mono221`, written from the TI datasheets (SDLS043 for '122/'123, SDLS213B for '221; pinouts and function tables checked on the scanned pages). Generator `~/simulide_74xx_bugs/bench/rebuild/mkmono.py`, bench `gen/bench23.py`, re-bench with `~/simulide_74xx_bugs/bench/regress_mono3.sh` (PASS 3/3 from the library).

**Timing, as on the real chips:** the timing capacitor goes between C and RC, the resistor from RC to Vcc (74122: or connect Rint to Vcc, a 10 kΩ Resistor inside the subcircuit between Rint and RC, as the datasheet). A trigger discharges the capacitor through a MOSFET in the subcircuit (RDSon 1 Ω, RC to ground, gate driven by the script); then it charges through the resistor and the pulse ends at a threshold. The C pin is tied to ground in the subcircuit (datasheet: "the Cext node is already tied to the ground lead internally").
- 74122, 74123: tw = 0.35·R·C (datasheet Figure 7: K = 0.37 at 0.01 µF, 0.34 at 0.1 µF, 0.33 at ≥ 1 µF; one value chosen). Retriggerable. !CLR low ends the pulse; !CLR rising with A low and B high triggers (function table).
- 74221: tw = ln2·R·C ≈ 0.7·R·C (datasheet). Not retriggerable. !CLR rising triggers only if A was high or B low while !CLR was high (function table footnote ‡).
- Measured (10 kΩ): 74122/74123 36.5 µs with 10 nF (theory 35), 351.5 µs with 100 nF (350); 74221 70.5 µs (69.3), 694.5 µs (693). The extra ~1.5 µs is the discharge (one or two 1 µs simulation steps).
- Two simulator details found on the way: `IoPin.setImpedance()` has no effect on an open-collector pin (the output impedance is set again on every state change), so a script pin cannot discharge a capacitor fast (40 Ω): hence the MOSFET. While the MOSFET conducts, the RC node reads below the capacitor voltage (by ~0.08 V at 100 nF), so the end threshold is computed from the first reading after the MOSFET turns off; with the reading taken during discharge the pulses were 4 % short.

| Chip | Bench (10 kΩ, 10 nF, ±3 µs window at the pulse end) |
|---|---|
| 74123 | 570/570: A falling, B rising, no-trigger cases, retrigger, clear ends the pulse, clear rising triggers, both halves together |
| 74221 | 1114/1114: same, retrigger ignored, clear rising only after conditioning (footnote ‡) |
| 74122 | 224/224 with Rint to Vcc (no external resistor) |

Negative controls: the 74221 benched as a 74123 fails 195/570, the 74123 as a 74221 fails 317/1114.

Not modelled: the Schmitt hysteresis of the B inputs (script input pins use the default threshold); the minimum pulse with Cext = 0 (here the pulse needs a capacitor); K changing with Cext (one K for the '122/'123). Labels: active-low inputs `!1A`/`!A1` on the logic symbol with bubbles, `1A`/`A1` on the DIP as TI writes them; `1C`, `1RC`, `Rint` as on the 74121. Layout rearranged by the user (saved 2.1.0-RC1 rev 261222), re-bench PASS 3/3 (`regress_mono3.sh`). Added to `74IC.xml`.


### 4.9 New chip: 744066 quad bilateral switch (2026-12-24)

From the TI CD74HC4066 datasheet (Rev. E, text layer): pinout 1 1Y, 2 1Z, 3 2Z, 4 2Y, 5 2E, 6 3E, 7 GND, 8 3Y, 9 3Z, 10 4Z, 11 4Y, 12 4E, 13 1E, 14 VCC; nE high: switch on. Each switch is a MuxAnalog with 1 address bit: address = nE, channel 1 = nZ (channel 0 left open), input = nY, enable tied to ground in the subcircuit. RON = 30 Ω (datasheet at VCC = 4.5 V: typ 25 Ω with the signal at VCC or GND, 35 Ω over the full range). Generator `~/simulide_74xx_bugs/bench/rebuild/mk4066.py`, bench `gen/bench24.py`, re-bench with `~/simulide_74xx_bugs/bench/regress_4066.sh` (PASS 2/2 from the library).

| Bench | Result |
|---|---|
| Digital, both directions: every nE combination, Y driven → Z read and Z driven → Y read (off: pull-up) | 128/128 |
| Analog: 5 V → 1Y, 1Z → 1 kΩ → ground, tester reads the voltage: off 0.0005 V, on 4.854 V (5·1000/1030), within 10 mV | 3/3 |

Not modelled: RON changing with the signal voltage and VCC, off leakage, charge injection. The control input threshold is the MuxAnalog's 2.5 V. Added to `74IC.xml`. Rearranged by the user (saved by 2.1.0-RC1), re-bench PASS 2/2.


### 4.10 New chip: 744046 phase-locked loop (2026-12-24)

Script chip `pll4046`, written from the TI CD74HC4046A datasheet (SCHS204J; pinout, pin descriptions and phase comparator descriptions from the text, VCO from the typical curves). Pinout: 1 PCPOUT, 2 PC1OUT, 3 COMPIN, 4 VCOOUT, 5 INH, 6 C1A, 7 C1B, 8 GND, 9 VCOIN, 10 DEMOUT, 11 R1, 12 R2, 13 PC2OUT, 14 SIGIN, 15 PC3OUT, 16 VCC. Generator `~/simulide_74xx_bugs/bench/rebuild/mk4046.py`, bench `gen/bench26.py`, re-bench with `~/simulide_74xx_bugs/bench/regress_4046.sh` (PASS 4/4 from the library).

- **Phase comparators** (datasheet text): PC1 = SIGIN xor COMPIN; PC2 = positive edge phase/frequency detector with 3-state output (SIGIN leads: high, lags: low, else 3-state), PCPOUT high while PC2 is 3-state (lock indicator); PC3 = RS flip-flop set by SIGIN rising, reset by COMPIN rising.
- **VCO**: C1 between C1A and C1B, R1 to GND, optional R2 to GND (offset). The R1 pin is held at VCOIN − 0.4 V and the R2 pin at 0.9·VCC through a 100 Ω sense resistance, so the script measures the currents I1 = (VCOIN − 0.4)/R1 and I2 = 0.9·VCC/R2 (the real VCO is current driven too). C1 is measured at the start (1 µA for 20 µs). f = (I1 + I2)/(4·C1·0.116 V), i.e. f ≈ 2.15·(VCOIN − 0.4)/(R1·C1) + 9.7/(R2·C1): fitted to the typical curves at VCC = 4.5 V (Figure 18: 266 Hz vs ≈ 290 Hz at VCOIN = 2.25 V, 86 vs ≈ 100 Hz at 1 V; Figure 19: 13.9 vs ≈ 14 kHz at 4 V; Figure 27: offset 4.4 vs ≈ 5 kHz). VCOOUT (50 % duty) is made with timed events, so the frequency does not depend on the simulation step. DEMOUT = VCOIN (25 Ω, datasheet RD). INH high: VCO stopped (VCOOUT low), DEMOUT off.

| Bench | Result |
|---|---|
| Phase comparators: 200 random SIGIN/COMPIN edges, PC1, PC2 (3-state seen through 10 kΩ to 2.5 V), PC3, PCPOUT against a model of the datasheet text | 800/800 |
| VCO R1 = 100 kΩ, C1 = 1 nF: VCOIN 1.0 / 2.5 / 4.0 V → 12918 / 45214 / 77509 Hz (model 12931 / 45259 / 77586, tolerance 0.5 %), DEMOUT, INH | 8/8 |
| VCO R1 = 47 kΩ, R2 = 470 kΩ, C1 = 10 nF: VCOIN 0.2 / 1.5 / 3.0 / 4.5 V (offset alone at 0.2 V: 2063 Hz) | 10/10 |
| PLL with PC2: tester square wave → SIGIN, VCOOUT → COMPIN, PC2OUT → 10 kΩ → VCOIN, 1 kΩ + 100 nF to GND: locks to 30 kHz (VCO 29997 Hz, VCOIN 1.75 V), then to 45 kHz (44997 Hz, 2.44 V) | 2/2 |

Not modelled: the self-biasing SIGIN amplifier (small AC signals need full logic levels here), VCO nonlinearity near the supply rails, temperature, C1 changed while running (C1 is measured once at the start), C1A/C1B waveform (they stay low; the VCO timing is computed). VCC taken as 5 V. Pin labels shortened (user, 2026-12-24: the datasheet names made the DIP and logic symbol too wide): "OUT"/"IN" dropped (PCP, PC1, PC2, PC3, COMP, SIG, DEM), VCOOUT → VCO, VCOIN → VCOI; ids keep the datasheet names; logic symbol width 6 → 5. Re-bench PASS 4/4. Layout rearranged by the user (saved 2.1.0-RC1 rev 261222), re-bench PASS 4/4. Added to `74IC.xml`.


### 4.11 744051, 744052, 744053: on-resistance (2026-12-25)

Checked against the TI CD74HC4051/4052/4053 datasheet (SCHS122O): pinouts and function tables match (the 744053 keeps the Nexperia names S1/S2/S3 and nY0/nY1/nZ for TI's S0/S1/S2 and A/B/C channels; each Sn switches unit n). The switches (MuxAnalog) had `Impedance="1 Ω"`; the datasheet gives RON 70 Ω typical at VCC − VEE = 4.5 V (60 Ω at 6 V, 40 Ω at ±4.5 V), so all six MuxAnalog now use **70 Ω**.

New analog bench `~/simulide_74xx_bugs/bench/gen/bench27.py` (built with the `simulide-circuit-files` / `simulide-headless-test` skills), re-bench with `regress_405x.sh` (PASS 3/3): each common pin driven with 5 V through 1 Ω, every channel pin loaded with 1 kΩ to ground and read; for every select and enable combination the ON channels must read 5·1000/1071 = 4.669 V (±10 mV) and all others 0 V. Expected values from the datasheet function tables.

| Chip | Analog checks | 1 Ω version (negative control) | Digital bench (both directions, `regress_new64.sh`) |
|---|---|---|---|
| 744051 | 128/128 | 8 fails (4.990 V on the ON channel) | pass |
| 744052 | 64/64 | 8 fails | pass |
| 744053 | 96/96 | 24 fails | pass |

Not modelled: VEE (negative analog supply; pin not connected, signals below GND pass anyway), RON variation with signal voltage and supply, break-before-make timing, OFF leakage.

### 4.12 744067, 744016: on-resistance (2026-12-26)

Same check as 4.11, against TI CD74HC4067 (SCHS209D) and CD74HC4016 (SCHS199C): pinouts match the datasheets. The value used is the same as for the 4051 family: typical RON at VCC 4.5 V with the signal at VCC or GND (the datasheets also give a typical over the whole signal range, VCC to GND: 90 Ω and 85 Ω).

| Chip | Was | Datasheet (typ, 4.5 V) | Now | Analog checks (bench27) | Old value (negative control) | Digital bench (`regress_new64.sh`) |
|---|---|---|---|---|---|---|
| 744067 | 1 Ω | 70 Ω | **70 Ω** | 512/512 (16 selects × !E, 16 channels) | 16 fails (4.990 V on the ON channel) | pass |
| 744016 | 150 Ω | 45 Ω | **45 Ω** | 64/64 (16 En combinations, 4 switches) | 32 fails (4.344 V instead of 4.780 V) | pass |

bench27 now covers all five analog switch chips; `regress_405x.sh` prints PASS 5/5. With the 744066 (30 Ω, section 4.9, bench24) every analog switch in the library has its datasheet on-resistance.

---

## 5. Still to do

| Chip | Suspected issue |
|---|---|
| 744515 | Outputs go high through 20 kΩ pull-ups on inhibit (weak high, real CD4515 drives high). Could be done exactly with an output stage of gates, if needed |
| 74157 | Works, but disabled → low relies on the tri-stated `Mux` output reading 0 at the buffer. Could get the 74158 OR-gate treatment (AND with E) to be robust |
| New chips | DIP pinouts to verify in 4.3 and 4.4 |
| Pinout not verified | 74115: no datasheet found. Function benched (98/98) as a dual J-K with data lockout and clear, same as the 74111 without preset |
| Rebuild with newer components | Several ported subcircuits (the ones converted from `.sim1`) were built from gates and flip-flops because the components did not exist then. Rebuild them with today's components (in progress, see 4.6: 7499, 74597, 74182, 7497, 7496, 7494, 74381, 74382, 74582, 74502, 74503, 74504, 74643 done) |

---

## 6. Notes

- **Headless bench**: `simulide -test <folder>` runs every `.sim1`/`.sim2` in the folder, so the chip under test goes in `<folder>/data/` (subcircuits are searched there too). The tester is a scripted MCU (`tester/tester.mcu`, `.as`, `_LS.package`); its pins are `tester-1-PORTA0` etc.
- Run with `XDG_DATA_HOME=<temp dir>`: an open GUI keeps `~/.local/share/simulide/backup.sim2`, and a headless start then waits on the "SimulIDE crashed" dialog. The temp dir also keeps the user's `simulide.ini` untouched.
- Open inputs read low in SimulIDE (real TTL reads high). Internal pull-ups were added only where the datasheet relies on "open = high" for control inputs.
- Bench runner: `simulide -test` never ends a circuit without a Test Unit and does not exit after the batch, so each bench used to wait for the external timeout (60–120 s). The runner now stops SimulIDE as soon as the tester prints DONE: about 1 s per chip. See `docs/TEST_AUTOMATION_PROPOSAL.md`.
- **Do not re-save old-format files (rev < 250602 with `invertPins`) with a build that lacks the loader fix (3.1).** Such a build loads the old toggle lists with the new meaning, which clears inversions, and saves the broken state as a new-format file. This happened on 2026-12-21 with the GUI layout pass (`build_22`) on 74166, 74168, 74169, 74323, 74590, 74591: the correct full lists were then written by hand (defaults + properties + old toggles, e.g. 74590 `BinCounter` = `Pin_dir,Pin_rst,Pin_rco`) keeping the new layout, and all six benches pass again. Broken copies kept in the scratch backup `resaved_broken/`.
- GUI tests of anything that depends on section 3 need a build with the `src/` changes (only `build_L64` has been rebuilt).
- The `74.zip` archives (`components/`, `linux/`, `windows/`, `macos/`) and the copies in `~/.local/share/simulide/components*/` are not updated yet.
