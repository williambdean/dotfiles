# Plot Iteration: Worked Examples

Two end-to-end loops: a matplotlib **explanatory** pass and an altair
**exploratory → explanatory** pass. Each shows the full Enter → Isolate → Deep
dive → Return arc with realistic critique rounds, rendering entirely inside a
scratch directory.

## Setup: one scratch directory per iteration session

All versioned renders and mock scripts live here; only the approved final
figure is written home. Export it so the render scripts can read it:

```bash
export SCRATCH=$(mktemp -d -t plot-iteration)
echo "$SCRATCH"
```

Every Python snippet below resolves the scratch dir from the environment:

```python
import os
SCRATCH = os.environ["SCRATCH"]
```

## Example A: Matplotlib — explanatory loop

Larger session: a bakery's weekly sales analysis. Deep-dive on one figure: the
weekly sales trend with the two market-spike weeks annotated.

### A.0 Design sketch

- **Question**: How did weekly sales trend this quarter, and where were the
  spike weeks?
- **Audience**: market summary for a partner. Presentation figure.
- **Encoding**: line, x = week, y = sales €, y from 0. Annotate the two spikes.
  Title states the takeaway.
- **Confirmed**.

### A.1 Domain (from the real analysis)

- x = week (datetime), y = sales in €, typical €600–€1400.
- Edge cases: one NaN week (holiday closure), two market spikes (~€1900), one
  near-zero week.
- Two series: retail and wholesale.

### A.2 Mock data

```python
import os
SCRATCH = os.environ["SCRATCH"]
import numpy as np
import pandas as pd

rng = np.random.default_rng(7)
weeks = pd.date_range("2025-01-05", periods=13, freq="W-SUN")

def mock_sales():
    retail = rng.uniform(400, 700, 13)
    wholesale = rng.uniform(200, 400, 13)
    retail[5] = np.nan                      # holiday closure
    wholesale[9] = 0                        # holiday week, no orders
    retail[3] += 800                        # market spike
    wholesale[10] += 700                    # market spike
    return pd.DataFrame({"week": weeks, "retail": retail, "wholesale": wholesale})

df = mock_sales()
```

### A.3 Plotting function

```python
import matplotlib.pyplot as plt

def make_figure(df, start_at_zero=True, annotate=None, out=None):
    fig, ax = plt.subplots(figsize=(9, 4.5))
    for col, color, label in [
        ("retail", "#0072B2", "Retail"),
        ("wholesale", "#D55E00", "Wholesale"),
    ]:
        ax.plot(df["week"], df[col], color=color, label=label, marker="o")
    if start_at_zero:
        ax.set_ylim(0, ax.get_ylim()[1])
    if annotate is not None:
        for week in annotate:
            y = df.loc[df["week"] == week, "retail"].iloc[0]
            ax.annotate("market spike", xy=(week, y), xytext=(0, 12),
                        textcoords="offset points", ha="center")
    ax.set_ylabel("Sales (€)")
    ax.set_xlabel("Week")
    ax.legend(frameon=False)
    fig.tight_layout()
    if out:
        fig.savefig(out, dpi=150, bbox_inches="tight")
    return fig, ax
```

### A.4 Render & self-critique (round 1)

```python
make_figure(df, annotate=df.week[[3, 10]], out=f"{SCRATCH}/v1.png")
```

`open "$SCRATCH/v1.png"`; agent Reads `v1.png` and critiques against the rubric:

- **Data accuracy**: y-axis autoscales to ~€1800 — the dip weeks get visually
  exaggerated. Fix: keep y from 0.
- **Encoding**: fine.
- **Lexical**: title is a generic chart name — needs a "so what" title.
- **Color**: two hues, colorblind-safe pair — fine.
- **Layout**: spike annotation text collides with the line at week 4 — offset.

### A.4b Debugging layout with programmatic inspection

If the human reports a layout issue (overlap, wrong gap), inspect positions
before adjusting:

```python
# After tight_layout(), before savefig:
pos = ax.get_position()
print(f"axes: x={pos.x0:.3f}–{pos.x1:.3f}  y={pos.y0:.3f}–{pos.y1:.3f}")
for t in fig.texts:
    tp = t.get_position()
    print(f"  text @ ({tp[0]:.3f}, {tp[1]:.3f}): {t.get_text()!r}")
```

Output:

```
axes: x=0.162–0.940  y=0.080–0.880
  text @ (0.162, 0.950): 'Retail and wholesale sales grew through Q1'
  text @ (0.162, 0.920): 'Spike weeks in March and May drove the growth'
  text @ (0.940, 0.010): 'Source: internal sales data'
```

This tells you the exact gap: axes top is at 0.880, subtitle at 0.920 — gap of
0.040 figure units. If that's too large, move the subtitle to 0.895 for a
tighter fit. No guessing needed.

**Accounting for text height**: with `va="top"`, y is the top of the text — it
extends downward. To place text above axes without overlap:

```python
text_height = font_size_pt / 72 / figure_height_inches   # pt → figure units
subtitle_y = axes_top + gap + subtitle_height             # bottom clears axes top
title_y = subtitle_y + title_height + small_gap           # title above subtitle
```

**Pitfall**: `savefig(out, bbox_inches="tight")` re-computes the bounding box
and overrides `tight_layout(rect=...)`. Remove `bbox_inches="tight"` when using
`rect`, or compute positions after plain `tight_layout()`.

### A.5 Refine (round 2)

Change ONE thing: the annotation offset. Re-render `v2.png`. Then in the same
pass set the title to "Retail and wholesale sales grew through Q1, led by two
market weeks".

### A.6 Sign-off

`final.png` in the scratch dir. Human approves.

### A.7 Return

```python
real = load_sales_from_db()          # real, slow pipeline
assert list(real.columns) == ["week", "retail", "wholesale", "market"]
make_figure(real, annotate=real.week[real.market == 1],
            out=f"{SCRATCH}/final.png")
```

Re-check: real data has an extra NaN week and a `market` flag column the mock
didn't include — confirmed handled. Copy `final.png` into the analysis, then
`rm -rf "$SCRATCH"` and resume the session.

## Example B: Altair — exploratory → explanatory

Larger session: market transaction analysis. Deep-dive on the price-vs-quantity
scatter.

### B.0 Exploratory pass (understanding)

Quick render, no sketch, no critique — just look:

```python
import os
SCRATCH = os.environ["SCRATCH"]
import altair as alt
import numpy as np
import pandas as pd

rng = np.random.default_rng(11)
df = pd.DataFrame({
    "price": rng.uniform(3, 9, 200),
    "qty": rng.poisson(12, 200) + (rng.random(200) < 0.05) * 40,
    "category": rng.choice(["bread", "pastry", "cake"], 200),
})
alt.Chart(df).mark_point().encode(
    x="price:Q", y="qty:Q", color="category:N",
).properties(title="Price vs quantity").save(f"{SCRATCH}/explore.html")
```

`open "$SCRATCH/explore.html"`. Observation: a few high-qty outliers (wholesale
orders?) dwarf the cloud; categories overlap heavily.

### B.1 Domain (from the real analysis)

- x = price €3–9, y = qty 0–60, outlier spike to ~60.
- categories = 3, ordered bread < pastry < cake by price.

### B.2 Design sketch (now explanatory)

- **Question**: Do premium categories sell in smaller quantities?
- **Encoding**: scatter, x = price, y = qty, color = category, tooltips. Cap the
  y-domain at 30 and facet the outliers into a second panel. Title states the
  takeaway.
- **Confirmed**.

### B.3 Explanatory render

```python
main = alt.Chart(df[df.qty <= 30]).mark_point(opacity=0.7).encode(
    x=alt.X("price:Q", title="Price (€)", scale=alt.Scale(domain=[2, 10])),
    y=alt.Y("qty:Q", title="Quantity sold", scale=alt.Scale(domain=[0, 30])),
    color=alt.Color("category:N",
                    scale=alt.Scale(scheme="dark2")),
    tooltip=["price", "qty", "category"],
).properties(title="Premium categories sell in smaller quantities", width=500)

outliers = alt.Chart(df[df.qty > 30]).mark_point(opacity=0.7).encode(
    x=alt.X("price:Q", title="Price (€)", scale=alt.Scale(domain=[2, 10])),
    y=alt.Y("qty:Q", title="Quantity sold"),
    color="category:N",
).properties(title="Outliers (wholesale orders?)", width=500)

(main & outliers).save(f"{SCRATCH}/v1.html", embed_options={"renderer": "svg"})
(main & outliers).save(f"{SCRATCH}/v1.png")   # for the Read tool + open
```

`open "$SCRATCH/v1.html"`; agent Reads `v1.png`:

- **Color**: `dark2` hues — fine, but consider an ordered palette since
  categories follow a price order.
- **Layout**: outlier facet present, scales now consistent — good.
- **Lexical**: no source caption yet.

### B.4 Refine (round 2)

Change ONE thing: swap to an ordered qualitative palette (`tableau10`). Re-render
`v2.html` / `v2.png`. Add a source caption. Human signs off as `final.html`.

### B.5 Return

Swap mock for real transactions, verify schema, re-render, confirm the takeaway
holds, copy the figure home, `rm -rf "$SCRATCH"`, resume the analysis.

## Tooling matrix (this machine)

Verified available, so the commands above run as-is:

| Tool | Version | How to get |
| ---- | ------- | ---------- |
| uv | — | Homebrew |
| python3 | — | Homebrew |
| matplotlib | 3.11.1 | `uv run --with matplotlib --with pandas script.py` |
| altair | 6.2.2 | `uv run --with altair --with pandas script.py` |
| vl-convert-python | 1.9.0 | `uv run --with altair --with pandas --with vl-convert-python script.py` |

- No `_tkinter` in `python3` → no matplotlib GUI; use `savefig` + `open`/Read.
- Altair 6 no longer depends on pandas/numpy, so add them explicitly when your
  script builds DataFrames. Altair static PNG/SVG output requires
  `vl-convert-python`.
- macOS `open`; Linux equivalent is `xdg-open`.
