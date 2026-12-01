# MATLAB/Octave Simulation & Algorithm Assistant

[简体中文](README.md) | **English**

> A keyword-routed method library with 26 method families, 28 drop-in examples, 28 self-written solvers and 24 paper reproductions — every number checkable against theory.
> Engineering-grade parameters, runs as-is, results verified line by line.

![Likelihood surface with two equal peaks](figures/lik_2_multimodal.png)

*An equal-weight 2-component Gaussian mixture has two **equal-height** global modes (label swapping). The same maximum-likelihood workflow produces a different surface shape on different data — the shape decides what you may report and which solver to trust.*

## What is this

A **complete AI skill package** and, at the same time, a **standalone algorithm code base**. Both usages work:

| Usage | How |
|---|---|
| **As a skill** | clone the repo, copy the whole directory into `~/.workbuddy/skills/`, then ask the AI: "do envelope-spectrum fault diagnosis on this bearing vibration data" — it reads `SKILL.md`, routes to the right method and runs the code here |
| **As a code base** | go into `examples/`, find the script that matches your data type, edit only the data block, run |
| **As a template** | every example in `examples/` is a contract-based template: the data block sits in the first 25 lines, and a built-in self-check tells you whether the result is trustworthy |

The three usages share the same code; the only difference is whether you read `SKILL.md`.

- ✅ **Octave 11.x and MATLAB R2016b+ compatible** — every example verified on free Octave
- ✅ **Zero add-on packages** — every script is self-contained, no `pkg install` needed
- ✅ **Results come with pass/fail criteria** — `[CHECK] n/m PASS` tells you whether this run is trustworthy, not merely whether it ran

> **Note on output language:** the `[CHECK]` verdict lines and report text are written in Chinese (the project's primary audience). The machine-readable parts are pure ASCII and locale-free: `[KV] key=value` pairs use stable ASCII key names with fixed-width numbers, and the `n/m PASS` summary uses ASCII `PASS`/`FAIL`. Anything that parses output only needs those.

## No Octave? Two free skills are live on the WorkBuddy skill marketplace

| Skill | For whom | Requirement |
|---|---|---|
| **MATLAB/Octave Simulation & Algorithm Assistant (Lite)** | want `.m` code, plots, and to tweak parameters yourself — a free taste of this repo's core methods | Octave or MATLAB installed |
| **Python Data Fitting (NumPy·Matplotlib)** | have one column of data, want numbers and a plot right now, don't want to install anything — 11 candidate models compete automatically, results carry pass/fail criteria | any system Python, zero install |

Search these names in the WorkBuddy client's skill marketplace. Both are free; everything computes locally.

## Quick start

```bash
# Octave (free, recommended)
octave-cli examples/demo_sig_envelope.m --no-gui -q

# In MATLAB, just run the script
```

Sample output (`demo_ctrl_bode.m`, verdict lines localized in Chinese as noted above):

```
增益裕度 GM = 9.485 dB @ 1.41 rad/s        <- gain margin
相位裕度 PM = 32.8 deg @ 0.7463 rad/s      <- phase margin
[CHECK] 3/3 PASS
[KV] pm_deg=32.8005
[KV] gm_db=9.48485
[KV] wc_rad_s=0.74634
```

`[KV]` is for programs (stable key names, fixed-width numbers); the final `n/m PASS` is the overall verdict.

![Open-loop Bode](figures/ctrl_bode.png)

## 28 examples · find them by what your data looks like

Not by algorithm name — by **what you have in hand**. Every template only requires editing between `%% ---- 1. YOUR DATA ----` and `%% ---- 2. DO NOT EDIT BELOW ----` at the top of the file.

### Fitting & identification

| Script | What you have | What you get |
|---|---|---|
| `demo_fit_poly2.m` | a series of (x, y) observations | polynomial coefficients, R², RMSE, plus a self-check on trustworthiness |
| `demo_fit_expdecay.m` | a decay curve | parameters of `y = a·exp(-b·x) + c`, time constant, R² |
| `demo_fit_arx.m` | input u and output y sequences | ARX model parameters, pole stability, one-step prediction accuracy |
| `demo_fit_rbf.m` | sparse (x, y) samples | RBF surrogate model + leave-one-out cross-validation |

### Graph & combinatorial

| Script | What you have | What you get |
|---|---|---|
| `demo_graph_shortest_flow.m` | transport network edge list (from/to/cost/capacity) | shortest path, max flow, min cut |
| `demo_graph_assign.m` | n×n cost matrix (workers × tasks) | minimum-total-cost assignment, cross-checked against brute force |
| `demo_graph_tsp.m` | n city coordinates | shortest tour (nearest neighbour + multi-start 2-opt), cross-checked against brute force |

### Control

| Script | What you have | What you get |
|---|---|---|
| `demo_ctrl_step.m` | a measured step response | overshoot, rise time, settling time, steady-state value, plus equivalent second-order parameters |
| `demo_ctrl_bode.m` | open-loop transfer function coefficients | magnitude/phase, phase margin, gain margin, crossover frequency |
| `demo_ctrl_pid_tune.m` | plant G(s) + P/PI/PID gains | closed-loop step response, comparing all three controllers |
| `demo_ctrl_rootlocus.m` | open-loop transfer function | closed-loop pole trajectories vs gain K, critical stability gain |

### Optimization

| Script | What you have | What you get |
|---|---|---|
| `demo_opt_pso.m` | objective function + variable bounds | PSO global optimum + statistics over repeated runs |
| `demo_opt_sa.m` | objective function + initial point | simulated annealing optimum + statistics over repeated runs |
| `demo_opt_knapsack.m` | item weights/values + capacity | 0-1 knapsack optimum, cross-checked against brute force |
| `demo_opt_nsga2.m` | two conflicting objectives | Pareto front + front quality checks |
| `demo_opt_constrained.m` | objective + inequality constraints | exterior penalty + PSO, with feasibility verification |

### Simulation

| Script | What you have | What you get |
|---|---|---|
| `demo_sim_rk4.m` | first-order ODE system (edit one line: f) | fixed-step RK4 integration with **measured convergence order** |
| `demo_sim_newmark.m` | mass-spring-damper + load | single-DOF dynamic response (Newmark-β step-by-step integration) |
| `demo_sim_hybrid.m` | continuous ODE block + static blocks | hybrid simulation (including an algebraic loop), superposition verified |
| `demo_sim_kalman.m` | noisy position observations | constant-velocity Kalman filter, denoised position/velocity |

### Signal processing

| Script | What you have | What you get |
|---|---|---|
| `demo_sig_fft.m` | sampled series + sample rate | dominant frequency/harmonics, rectangular vs Hann window leakage |
| `demo_sig_filter.m` | corrupted sampled series | Butterworth low-pass + zero-phase filtering, passband fidelity and stopband attenuation |
| `demo_sig_envelope.m` | vibration/acoustic signal with periodic impacts | bandpass + Hilbert envelope + envelope spectrum, impact repetition rate |

![Envelope spectrum detects 100 Hz impact rate](figures/sig_envelope_spec.png)

*Classic outer-race bearing fault signature: invisible in the time domain, unmistakable in the envelope spectrum. Peak is 19.5× the sidelobes.*

### Statistics

| Script | What you have | What you get |
|---|---|---|
| `demo_stat_lik_surface.m` | a batch of observations | (μ, σ) likelihood surface, point estimates, curvature diagnostics, 95% CI |
| `demo_stat_profile.m` | (t, y) rising data | profile likelihood deciding whether each parameter is **identifiable** |
| `demo_stat_wilks.m` | observations + hypothesized mean μ₀ | likelihood-ratio statistic D=2(Lmax−L0), Monte-Carlo-verified threshold 3.841 |

![Profile likelihood](figures/stat_profile.png)

### Misc

| Script | What you have | What you get |
|---|---|---|
| `demo_misc_queue.m` | arrival rate and service rate | M/M/1 metrics from repeated discrete-event simulation, compared against analytic formulas |
| `demo_misc_ber.m` | Eb/N0 and bit count | BPSK BER over AWGN simulation, checked point-by-point against Q(√(2Eb/N0)) |

![M/M/1 waiting time](figures/misc_queue.png)

## Quality evidence

"Runs fine" means nothing. Every conclusion in this library carries a criterion:

- **All 28 examples produce byte-identical output across two runs** (baselines in `expected/`) — not "looks about right"
- **All 28 examples pass 9 contract static checks** (single-file self-contained / data block first / check right after data / ≥2 self-check criteria / unified plotting / three-line header / baseline present / KV block present / no stray output)
- **25 regression tests over the hand-written solver library all PASS** (`scripts/test_all_algos.m`), each judged against a known solution: TSP hits the brute-force optimum, Butterworth cutoff lands at −3.010 dB, RK4 measured convergence order 4.00, Newmark displacement error 6.6e-5, Hilbert envelope exactly 1
- **24 public papers / standard cases reproduced in reverse** (`paper/`) with parameters taken from the originals: call-center waiting time within 0.8%, LP shadow prices matched exactly, Rosenbrock curvature ratio 2507 vs analytic 2508

### Negative cases are tested too

The criteria don't only hold when things go smoothly — deliberately bad data must trigger a correct alarm:

| Fed with | Expected reaction | Actual |
|---|---|---|
| bimodal data fitted with a Gaussian model | likelihood surface is always unimodal; a fit test must catch it | KS statistic 0.308 > critical 0.248 → FAIL |
| rising curve with only first 5 points | parameters not identifiable | a, b confidence intervals hit bounds → reported "practically unidentifiable" |
| uniform arrivals treated as Poisson | queueing metrics invalid | Wq deviates by 71σ → FAIL |
| 8–14 dB hoping to see bit errors | error count is 0, no statistical meaning | reports "zero errors, no conclusion drawn" |
| pure noise hoping to find impacts | must not detect anything | prominence 1.32 < threshold → FAIL |

A checker that only ever says PASS is worthless. These FAILs are why it can be trusted.

## Repository layout

```
.
├── SKILL.md            skill definition: full keyword → method-family routing table
├── examples/           28 drop-in examples (edit the data block and run)
├── expected/           28 baseline outputs (byte-comparable)
├── scripts/            28 hand-written algorithm implementations + plotting/env tools + 25 regression tests
├── references/         15 method references (selection, formulas, pitfalls, toolbox mapping)  [in Chinese]
├── paper/              24 paper reproduction scripts + index table
├── python/             pf_check.py result judge (zero dependency, compares only — never recomputes)
├── docs/               example contract: how to add your own demo (9 rules + KV naming)
└── figures/            sample figures (all from actual runs)
```

### Install as a skill

```bash
git clone https://github.com/wu396460030/octave-algosim.git
cp -r octave-algosim ~/.workbuddy/skills/octave-algosim-hub
```

Then ask the AI: "assign 8 maintenance tasks to 4 crews, minimize total hours with the Hungarian algorithm" — it reads the routing table in `SKILL.md`, finds `demo_graph_assign.m` and asks you to fill in only the cost matrix.

### Verify without installing

```bash
# Run one example, save the output
octave-cli examples/demo_ctrl_bode.m --no-gui -q > my_out.txt

# Compare against the baseline with the judge
python python/pf_check.py my_out.txt --demo demo_ctrl_bode
```

The judge **compares only, never recomputes** — it doesn't care how your algorithm is written, only how far the `[KV]` numbers deviate from the baseline. After switching machines or Octave versions, the PNG-size lines will differ (environment difference); the verdict only reads the `[KV]` numeric block.

## Method families at a glance

`SKILL.md` holds the full routing table. 26 method families cover:

- **Simulation**: Monte Carlo / discrete event / multi-agent Boids / RBF-Kriging surrogates / digital twin (Kalman assimilation) / likelihood surfaces / multi-model hybrid simulation
- **Control**: time-domain metrics / frequency-domain margins / PID tuning / root-locus gain design
- **Optimization**: genetic algorithm / PSO / simulated annealing / ant colony / NSGA-II / grid search / exhaustive / constrained penalty
- **Graph & combinatorial**: Dijkstra / network flow / Hungarian bipartite matching / dynamic programming / backtracking / branch-and-bound
- **Math programming**: linear / integer / quadratic / multi-objective
- **Fitting & estimation**: least squares / nonlinear / interpolation splines / ARX system identification / parameter estimation
- **Signal**: FFT & leakage / digital filter design / zero-phase filtering / Hilbert envelope spectrum / peak detection
- **Statistics**: likelihood surfaces / profile likelihood / likelihood-ratio tests / identifiability diagnostics
- **Learning**: BP neural network / LMS / RLS / online adaptation
- **Image & numerics**: image processing / ODE integrators / numerical analysis

When unsure about method selection, read `references/` — every reference includes "when **not** to use this method", which is more useful than a list of strengths. *(References are written in Chinese.)*

## Requirements

### Free option (recommended)

**GNU Octave** — open source (GPLv3), highly MATLAB-compatible; every example in this repo was verified on it.

- Official download: <https://www.octave.org/download.html>
- Package managers:
  ```bash
  winget install GNU.Octave        # Windows
  brew install octave              # macOS
  sudo apt install octave          # Debian / Ubuntu
  ```

**Zero add-on packages**: all 28 examples use core functions only — no `pkg install`. The Butterworth design, zero-phase filtering and Hilbert envelope in `scripts/` are hand-written, no `signal` package required. (`references/control-toolbox-map.md` and `signal-toolbox-map.md` provide "use the toolbox when present, use the hand-written fallback when not" mappings — in Chinese.)

### Commercial option

**MATLAB** is commercial software by MathWorks — **obtain a license through official channels only** (no open-source version, no legitimate third-party mirrors).

- Official site: <https://www.mathworks.com/products/matlab.html> ｜ Pricing: <https://www.mathworks.com/pricing-and-licensing.html>
- Money-saving path: check whether your university has a **campus-wide license** (many do — free for enrolled students and staff) → student edition → personal edition (non-commercial)
- With a valid license: R2016b+ runs every example unchanged

> ⚠️ There is no open-source MATLAB and no legitimate third-party mirror. Any "cracked version / activation tool / cloud-drive installer" is pirated. This repository neither provides nor endorses any non-official acquisition channel.

### Other open-source alternatives

**Scilab** (open source, includes Xcos graphical modeling) <https://www.scilab.org/download>; **Python scientific stack** (NumPy/SciPy/Matplotlib — richer ecosystem but not syntax-compatible, requires rewriting).

## License

MIT, covering the entire repository. See [LICENSE](LICENSE).

Code, examples, references and paper reproduction scripts are free to use, modify and redistribute, including commercially. If you build something with it, I'd love to hear about it.
