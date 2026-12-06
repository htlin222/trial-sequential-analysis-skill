# Statistical methods

This page documents what `tsaskill` computes and how it was validated. The
notation follows Wetterslev et al. (2008, 2017) and Jennison & Turnbull (2000).

## 1. Effect sizes and pooling

| Outcome | Effect | Variance | Information unit |
|---|---|---|---|
| binary | log RR (or log OR) | 1/a - 1/n1 + 1/c - 1/n2 | participants |
| continuous | mean difference | sd1²/n1 + sd2²/n2 | participants |
| survival | log HR | se_loghr² | events |

A trial with one zero cell gets 0.5 added to every cell. A trial with zero
events in both arms is not pooled, but its participants count towards the
information. Pooling uses inverse-variance weights. The fixed-effect estimate
is the weighted mean. The random-effects estimate uses DerSimonian-Laird
(default) or REML for tau². The heterogeneity statistics are I² and the
diversity D² = 1 - V_F / V_R, where V_F and V_R are the variances of the
fixed- and random-effects pooled estimates (Wetterslev 2009).

## 2. Required information size (RIS)

With z = z(1 - alpha/side) + z(1 - beta):

- binary: RIS = 4 z² p̄(1 - p̄) / (pc - pe)², with pe = pc (1 - RRR) and p̄ = (pc + pe)/2
- continuous: RIS = 4 z² SD² / MD²
- survival (events, Schoenfeld): RIS = 4 z² / (log HR)²

The heterogeneity-adjusted RIS is RIS / (1 - D²). D² is either observed (the
default, as in the Copenhagen TSA software) or fixed in the config.

## 3. Monitoring boundaries

Each new trial is a look at information fraction t_k = cumulative information / RIS.
The cumulative score S_k = Z_k √t_k is a Brownian motion with drift θ.
Boundaries are found by **recursive numerical integration** of the density of
S on the continuation region (Simpson's rule on a 401-point grid). At each look
the increment of the spending function is spent exactly:

- Alpha spending (Lan-DeMets O'Brien-Fleming type, per tail):
  a(t) = 2 - 2Φ(z(1 - a/2) / √t), with a = alpha/side. The Pocock type is
  alpha × log(1 + (e - 1)t).
- Futility (non-binding beta spending, same family) is computed under the
  alternative. The drift θ is solved so that the futility and efficacy
  boundaries meet at t = 1. The ratio (θ / z)² is the RIS inflation of a
  sequential design (reported as `inflation`).
- A pseudo-look at t = 1 is always added, so the boundary is drawn up to the
  RIS. Looks beyond the RIS use the boundary at t = 1.
- Boundaries above 8 (very small information fractions) are capped at 8 for
  display. Such boundaries cannot be crossed in practice.

## 4. Conclusions

The conclusion is based on the **final** look, as in a retrospective TSA:

1. Z ≥ upper boundary: `benefit`. Z ≤ -upper (two-sided): `harm`.
2. |Z| inside the futility wedge (t < 1): `futility`.
3. t ≥ 1 with no boundary crossed: `ris_reached_no_effect`.
4. |Z| ≥ conventional threshold, no boundary crossed: `false_positive_risk`.
5. Otherwise: `inconclusive`.

The text also reports the first conventionally significant look, and any
earlier boundary crossing that later reversed. The TSA-adjusted CI is
estimate ± (boundary at the final look) × SE.

## 5. Validation (run on every commit by `make test`)

| Check | Reference | Agreement |
|---|---|---|
| O'Brien-Fleming boundaries, 4 equal looks (4.333, 2.963, 2.359, 2.014) | Published / gsDesign | 1e-4 |
| Efficacy boundaries at irregular looks, OBF and Pocock | `RTSA::boundaries()` | 1e-4 |
| Futility boundaries and RIS inflation | `RTSA::boundaries()` | 0.06 and 0.01 |
| Cumulative fixed and random Z, perioOxy data | `RTSA::RTSA()` (IV, DL) | 1e-6 |
| Unadjusted RIS, perioOxy data | `RTSA::RTSA()` | 0.1% |
| Pooled estimate, tau², I² | `meta::metabin()` | 1e-4 |
| Simulated type I error under H0 (20,000 runs, 5 looks) | nominal 5% | ± 0.6 points |

The futility boundaries differ from RTSA's by up to about 0.05 on the Z scale.
RTSA integrates over both tails under the alternative, and this package
integrates over the benefit tail only. This affects only where the futility
wedge is drawn, not the efficacy boundaries or the RIS. RTSA also treats looks
below about 1% of the RIS as non-interim looks (it reports a boundary of 20),
which changes the next boundary slightly. `rtsa_crosscheck()` therefore skips
those looks.

## 6. What TSA does not do

TSA controls random error from repeated testing and sparse data. It does not
correct for bias in the included trials, publication bias, outcome-reporting
bias or clinical heterogeneity. Report risk of bias (RoB 2), small-study
effects and GRADE alongside it. The RIS depends on the anticipated effect, so
always report the sensitivity analysis.
