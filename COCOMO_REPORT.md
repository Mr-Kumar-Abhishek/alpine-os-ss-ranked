# COCOMO Engineering Report — `alpine-os-ss-ranked`

Estimated software development effort, schedule, team size, and cost for **`alpine-os-ss-ranked`** (sanitized Alpine Linux 3.24.4 OS repository, scripts, configs, security tooling setup, and documentation), including deduplicated comparison with its companion project **[alpine-tui-desktop](https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop)**.

---

## Methodology

All models compute development effort in **person-months** ($\text{PM}$), schedule in **months** ($T$), average team size ($P$), and estimated cost ($C$) from thousands of source lines of code ($\text{KSLOC} = \text{SLOC} / 1000$):

| Model | Effort ($\text{PM}$) | Schedule ($T$, months) | Avg. Team Size ($P$) |
| :--- | :--- | :--- | :--- |
| **Basic COCOMO 81 (Organic)** | $E = 2.4 \times \text{KSLOC}^{1.05}$ | $T = 2.5 \times E^{0.38}$ | $P = E / T$ |
| **Basic COCOMO 81 (Semi-Detached)** *(best fit for OS hardening, OpenRC, security tooling)* | $E = 3.0 \times \text{KSLOC}^{1.12}$ | $T = 2.5 \times E^{0.35}$ | $P = E / T$ |
| **COCOMO II (Post-Architecture Nominal)** | $E = 2.94 \times \text{KSLOC}^{1.0997}$ | $T = 3.67 \times E^{0.3179}$ | $P = E / T$ |

**Cost Formula (`scc` / `sloccount` standard baseline):**

$$
\text{Cost} = \frac{E}{12} \times S_{\text{annual}} \times F_{\text{overhead}}
$$

where $S_{\text{annual}} = 56{,}286\ \text{USD/yr}$ and $F_{\text{overhead}} = 2.4$, yielding $135{,}086\ \text{USD/yr}$ ($\approx 11{,}257\ \text{USD/PM}$).

- **Exclusions:** `.git/` metadata, Git LFS binary payloads under `binaries/`, and the external `v1.0-snapshot` rootfs release archive.
- **Deduplication Note:** Because `alpine-os-ss-ranked` embeds a snapshot of `projects/alpine-tui-desktop/` and mirrors custom man pages into `usr/local/share/man/`, metrics below are reported for both the **full repository** and the **deduplicated unique footprint**.

---

## Source Lines of Code (SLOC) Breakdown

### 1. `alpine-os-ss-ranked` — Deduplicated Unique Footprint *(excl. embedded `alpine-tui-desktop` & mirrored `usr/local/share/man`)*

| Language / Category | Files | Total Lines | Blank | Comments | SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 92 | 5,130 | 22 | 2 | **5,106** |
| Shell Scripts (`.sh`, OpenRC init/hooks) | 15 | 2,699 | 292 | 136 | **2,271** |
| Manifests / Package Lists | 5 | 1,270 | 0 | 0 | **1,270** |
| Python (`generate-manpages.py`) | 1 | 483 | 13 | 7 | **463** |
| Config / INI (`.conf`, `.template`) | 7 | 1,528 | 108 | 1,321 | **99** |
| Shell / Dotfiles | 5 | 107 | 14 | 13 | **80** |
| System Config (`/etc/*`) | 8 | 90 | 8 | 16 | **66** |
| Markdown (`README.md`) | 1 | 67 | 17 | 0 | **50** |
| **Total Unique (All Tracked Text)** | **134** | **11,374** | **474** | **1,495** | **9,405** |
| **Unique Code, Scripts & Configs Only** | **36** | **4,907** | **435** | **1,493** | **2,979** |

### 2. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Total Lines | Blank | Comments | **All Text SLOC** | **Code/Script/Config SLOC** |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-tui-desktop` (standalone) | 19 | 5,091 | 411 | 71 | **4,609** | **4,067** |
| `alpine-os-ss-ranked` (deduplicated unique) | 134 | 11,374 | 474 | 1,495 | **9,405** | **2,979** |
| `alpine-os-ss-ranked` (full raw repo) | 252 | 24,235 | 1,247 | 1,569 | **21,419** | **7,046** |
| **Combined Deduplicated Portfolio** | **153** | **16,465** | **885** | **1,566** | **14,014** | **7,046** |

---

## COCOMO Estimates

### A. Code, Scripts & Configs Only *(Recommended Engineering View)*

| Scope | KSLOC | Model | Effort (Person-Months) | Schedule (Months) | Avg. Team Size | Estimated Cost |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 2.979 | COCOMO 81 Organic | 7.55 PM | 5.39 mo | 1.40 | $84,999 |
| | 2.979 | **COCOMO 81 Semi-Detached** | **10.19 PM** | **5.63 mo** | **1.81** | **$114,686** |
| | 2.979 | COCOMO II Nominal | 9.77 PM | 7.57 mo | 1.29 | $109,929 |
| **Combined Deduplicated** *(incl. `alpine-tui-desktop`)* | **7.046** | COCOMO 81 Organic | **18.64 PM** | **7.60 mo** | **2.45** | **$209,885** |
| | **7.046** | **COCOMO 81 Semi-Detached** | **26.72 PM** | **7.89 mo** | **3.38** | **$300,779** |
| | **7.046** | COCOMO II Nominal | **25.17 PM** | **10.23 mo** | **2.46** | **$283,309** |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | KSLOC | Model | Effort (Person-Months) | Schedule (Months) | Avg. Team Size | Estimated Cost |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 9.405 | COCOMO 81 Organic | 25.25 PM | 8.53 mo | 2.96 | $284,229 |
| | 9.405 | **COCOMO 81 Semi-Detached** | **36.92 PM** | **8.84 mo** | **4.18** | **$415,636** |
| | 9.405 | COCOMO II Nominal | 34.57 PM | 11.32 mo | 3.05 | $389,207 |
| `alpine-os-ss-ranked` *(full raw repo)* | 21.419 | COCOMO 81 Organic | 59.92 PM | 11.84 mo | 5.06 | $674,498 |
| | 21.419 | **COCOMO 81 Semi-Detached** | **92.81 PM** | **12.21 mo** | **7.60** | **$1,044,833** |
| | 21.419 | COCOMO II Nominal | 85.47 PM | 15.10 mo | 5.66 | $962,183 |
| **Combined Deduplicated** *(incl. `alpine-tui-desktop`)* | **14.014** | COCOMO 81 Organic | **38.38 PM** | **10.00 mo** | **3.84** | **$432,048** |
| | **14.014** | **COCOMO 81 Semi-Detached** | **57.71 PM** | **10.34 mo** | **5.58** | **$649,683** |
| | **14.014** | COCOMO II Nominal | **53.61 PM** | **13.02 mo** | **4.12** | **$603,465** |

---

## Pro LLM Tool Cost, Hardware Depreciation & AI-Assisted Efficiency

Actual direct tooling and hardware costs across both companion projects (`alpine-tui-desktop` + `alpine-os-ss-ranked`) consist of:

1. **Pro LLM Tooling:** **₹30,000 INR** (≈ \$353 USD at an indicative rate of ₹85/USD)
2. **Hardware Depreciation (2 Laptops):** Laptop 1 (**₹30,000 INR**) + Laptop 2 (**₹50,000 INR**) = **₹80,000 INR** (≈ \$941 USD) combined CapEx, depreciated straight-line over a standard **3-year (36-month)** IT useful life (0% salvage value):

$$
D_{\text{monthly}} = \frac{30{,}000 + 50{,}000}{36} = 2{,}222\ \text{INR/mo}\ (\approx 26\ \text{USD/mo}), \qquad D_{\text{annual}} = 26{,}667\ \text{INR/yr}\ (\approx 314\ \text{USD/yr})
$$

$$
C_{\text{direct}}(m) = C_{\text{LLM}} + \left(D_{\text{monthly}} \times m\right), \qquad \text{Efficiency Ratio} = \frac{\text{Cost}_{\text{COCOMO}}}{C_{\text{direct}}}
$$

### Hardware Depreciation Breakdown (3-Year Straight-Line)

| Asset | Purchase Price (INR) | Annual Depreciation (INR/yr) | Monthly Depreciation (INR/mo) | Monthly Approx. USD |
| :--- | ---: | ---: | ---: | ---: |
| Laptop 1 | ₹30,000 | ₹10,000 | ₹833 | \$9.80 |
| Laptop 2 | ₹50,000 | ₹16,667 | ₹1,389 | \$16.34 |
| **Combined (2 Laptops)** | **₹80,000** | **₹26,667** | **₹2,222** | **\$26.14** |

### Total Cost Comparison (LLM + Laptop Depreciation vs. COCOMO 81 Semi-Detached)

| Scope & Horizon | LLM Cost (INR) | Hardware Depr. (INR) | Total Direct Spend (INR) | Approx. USD (₹85/USD) | COCOMO 81 Semi-Detached + Direct | Cost Leverage ($\text{Cost}_{\text{COCOMO}} / C_{\text{direct}}$) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique, 1-mo sprint, 42.3% share)* | ₹12,684 | ₹939 | **₹13,623** | **\$160** | \$114,846 | **~716x** *(99.86% savings)* |
| `alpine-os-ss-ranked` *(unique, 5.63-mo COCOMO sched.)* | ₹12,684 | ₹12,511 | **₹25,195** | **\$296** | \$114,982 | **~387x** *(99.74% savings)* |
| `alpine-tui-desktop` *(1-mo sprint, 57.7% share)* | ₹17,316 | ₹1,283 | **₹18,599** | **\$219** | \$162,751 | **~743x** *(99.87% savings)* |
| **Combined Deduplicated — 1-Month Actual Sprint** *(Code)* | **₹30,000** | **₹2,222** | **₹32,222** | **\$379** | **\$301,158** | **~793x** *(99.87% savings)* |
| **Combined Deduplicated — COCOMO Schedule** *(7.89 mo, Code)* | **₹30,000** | **₹17,533** | **₹47,533** | **\$559** | **\$301,338** | **~538x** *(99.81% savings)* |
| **Combined Deduplicated — Full 100% CapEx Upper Bound** *(Code)* | **₹30,000** | **₹80,000** | **₹1,10,000** | **\$1,294** | **\$302,073** | **~232x** *(99.57% savings)* |

---

## Summary

- **Unique OS customization & automation code (`alpine-os-ss-ranked` excluding `alpine-tui-desktop`):** `2.979 KSLOC` of shell, Python, and system configs → **10.19 person-months** (~\$115k) under COCOMO 81 Semi-Detached (`36.92 PM` / ~\$416k including unique `man-db` pages and manifests), with a 1-month direct tooling + laptop depreciation share of **₹13,623 INR** (≈ \$160 USD).
- **Combined deduplicated engineering footprint (`alpine-tui-desktop` + `alpine-os-ss-ranked`):** `7.046 KSLOC` of code/scripts/configs → **26.72 person-months** (~7.9 months, ~\$301k) under COCOMO 81 Semi-Detached (`57.71 PM` / ~\$650k including all unique documentation and manifests). Combining **₹30,000 INR** Pro LLM tooling with **3-year straight-line depreciation on two laptops (₹30,000 + ₹50,000 = ₹80,000 CapEx → ₹2,222/month)** yields **₹32,222 INR** (≈ \$379 USD) for a 1-month sprint (**~793x** leverage), **₹47,533 INR** (≈ \$559 USD) across the 7.89-month COCOMO-equivalent schedule (**~538x** leverage), or **₹1,10,000 INR** (≈ \$1,294 USD) even if expensing 100% of both laptops upfront (**~232x** leverage).
