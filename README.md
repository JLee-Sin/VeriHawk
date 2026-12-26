# VeriHawk

VeriHawk is a Vim plugin that turns Verilog and SystemVerilog into an interactive block diagram, with estimated area and timing, without running synthesis.

Open a file or highlight part of it, run one command, and a diagram opens in your browser. Submodules appear as blocks with labeled pins, wires show how they connect, and logic written directly in the module appears as recognizable structures such as registers, adders, multipliers, MACs and shift registers. A small language model running on your own machine names and explains what it sees, and every inferred label shows how certain it is.

> [!IMPORTANT]
> **VeriHawk is in early development and can't be used yet.** This README describes the intended design. See the [roadmap](#roadmap) for what is done.

## Contents

- [Example](#example)
- [Features](#features)
- [How it works](#how-it-works)
- [Area and timing estimates](#area-and-timing-estimates)
- [Certainty](#certainty)
- [The language model](#the-language-model)
- [Planned usage](#planned-usage)
- [Limitations](#limitations)
- [Roadmap](#roadmap)
- [Related projects](#related-projects)
- [License](#license)

## Example

Given this module, where the source for `mystery_ip` isn't available:

```systemverilog
module mac_top (
  input  logic               clk, rst_n, en,
  input  logic signed [15:0] a, b,
  output logic signed [31:0] y,
  output logic               irq
);
  logic signed [31:0] acc;
  logic        [7:0]  en_hist;
  logic               vld;

  ctrl       u_ctrl (.clk(clk), .rst_n(rst_n), .en(en), .vld(vld));
  mystery_ip u_ip   (.clk(clk), .start(en_hist[7]), .din(acc), .irq(irq));

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)   acc <= '0;
    else if (vld) acc <= acc + a * b;

  always_ff @(posedge clk)
    en_hist <= {en_hist[6:0], en};

  assign y = acc;
endmodule

module ctrl (input logic clk, rst_n, en, output logic vld);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) vld <= 1'b0;
    else        vld <= en;
endmodule
```

VeriHawk should draw something like this:

```mermaid
flowchart LR
  en([en])
  a([a])
  b([b])
  y([y])
  irq([irq])

  ctrl["<b>u_ctrl</b><br/>ctrl"]
  mac["<b>acc</b><br/>MAC: 16×16 multiply,<br/>32-bit accumulator"]
  sr["<b>en_hist</b><br/>8-bit shift register"]
  ip["<b>u_ip</b><br/>mystery_ip<br/>(source not found)"]

  en -->|en| ctrl
  en --> sr
  ctrl -->|vld| mac
  a -->|16| mac
  b -->|16| mac
  mac -->|32| y
  mac -->|din, 32| ip
  sr -->|start| ip
  ip -->|irq| irq

  style ip stroke-dasharray: 5 5
```

Clock and reset are shown as labels on each block instead of wires, which keeps larger diagrams readable.

## Features

All of these are planned:

- **Block view of any module.** Submodules, pins, wires, parameters and bit widths.
- **Recognized structures.** Registers, adders, multipliers, MACs, shift registers, counters, muxes, memories and state machines are drawn as single blocks with a name and size.
- **Works on part of a file.** Highlight some lines to see only that logic.
- **Tolerates incomplete code.** Missing submodules and unfinished edits still produce a diagram.
- **Area and timing estimates.** For each block and for the whole module, with the slowest path highlighted.
- **Visible certainty.** Parsed facts, rule matches and model guesses are clearly told apart.
- **Linked to the editor.** Click a block to jump to its source line in Vim.
- **Private.** Your code is never sent to a remote service.

## How it works

The main design rule is that **the parser decides what exists, and the language model only describes it.** Language models are unreliable at tracing connections, and a single invented wire would make the whole diagram untrustworthy. The model can therefore add labels, groups and explanations to blocks the parser found, but it can't create blocks or wires.

```mermaid
flowchart LR
  vim["Vim plugin"] -->|file and selection| parser["Parser<br/>(slang)"]
  parser --> blocks["Block graph"]
  rules["Structure rules"] <--> blocks
  cost["Area and timing<br/>model"] <--> blocks
  llm["Local LLM<br/>(Qwen3.5-4B)"] <-->|labels only| blocks
  blocks --> gui["Browser GUI"]
  gui -->|jump to line| vim
```

1. **Vim plugin.** Sends the file and any highlighted range to a local background process.
2. **Parser.** [slang](https://github.com/MikePopoloski/slang) parses the design and resolves parameters, bit widths and connections. This is elaboration, not synthesis: no logic is optimized or mapped to gates. The whole file is always parsed, even for a selection, because a fragment on its own is missing the declarations that give its signals meaning.
3. **Block graph.** The central data structure: blocks, pins, wires, widths and source locations. Every other stage reads it or adds notes to it.
4. **Structure rules.** Fixed patterns recognize common hardware. For example, a register that adds a product to itself is a MAC.
5. **Area and timing model.** Computes estimates from the operators and widths in the graph.
6. **Local LLM.** Names logic the rules don't cover, groups related blocks, suggests what missing modules might do, and explains the slowest path.
7. **Browser GUI.** A page served from your machine, using [elkjs](https://github.com/kieler/elkjs) for layout and SVG for drawing.

The diagram appears as soon as parsing finishes, and the model's labels fill in afterwards. Without a model, everything except step 6 still works.

## Area and timing estimates

Estimates come from formulas, not from the language model.

- **Area** adds up a cost for each operator and register, based on its type and bit width.
- **Timing** adds up operator delays along each path between registers and reports the longest.

The costs will be calibrated by synthesizing a set of sample designs during development. Users never need a synthesis tool.

These figures are for comparing options early, not for signoff. They will be shown as ranges, and timing will be more useful for finding the slowest path than for predicting an exact clock speed. Modules with missing source are left out of the totals and reported as unknown.

Whether the first version targets FPGAs (LUTs, flip-flops and DSPs) or ASICs (gate counts) is still to be decided.

## Certainty

Language models tend to overstate their confidence when asked how sure they are, so VeriHawk doesn't ask. Certainty depends on where each piece of information came from:

| Source | Example | Shown as |
|---|---|---|
| Parsed | `acc` is a 32-bit register | Fact, with no percentage |
| Rule match | `acc` and its multiplier form a MAC | High certainty, with the rule's name |
| Model | `mystery_ip` might be a FIFO | A percentage, based on how often repeated runs agree |
| Estimate | Area and timing | A range, plus how much of the design was covered |

The model's percentages will be checked against a set of hand-labeled designs, so that 80% means the label is right about 80% of the time.

## The language model

The default model is [Qwen3.5-4B](https://huggingface.co/Qwen/Qwen3.5-4B), run locally through [Ollama](https://ollama.com). It is free, licensed under Apache 2.0, and was chosen to fit on a GPU with 4 GB of memory. The `qwen3.5:4b` download is about 3.1 GiB, using 4-bit quantization.

The first version uses the model as released, with no additional training. Its replies are restricted to a fixed JSON format, and any reply that refers to a block that doesn't exist is discarded. Fine-tuning will be considered only if the released model does poorly on the labeled designs.

## Planned usage

There is nothing to install yet. The intended commands are:

| Command | Action |
|---|---|
| `:VeriHawk` | Show the current file |
| `:'<,'>VeriHawk` | Show only the highlighted lines |

Expected requirements:

- Vim 9 with `+job` and `+channel`, or Neovim
- Python 3.11 or later
- A modern web browser
- Ollama, for model-generated labels (optional)

## Limitations

- **Multi-file projects** need include paths, macros and packages to parse fully. VeriHawk will read `.f` file lists for this. Without them, some widths and connections may be unknown.
- **Missing modules** can be drawn from how they are connected, but their pin directions, contents and cost can't be known for certain.
- **Unusual logic** may be labeled poorly by a model this small.
- **Very large modules** need grouping and collapsing to be readable.
- **Estimates** don't include wire delay, placement, or the optimizations a synthesis tool would make.

## Roadmap

- [ ] **1. Diagram.** Vim command, parser, block graph and browser view with jump-to-source
- [ ] **2. Structures and estimates.** Structure rules, plus a calibrated area and timing model
- [ ] **3. Local model.** Labels, grouping, explanations and certainty, tested on hand-labeled designs
- [ ] **4. Extensions.** A [Model Context Protocol](https://modelcontextprotocol.io) (MCP) server so that AI coding tools can query the block graph, and fine-tuning if testing shows it is needed

## Related projects

- [netlistsvg](https://github.com/nturley/netlistsvg) draws schematics from Yosys netlists.
- [d3-hwschematic](https://github.com/Nic30/d3-hwschematic) is a browser-based hardware schematic viewer that also uses ELK for layout.
- [MasterRTL](https://github.com/hkust-zhiyao/MasterRTL) is a research project that estimates power, performance and area before synthesis.

## License

VeriHawk is released under the [MIT License](LICENSE). Its main dependencies have their own licenses: slang is MIT, elkjs is EPL-2.0 or GPL-3.0-or-later, and Qwen3.5-4B is Apache 2.0.
