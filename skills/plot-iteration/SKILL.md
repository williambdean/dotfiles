---
name: plot-iteration
description: >
  Iterative workflow for refining a single Python visualization (matplotlib,
  altair) in isolation — extract the plotting function, mock the data, and run a
  create → show → critique → iterate loop in a scratch directory so the larger
  session stays clean. Data visualization has many purposes, but it always helps
  understand. Use when deep-diving on one figure from a larger analysis
  (Jupyter/Marimo notebook, analysis script) and returning to it — or when asked
  to iterate, refine, or polish a specific plot, chart, or figure. Keep the
  human in the loop: render fast to understand, design deliberately to
  communicate.
---

# Plot Iteration

## When to Use

Load this skill when:
- You are deep-diving on ONE figure pulled out of a larger analysis (notebook,
  analysis script, or report) and will return to the larger session.
- You are asked to "iterate on", "refine", "polish", or "make a figure look
  better".
- You want to isolate plotting logic and mock data so a figure can be rendered
  and critiqued quickly.
- You need to decide what a figure should look like before committing real
  (possibly slow) data to it.

This is a workflow for *how to iterate on a figure*, not a reference for any
specific plotting library. Library mechanics live in `examples.md`.

## Core Principles

### Data visualization has many purposes, but it always helps understand.

The first question for any figure is: **what is this for?**

- **Exploratory** — you are trying to understand the data yourself. Render
  fast, iterate cheaply, skip the design sketch. Ugly is fine; insight is the
  point.
- **Presentation** — you are trying to make a point for an audience. Design
  before code, critique against a rubric, match polish to the stakes.

The two are a spectrum, not a binary, and the same figure often moves along it:
*early iterations are for your understanding; later iterations are for your
audience's understanding.* Decide where you are at each pass.

### Keep the human in the loop.

You (the user) are the final critic. The agent renders, inspects its own
output, and proposes changes, but never declares the figure "done" — the human
signs off. A figure should say ONE point; anything that does not serve that
point is a candidate for removal, not decoration.

### The deep-dive is temporary.

You are usually inside a larger session with a bigger purpose. This skill is
the deliberate act of isolating one figure — its data, its function, its
feedback loop — going deep, and then coming back. Isolation is intentional and
bounded, not a detour. The exit (Step 5) matters as much as the entry.

### Keep artifacts out of the workspace.

Iteration produces many files (`v1.png`, `v2.png`, `explore.html`, mock
scripts). They are scaffolding, not deliverables — render them into a scratch
directory so the analysis, notebook, and repo stay clean. Write only the
approved final figure back to the real location in Step 5, then clear the
scratch space.

### Discipline.

- Change **one thing per iteration**. Changing everything at once makes it
  impossible to tell what worked.
- **Version your outputs** (`v1.png`, `v2.png`) so you can diff and fall back.
- **Know when to stop.** Match polish to stakes: a quick internal check needs
  80% polish; a report cover needs 99%. A chart can always be improved; aim for
  "good enough to serve the purpose".

## The Workflow: Enter → Isolate → Deep dive → Return

```
Larger analysis / session (Jupyter, Marimo, script)
   │
   ▼
ISOLATE    pick one figure, mock its data, extract its plotting function
   │
   ▼
DEEP DIVE  Step 0  question & intended encoding (design before code)
           Step 1  establish the data domain
           Step 2  isolate & mock
           Step 3  render & show  (into a scratch directory)
           Step 4  critique-driven feedback loop  ◄──── iterate
   │
   ▼
RETURN     swap mock for real data, re-attach to the analysis, write the
           approved figure home, clear scratch — back where you started
```

## Step 0 — Question & Intended Encoding (design before code)

Required for presentation figures; optional for exploratory ones.

Write, in one sentence, the question the figure answers. Multiple questions in
one chart is the most common failure. Then make the encoding decisions explicit
*before* rendering, using the perception cheat sheet:

- **Accuracy ranking** (Cleveland & McGill 1984; Heer & Bostock 2010): for
  comparing magnitudes, position on a common scale > position on non-aligned
  scales > length > angle/slope > area > color. Prefer position/length. This is
  why bars beat pies and dot plots beat bars.
- **Proportional ink**: bars must start at 0; never truncate a bar axis.
- **Color has four jobs**: qualitative (distinguish categories — use hue),
  sequential (magnitude — use luminance), diverging (above/below a midpoint),
  highlight (draw the eye to one thing). Only ~6–12 hues are discriminable, so
  don't overload; prefer colorblind-safe palettes (Okabe-Ito, viridis,
  ColorBrewer).
- **Small multiples / facets** compare across categories well, but keep the
  scales consistent between panels.

Present the design as a short text sketch (chart type, what maps to x/y/color,
title, layout) and get a quick confirmation before rendering.

## Step 1 — Establish the Data Domain

Before mocking data, pull the essential characteristics from the real analysis:

- **Variable types**: continuous, categorical, datetime, counts.
- **Value ranges**: expected X/Y domain (min, max, typical spread).
- **Edge cases**: zeros, negatives, NaNs, missing categories, single-value
  series, extreme outliers, order-of-magnitude spread (log scale?).
- **Grouping**: how many categories, their names and ordering (drives color and
  legend).

Five minutes of `df.info()` / `df.describe()` here prevents hours of debugging
later. Write down the domain — it becomes the spec for the mock data and the
axis/limit/label decisions.

## Step 2 — Isolate & Mock

**Isolate the plotting logic** into one function:

```python
def make_figure(df, **tweaks):   # data in, figure out
    ...
```

- No data loading or I/O inside the function — data comes in, figure comes out.
- Tunables (palette, labels, limits, figsize, annotations) are parameters, so
  each iteration is a one-line call.

**Mock the data**: a small synthetic dataset that reproduces the shape AND the
edge cases from Step 1. Deterministic (fixed RNG seed) so re-renders are
comparable. Cheap to rebuild. It lives next to the plotting function, not in
the analysis. This is what makes iteration fast when the real data comes from a
slow pipeline.

## Step 3 — Render & Show (into a scratch directory)

Create one scratch directory per iteration session and keep every render there:

```bash
SCRATCH=$(mktemp -d -t plot-iteration)
```

Render to a file, then show two ways: `open` for the human, Read tool for the
agent's self-inspection (opencode's Read tool renders images). This closes the
loop without a GUI. (On this machine `python3` has no `_tkinter`, so
`plt.show()` is not a reliable path — prefer files.)

**Matplotlib**
```python
fig.savefig("v1.png", dpi=150, bbox_inches="tight")
```
Then `open "$SCRATCH/v1.png"` (macOS) and Read `$SCRATCH/v1.png`.

**Altair**
```python
chart.save("v1.html")                        # standalone HTML → open in browser
chart.save("v1.png")                         # static PNG (needs vl-convert-python) → Read/open
chart.save("v1.html", inline=True)           # offline HTML (needs vl-convert-python)
chart.save("v1.html", embed_options={"renderer": "svg"})
```
Note: an Altair chart embeds its data in the file — a mock or aggregated
dataset keeps that safe.

**Notebooks** (Jupyter, Marimo) render inline, but still write the figure to
the scratch directory so the iteration loop has a stable artifact to Read and
`open`.

**Execution**: for an ephemeral script use `uv run --with ...` (see the
`uv-scripts` skill); for a persistent kernel that holds expensive state use the
`headless-kernel` harness (which already supports `savefig` + `open`).

### Inspecting Figures Programmatically

When the human reports a layout issue (overlap, wrong gap, clipped text), inspect
the figure's actual positions before guessing at a fix:

- **`ax.get_position()`** — returns the axes bounding box `[x0, y0, x1, y1]` in
  figure coordinates (0–1) *after* `tight_layout()` or `subplots_adjust()` runs.
  The top edge (`y1`) is the key number for title/subtitle placement.
- **`fig.texts`** — list of all `Text` artists in the figure. Each has
  `.get_position()`, `.get_text()`, and `.get_fontsize()`. Print them to see where
  each text element actually landed.
- **Read tool** — the Read tool renders PNG/PDF files as attachments, so you can
  visually inspect the figure without a GUI.

Debug snippet — print after `tight_layout()`:

```python
pos = ax.get_position()
print(f"axes: x={pos.x0:.3f}–{pos.x1:.3f}  y={pos.y0:.3f}–{pos.y1:.3f}")
for t in fig.texts:
    tp = t.get_position()
    print(f"  text @ ({tp[0]:.3f}, {tp[1]:.3f}): {t.get_text()!r}")
```

### Placing Text Above Axes (title, subtitle)

When `va="top"`, the y coordinate is the **top** of the text — it extends
**downward**. To place text above the axes without overlap, account for text
height in figure coordinates:

```python
text_height = font_size_pt / 72 / figure_height_inches   # convert pt → figure units
subtitle_y = axes_top + gap + subtitle_height             # subtitle bottom = axes_top + gap
title_y = subtitle_y + title_height + small_gap           # title sits above subtitle
```

### Pitfall: `bbox_inches="tight"` overrides `tight_layout(rect=...)`

If you use `tight_layout(rect=[0, 0, 1, 0.92])` to reserve space and then
`savefig(out, bbox_inches="tight")`, the savefig re-computes the bounding box and
**overrides your layout**. Either:

- Remove `bbox_inches="tight"` from `savefig` (use the layout as-is), or
- Don't use `tight_layout(rect=...)` — compute positions after plain
  `tight_layout()` instead.

## Step 4 — Critique-Driven Feedback Loop

For each pass:

1. Render and show (Step 3).
2. **Self-critique against the rubric** below — the agent inspects the rendered
   figure via the Read tool and reports what fails.
3. **Ask the human one specific question** per pass (e.g. "The y-axis starts at
   600 — should it start at 0?", "Should the spike weeks be annotated?").
4. Change **one thing**, re-render, version the output.
5. Repeat until the human signs off.

Start each pass by re-confirming where you are on the spectrum: *"Is this to
help you understand, or to make a point?"* — it sets whether this pass is fast
exploration or rubric-driven polish.

### Critique Rubric

| Axis | Ask | Fail signals |
| ---- | --- | ------------ |
| Data accuracy | Does the figure faithfully represent the data? | wrong aggregation, truncated axis, bars not from 0, proportional-ink violation, missing data presented as absence |
| Lexical | Are title, axis labels, legend, ticks, and units correct and complete? | generic title ("Sales over time" → "Spike weeks drove Q3 growth"), unlabeled axes, no units, wrong legend |
| Encoding | Is the channel right for the data type? | area for magnitude, hue for ordered values, too many colors, position available but unused |
| Color & accessibility | Is color doing one of its four jobs, safely? | rainbow/ordered hue for magnitude, no colorblind check, low contrast, >~8 hues |
| Layout & occlusion | Is everything legible? | overlapping labels, clipped text, cramped legend, wrong figsize/dpi. If the human reports overlap/gap, inspect `ax.get_position()` and `fig.texts` before adjusting — don't guess. |

### Versioning

Keep each approved-pass output in the scratch directory: `v1.png`, `v2.png`,
... Only the final figure (as `final.png` or `final.html`) gets written home in
Step 5.

## Step 5 — Return (Port Back)

The exit is part of the process:

1. **Swap mock → real data** with the identical function signature.
2. **Verify the real schema** matches what the mock assumed (column names,
   dtypes, date ordering).
3. **Re-render in the analysis** (notebook cell, script, marimo block) with the
   real data.
4. **Re-check edge cases** that only exist in real data (a null your mock
   didn't cover, a category that dropped out).
5. **Write the approved figure home** (to its real location in the analysis),
   then **clear the scratch directory**.
6. Confirm the figure still says its one point — then resume the larger session.

## Related Skills

- `headless-kernel` — persistent Python kernel, `savefig` + `open` plotting path.
- `uv-scripts` — one-off Python scripts with inline deps for the render step.

## Further Reading

- Cleveland & McGill (1984) — graphical perception accuracy ranking.
- Heer & Bostock (2010) — crowdsourced replication of Cleveland & McGill.
- Mackinlay (1986) — encoding effectiveness by data type.
- Wilke, *Fundamentals of Data Visualization* (2019) — proportional ink, color,
  small multiples, data vs context.
- Tufte, *The Visual Display of Quantitative Information* (2001) — data-ink
  ratio, lie factor (read with Wilke's "within reason" caveat).
- Munzner, *Visualization Analysis & Design* (2014) — marks, channels,
  expressiveness, effectiveness.
- Few, *Data Visualization Effectiveness Profile* — criteria for judging a figure.
- Evergreen & Emery, *Data Visualization Checklist* — 24 scored guidelines.
