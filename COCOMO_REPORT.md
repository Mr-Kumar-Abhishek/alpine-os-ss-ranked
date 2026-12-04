# COCOMO Engineering Report — `alpine-os-ss-ranked`

## 1. Project Overview & Scope

| Attribute | Value |
| :--- | :--- |
| **Project** | `alpine-os-ss-ranked` |
| **Description** | Sanitized Alpine Linux 3.24.4 (`aarch64`) OS copy: hardening configs, OpenRC services, security tools, custom projects, Git LFS binaries & full rootfs snapshot |
| **Repository** | https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked |
| **Companion Project** | https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop |
| **Author** | Abhishek Kumar (`mr.kumar.abhishek@outlook.in`) |
| **Excluded From SLOC** | `.git/` metadata, Git LFS payloads (`binaries/`), external `v1.0-snapshot` rootfs release archive |
| **Deduplication Policy** | Unique figures exclude embedded `projects/alpine-tui-desktop/` and mirrored `usr/local/share/man/` |
| **Exchange Rate Used** | 85 INR per 1 USD *(indicative)* |

---

## 2. Methodology & LaTeX/MathJax Formulas

### A. Model Equations

| Model | Effort $E$ (Person-Months) | Schedule $T$ (Months) | Avg. Team Size $P$ | Best Fit |
| :--- | :--- | :--- | :--- | :--- |
| **Basic COCOMO 81 (Organic)** | $E = 2.4 \cdot K^{1.05}$ | $T = 2.5 \cdot E^{0.38}$ | $P = E / T$ | Small cohesive teams |
| **Basic COCOMO 81 (Semi-Detached)** | $E = 3.0 \cdot K^{1.12}$ | $T = 2.5 \cdot E^{0.35}$ | $P = E / T$ | **OS hardening, OpenRC & systems tooling** |
| **COCOMO II (Post-Architecture Nominal)** | $E = 2.94 \cdot K^{1.0997}$ | $T = 3.67 \cdot E^{0.3179}$ | $P = E / T$ | Modern post-architecture baseline |

### B. Derived Financial, Depreciation & Efficiency Equations

```math
\begin{aligned}
K &= \frac{\mathrm{SLOC}}{1000} \\[6pt]
C_{\mathrm{COCOMO}} &= \frac{E}{12} \times S_{\mathrm{annual}} \times F_{\mathrm{overhead}} \\[6pt]
D_{\mathrm{monthly}} &= \frac{C_{\mathrm{HW}}}{L_{\mathrm{months}}} = \frac{30{,}000 + 50{,}000}{36} = 2{,}222\ \mathrm{INR/mo} \\[6pt]
C_{\mathrm{direct}}(m) &= C_{\mathrm{LLM}} + \left(D_{\mathrm{monthly}} \times m\right) \\[6pt]
R_{\mathrm{leverage}} &= \frac{C_{\mathrm{COCOMO}}}{C_{\mathrm{direct}}}
\end{aligned}
```

### C. Parameter Definitions

| Symbol | Meaning | Value / Unit |
| :--- | :--- | :--- |
| $K$ | Thousands of source lines of code ($\mathrm{KSLOC}$) | $\mathrm{SLOC} / 1000$ |
| $E$ | Estimated engineering effort | Person-Months ($\mathrm{PM}$) |
| $T$ | Estimated calendar schedule | Months ($\mathrm{mo}$) |
| $P$ | Average staffing level | Engineers ($E / T$) |
| $S_{\mathrm{annual}}$ | Standard annual developer salary (`scc` / `sloccount`) | 56,286 USD/yr |
| $F_{\mathrm{overhead}}$ | Standard organizational overhead factor | 2.40 |
| $S_{\mathrm{loaded}}$ | Loaded annual engineering rate (salary × overhead) | 135,086 USD/yr (11,257 USD/PM) |
| $C_{\mathrm{LLM}}$ | Total Pro LLM tool spend *(shared across both projects)* | 30,000 INR (353 USD) |
| $C_{\mathrm{HW}}$ | Combined CapEx of 2 laptops (30,000 + 50,000 INR) | 80,000 INR (941 USD) |
| $L_{\mathrm{months}}$ | Standard IT hardware straight-line useful life (0% salvage) | 36 months (3 years) |
| $m$ | Project horizon in months | 1.00 / 5.63 / 7.89 / 36.00 mo |

---

## 3. Source Lines of Code (SLOC) Breakdown

### A. `alpine-os-ss-ranked` — Deduplicated Unique Footprint

| Language / Category | Files | Total Lines | Blank | Comments | SLOC | Share of Unique SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 92 | 5,130 | 22 | 2 | **5,106** | 54.3% |
| Shell Scripts (`.sh`, OpenRC init/hooks) | 15 | 2,699 | 292 | 136 | **2,271** | 24.1% |
| Manifests / Package Lists | 5 | 1,270 | 0 | 0 | **1,270** | 13.5% |
| Python (`generate-manpages.py`) | 1 | 483 | 13 | 7 | **463** | 4.9% |
| Config / INI (`.conf`, `.template`) | 7 | 1,528 | 108 | 1,321 | **99** | 1.1% |
| Shell / Dotfiles | 5 | 107 | 14 | 13 | **80** | 0.9% |
| System Config (`/etc/*`) | 8 | 90 | 8 | 16 | **66** | 0.7% |
| Markdown (`README.md`) | 1 | 67 | 17 | 0 | **50** | 0.5% |
| **Total Unique (All Tracked Text)** | **134** | **11,374** | **474** | **1,495** | **9,405** | **100.0%** |
| **Unique Code, Scripts & Configs Only** | **36** | **4,907** | **435** | **1,493** | **2,979** | **31.7%** |

### B. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Total Lines | Blank | Comments | All Text SLOC | Code/Script/Config SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-tui-desktop` *(standalone)* | 19 | 5,091 | 411 | 71 | **4,609** | **4,067** |
| `alpine-os-ss-ranked` *(deduplicated unique)* | 134 | 11,374 | 474 | 1,495 | **9,405** | **2,979** |
| `alpine-os-ss-ranked` *(full raw repo)* | 252 | 24,235 | 1,247 | 1,569 | **21,419** | **7,046** |
| **Combined Deduplicated Portfolio** | **153** | **16,465** | **885** | **1,566** | **14,014** | **7,046** |

---

## 4. COCOMO Effort, Schedule & Cost Estimates

### A. Code, Scripts & Configs Only *(Recommended Engineering View)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Schedule $T$ ($\mathrm{mo}$) | Team Size $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 2.979 | COCOMO 81 Organic | 7.55 | 5.39 | 1.40 | 84,999 | 72,24,915 |
| `alpine-os-ss-ranked` *(unique)* | **2.979** | **COCOMO 81 Semi-Detached** | **10.19** | **5.63** | **1.81** | **114,686** | **97,48,310** |
| `alpine-os-ss-ranked` *(unique)* | 2.979 | COCOMO II Nominal | 9.77 | 7.57 | 1.29 | 109,929 | 93,43,965 |
| **Combined Deduplicated** | 7.046 | COCOMO 81 Organic | 18.64 | 7.60 | 2.45 | 209,885 | 1,78,40,225 |
| **Combined Deduplicated** | **7.046** | **COCOMO 81 Semi-Detached** | **26.72** | **7.89** | **3.38** | **300,779** | **2,55,66,215** |
| **Combined Deduplicated** | 7.046 | COCOMO II Nominal | 25.17 | 10.23 | 2.46 | 283,309 | 2,40,81,265 |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Schedule $T$ ($\mathrm{mo}$) | Team Size $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 9.405 | COCOMO 81 Organic | 25.25 | 8.53 | 2.96 | 284,229 | 2,41,59,465 |
| `alpine-os-ss-ranked` *(unique)* | **9.405** | **COCOMO 81 Semi-Detached** | **36.92** | **8.84** | **4.18** | **415,636** | **3,53,29,060** |
| `alpine-os-ss-ranked` *(unique)* | 9.405 | COCOMO II Nominal | 34.57 | 11.32 | 3.05 | 389,207 | 3,30,82,595 |
| `alpine-os-ss-ranked` *(full raw)* | 21.419 | COCOMO 81 Organic | 59.92 | 11.84 | 5.06 | 674,498 | 5,73,32,330 |
| `alpine-os-ss-ranked` *(full raw)* | **21.419** | **COCOMO 81 Semi-Detached** | **92.81** | **12.21** | **7.60** | **1,044,833** | **8,88,10,805** |
| `alpine-os-ss-ranked` *(full raw)* | 21.419 | COCOMO II Nominal | 85.47 | 15.10 | 5.66 | 962,183 | 8,17,85,555 |
| **Combined Deduplicated** | 14.014 | COCOMO 81 Organic | 38.38 | 10.00 | 3.84 | 432,048 | 3,67,24,080 |
| **Combined Deduplicated** | **14.014** | **COCOMO 81 Semi-Detached** | **57.71** | **10.34** | **5.58** | **649,683** | **5,52,23,055** |
| **Combined Deduplicated** | 14.014 | COCOMO II Nominal | 53.61 | 13.02 | 4.12 | 603,465 | 5,12,94,525 |

---

## 5. Pro LLM Tool Cost & Laptop Depreciation

### A. Hardware Depreciation Schedule (3-Year Straight-Line, 0% Salvage)

| Asset | CapEx (INR) | CapEx (USD) | Annual Depr. (INR/yr) | Monthly Depr. (INR/mo) | Monthly Depr. (USD/mo) | Daily Depr. (INR/day) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Laptop 1 | 30,000 | 353 | 10,000 | 833 | 9.80 | 28 |
| Laptop 2 | 50,000 | 588 | 16,667 | 1,389 | 16.34 | 46 |
| **Combined (2 Laptops)** | **80,000** | **941** | **26,667** | **2,222** | **26.14** | **74** |

### B. Pro LLM Allocation Across Companion Projects

| Project | Unique Code/Config SLOC | Allocation Share | Allocated LLM Cost (INR) | Allocated LLM Cost (USD) |
| :--- | ---: | ---: | ---: | ---: |
| `alpine-tui-desktop` | 4,067 | 57.7% | 17,316 | 204 |
| **`alpine-os-ss-ranked`** *(unique)* | **2,979** | **42.3%** | **12,684** | **149** |
| **Combined Total** | **7,046** | **100.0%** | **30,000** | **353** |

### C. Direct Spend vs. COCOMO 81 Semi-Detached Benchmark (Code, Scripts & Configs)

| Scope & Horizon | LLM Cost (INR) | Hardware Depr. (INR) | Total Direct (INR) | Total Direct (USD) | COCOMO + Direct (USD) | Leverage $R$ | Direct Savings |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique, 1-mo, 42.3% share)* | 12,684 | 939 | **13,623** | **160** | 114,846 | **716x** | 99.86% |
| `alpine-os-ss-ranked` *(unique, 5.63-mo COCOMO sched.)* | 12,684 | 12,511 | **25,195** | **296** | 114,982 | **387x** | 99.74% |
| `alpine-tui-desktop` *(1-mo, 57.7% share)* | 17,316 | 1,283 | **18,599** | **219** | 162,751 | **743x** | 99.87% |
| **Combined — 1-Month Actual Sprint** | **30,000** | **2,222** | **32,222** | **379** | **301,158** | **793x** | **99.87%** |
| **Combined — COCOMO Schedule** *(7.89 mo)* | **30,000** | **17,533** | **47,533** | **559** | **301,338** | **538x** | **99.81%** |
| **Combined — Full 100% CapEx Upper Bound** | **30,000** | **80,000** | **1,10,000** | **1,294** | **302,073** | **232x** | **99.57%** |

---

## 6. Executive Summary

| Key Metric | `alpine-os-ss-ranked` *(Unique)* | Combined Deduplicated Portfolio |
| :--- | ---: | ---: |
| **Code / Scripts / Configs SLOC** | 2,979 | 7,046 |
| **All Tracked Text SLOC** | 9,405 | 14,014 |
| **COCOMO 81 Semi-Detached Effort (Code)** | 10.19 PM (5.63 mo) | 26.72 PM (7.89 mo) |
| **Traditional COCOMO Cost Benchmark (Code)** | 114,686 USD (97,48,310 INR) | 300,779 USD (2,55,66,215 INR) |
| **Actual Direct Cost (1-Mo Sprint: LLM + 2-Laptop Depr.)** | 13,623 INR (160 USD) | 32,222 INR (379 USD) |
| **Actual Direct Cost (COCOMO-Schedule Depr.)** | 25,195 INR (296 USD) | 47,533 INR (559 USD) |
| **Actual Direct Cost (100% Full CapEx Upper Bound)** | 46,507 INR (547 USD) | 1,10,000 INR (1,294 USD) |
| **Direct Cost Leverage ($R$, 1-Mo / COCOMO-Sched / CapEx)** | **716x / 387x / 210x** | **793x / 538x / 232x** |
