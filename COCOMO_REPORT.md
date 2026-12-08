# COCOMO Engineering Report — `alpine-os-ss-ranked`

## 1. Project Overview & Scope

| Attribute | Value |
| :--- | :--- |
| **Project** | `alpine-os-ss-ranked` |
| **Description** | Sanitized Alpine Linux 3.24.4 (`aarch64`) OS copy: hardening configs, OpenRC services, security tools, custom projects, Git LFS binaries & bootable UEFI ARM64 ISO builder |
| **Repository** | https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked |
| **Companion Project** | https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop |
| **Author** | Abhishek Kumar (`mr.kumar.abhishek@outlook.in`) |
| **Excluded From SLOC** | `.git/` metadata, Git LFS payloads (`binaries/`), external `v2.0-iso` bootable ISO release archive |
| **Deduplication Policy** | Unique figures exclude embedded `projects/alpine-tui-desktop/` and mirrored `usr/local/share/man/` |
| **Exchange Rate Used** | 85 INR per 1 USD *(indicative)* |

---

## 2. Methodology & LaTeX/MathJax Formulas

### A. Model Equations

| Model | Effort $E$ (Person-Months) | Schedule $T$ (Months) | Avg. Team Size $P$ | Best Fit |
| :--- | :--- | :--- | :--- | :--- |
| **Basic COCOMO 81 (Organic)** | $E = 2.4 \cdot K^{1.05}$ | $T = 2.5 \cdot E^{0.38}$ | $P = E / T$ | Small cohesive teams |
| **Basic COCOMO 81 (Semi-Detached)** | $E = 3.0 \cdot K^{1.12}$ | $T = 2.5 \cdot E^{0.35}$ | $P = E / T$ | **OS hardening, OpenRC, ISO & systems tooling** |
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
| $m$ | Project horizon in months | 1.00 / 6.04 / 8.14 / 36.00 mo |

---

## 3. Source Lines of Code (SLOC) Breakdown

### A. `alpine-os-ss-ranked` — Deduplicated Unique Footprint

| Language / Category | Files | Total Lines | Blank | Comments | SLOC | Share of Unique SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 92 | 5,130 | 22 | 2 | **5,106** | 50.2% |
| Shell Scripts (`.sh`, ISO/rootfs builders, OpenRC init/hooks) | 16 | 3,380 | 376 | 156 | **2,848** | 28.0% |
| Manifests / Package Lists | 5 | 1,402 | 0 | 0 | **1,402** | 13.8% |
| Python (`generate-manpages.py`) | 1 | 483 | 13 | 7 | **463** | 4.6% |
| Markdown (`README.md`) | 1 | 145 | 32 | 0 | **113** | 1.1% |
| Config / INI (`.conf`, `.template`) | 6 | 1,522 | 107 | 1,318 | **97** | 1.0% |
| System Config (`/etc/*`, incl. `searchsploit_rc`) | 9 | 116 | 14 | 20 | **82** | 0.8% |
| Shell / Dotfiles (`.bashrc`, `.bash_profile`, `.git*`) | 4 | 81 | 8 | 9 | **64** | 0.6% |
| **Total Unique (All Tracked Text)** | **134** | **12,259** | **572** | **1,512** | **10,175** | **100.0%** |
| **Unique Code, Scripts & Configs Only** | **36** | **5,582** | **518** | **1,510** | **3,554** | **34.9%** |

### B. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Total Lines | Blank | Comments | All Text SLOC | Code/Script/Config SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-tui-desktop` *(standalone)* | 19 | 5,091 | 411 | 71 | **4,609** | **4,067** |
| `alpine-os-ss-ranked` *(deduplicated unique)* | 134 | 12,259 | 572 | 1,512 | **10,175** | **3,554** |
| `alpine-os-ss-ranked` *(full raw repo)* | 252 | 25,120 | 1,345 | 1,586 | **22,189** | **7,621** |
| **Combined Deduplicated Portfolio** | **153** | **17,350** | **983** | **1,583** | **14,784** | **7,621** |

---

## 4. COCOMO Effort, Schedule & Cost Estimates

### A. Code, Scripts & Configs Only *(Recommended Engineering View)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Schedule $T$ ($\mathrm{mo}$) | Team Size $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 3.554 | COCOMO 81 Organic | 9.09 | 5.78 | 1.57 | 102,305 | 86,95,925 |
| `alpine-os-ss-ranked` *(unique)* | **3.554** | **COCOMO 81 Semi-Detached** | **12.41** | **6.04** | **2.06** | **139,751** | **1,18,78,835** |
| `alpine-os-ss-ranked` *(unique)* | 3.554 | COCOMO II Nominal | 11.86 | 8.06 | 1.47 | 133,476 | 1,13,45,460 |
| **Combined Deduplicated** | 7.621 | COCOMO 81 Organic | 20.25 | 7.84 | 2.58 | 227,905 | 1,93,71,925 |
| **Combined Deduplicated** | **7.621** | **COCOMO 81 Semi-Detached** | **29.17** | **8.14** | **3.58** | **328,401** | **2,79,14,085** |
| **Combined Deduplicated** | 7.621 | COCOMO II Nominal | 27.43 | 10.52 | 2.61 | 308,835 | 2,62,50,975 |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Schedule $T$ ($\mathrm{mo}$) | Team Size $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 10.175 | COCOMO 81 Organic | 27.42 | 8.80 | 3.12 | 308,711 | 2,62,40,435 |
| `alpine-os-ss-ranked` *(unique)* | **10.175** | **COCOMO 81 Semi-Detached** | **40.32** | **9.12** | **4.42** | **453,931** | **3,85,84,135** |
| `alpine-os-ss-ranked` *(unique)* | 10.175 | COCOMO II Nominal | 37.70 | 11.64 | 3.24 | 424,388 | 3,60,72,980 |
| `alpine-os-ss-ranked` *(full raw)* | 22.189 | COCOMO 81 Organic | 62.18 | 12.01 | 5.18 | 699,981 | 5,94,98,385 |
| `alpine-os-ss-ranked` *(full raw)* | **22.189** | **COCOMO 81 Semi-Detached** | **96.56** | **12.38** | **7.80** | **1,086,991** | **9,23,94,235** |
| `alpine-os-ss-ranked` *(full raw)* | 22.189 | COCOMO II Nominal | 88.86 | 15.28 | 5.81 | 1,000,289 | 8,50,24,565 |
| **Combined Deduplicated** | 14.784 | COCOMO 81 Organic | 40.60 | 10.21 | 3.97 | 457,007 | 3,88,45,595 |
| **Combined Deduplicated** | **14.784** | **COCOMO 81 Semi-Detached** | **61.28** | **10.56** | **5.80** | **689,793** | **5,86,32,405** |
| **Combined Deduplicated** | 14.784 | COCOMO II Nominal | 56.85 | 13.26 | 4.29 | 640,026 | 5,44,02,210 |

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
| `alpine-tui-desktop` | 4,067 | 53.4% | 16,010 | 188 |
| **`alpine-os-ss-ranked`** *(unique)* | **3,554** | **46.6%** | **13,990** | **165** |
| **Combined Total** | **7,621** | **100.0%** | **30,000** | **353** |

### C. Direct Spend vs. COCOMO 81 Semi-Detached Benchmark (Code, Scripts & Configs)

| Scope & Horizon | LLM Cost (INR) | Hardware Depr. (INR) | Total Direct (INR) | Total Direct (USD) | COCOMO + Direct (USD) | Leverage $R$ | Direct Savings |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique, 1-mo, 46.6% share)* | 13,990 | 1,036 | **15,026** | **177** | 139,928 | **791x** | 99.87% |
| `alpine-os-ss-ranked` *(unique, 6.04-mo COCOMO sched.)* | 13,990 | 13,415 | **27,405** | **322** | 140,073 | **433x** | 99.77% |
| `alpine-tui-desktop` *(1-mo, 53.4% share)* | 16,010 | 1,186 | **17,196** | **202** | 162,734 | **803x** | 99.88% |
| **Combined — 1-Month Actual Sprint** | **30,000** | **2,222** | **32,222** | **379** | **328,780** | **866x** | **99.88%** |
| **Combined — COCOMO Schedule** *(8.14 mo)* | **30,000** | **18,091** | **48,091** | **566** | **328,967** | **580x** | **99.83%** |
| **Combined — Full 100% CapEx Upper Bound** | **30,000** | **80,000** | **1,10,000** | **1,294** | **329,695** | **254x** | **99.61%** |

---

## 6. Executive Summary

| Key Metric | `alpine-os-ss-ranked` *(Unique)* | Combined Deduplicated Portfolio |
| :--- | ---: | ---: |
| **Code / Scripts / Configs SLOC** | 3,554 | 7,621 |
| **All Tracked Text SLOC** | 10,175 | 14,784 |
| **COCOMO 81 Semi-Detached Effort (Code)** | 12.41 PM (6.04 mo) | 29.17 PM (8.14 mo) |
| **Traditional COCOMO Cost Benchmark (Code)** | 139,751 USD (1,18,78,835 INR) | 328,401 USD (2,79,14,085 INR) |
| **Actual Direct Cost (1-Mo Sprint: LLM + 2-Laptop Depr.)** | 15,026 INR (177 USD) | 32,222 INR (379 USD) |
| **Actual Direct Cost (COCOMO-Schedule Depr.)** | 27,405 INR (322 USD) | 48,091 INR (566 USD) |
| **Actual Direct Cost (100% Full CapEx Upper Bound)** | 51,297 INR (603 USD) | 1,10,000 INR (1,294 USD) |
| **Direct Cost Leverage ($R$, 1-Mo / COCOMO-Sched / CapEx)** | **791x / 433x / 232x** | **866x / 580x / 254x** |
