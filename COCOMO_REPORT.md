# COCOMO II.2000 & COCOMO 81 Engineering Report — `alpine-os-ss-ranked`

## 1. Project Overview & Scope

| Attribute | Value |
| :--- | :--- |
| **Project** | `alpine-os-ss-ranked` (**`v3.0-iso`** + `docs/developer/`) |
| **Description** | Sanitized Alpine Linux 3.25.1 (`aarch64`) OS copy: hardening configs, OpenRC services, security tools (`sectools`, `man-db`), custom projects, Git LFS binaries, build-only key/`agy`/brain/`.apk-new` sanitization with post-build TDD (`tests/test_sanitization.py`), & bootable UEFI ARM64 ISO builder |
| **Repository** | https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked |
| **Latest Release** | [`v3.0-iso`](https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked/releases/tag/v3.0-iso) |
| **Companion Project** | https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop (`v1.3.1`) |
| **Author** | Abhishek Kumar (`mr.kumar.abhishek@outlook.in`) |
| **Excluded From SLOC** | `.git/` metadata, `__pycache__/`, compiled artifacts (`*.o`, `*.pyc`), Git LFS payloads (`binaries/`), external `v3.0-iso` release archives, `COCOMO_REPORT.md` |
| **Deduplication Policy** | Unique figures exclude embedded `projects/alpine-tui-desktop/` and mirrored `usr/local/share/man/` (`os-desktop.1`, `desktop-tui.1`, `os-desktop.conf.5`) |
| **Exchange Rate Used** | 85 INR per 1 USD *(all cost & hardware tables reported in both **USD** and **INR**)* |

---

## 2. Methodology & LaTeX/MathJax Formulas

### A. Model Equations (Boehm et al., 1981 & COCOMO II.2000 Post-Architecture)

| Model | Effort $E$ (Person-Months) | Schedule $T$ (Months) | Avg. Team Size $P$ | Best Fit |
| :--- | :--- | :--- | :--- | :--- |
| **Basic COCOMO 81 (Organic)** | $E = 2.4 \cdot K^{1.05}$ | $T = 2.5 \cdot E^{0.38}$ | $P = E / T$ | Small cohesive teams |
| **Basic COCOMO 81 (Semi-Detached)** | $E = 3.0 \cdot K^{1.12}$ | $T = 2.5 \cdot E^{0.35}$ | $P = E / T$ | OS hardening, OpenRC, ISO & systems tooling |
| **COCOMO II.2000 — Nominal** | $E = 2.94 \cdot K^{1.0997}$ | $T = 3.67 \cdot E^{0.31794}$ | $P = E / T$ | Post-Architecture uncalibrated baseline |
| **COCOMO II.2000 — Classical Calibrated** | $E = 2.94 \cdot K^{1.0256} \cdot 0.464095$ | $T = 3.67 \cdot E^{0.30312}$ | $P = E / T$ | Experienced Linux/systems engineer |
| **COCOMO II.2000 — AI-Tools Calibrated** | $E = 2.94 \cdot K^{0.9622} \cdot 0.205543$ | $T = 3.67 \cdot E^{0.29044}$ | $P = E / T$ | **Solo AI-assisted engineering (`TOOL = Very High`)** |

### B. COCOMO II.2000 Calibration Drivers

| Calibration Tier | Scale Factors ($SF_j$) | $\sum SF_j$ | $E_{\text{exp}}$ | Effort Multipliers ($EM_i \neq 1.0$) | $\mathrm{EAF}$ |
| :--- | :--- | ---: | ---: | :--- | ---: |
| **Nominal** | All Nominal | 18.97 | 1.0997 | All `1.00` | `1.000000` |
| **Classical Calibrated** | `PREC=H (2.48)`, `FLEX=H (2.03)`, `RESL=H (2.83)`, `TEAM=VH (1.10)`, `PMAT=H (3.12)` | 11.56 | 1.0256 | `ACAP=0.85`, `PCAP=0.88`, `APEX=0.88`, `PLEX=0.91`, `LTEX=0.91`, `TOOL=0.90`, `SITE=0.86`, `RELY=1.10` | `0.464095` |
| **AI-Tools Calibrated** | `PREC=VH (1.24)`, `FLEX=VH (1.01)`, `RESL=VH (1.41)`, `TEAM=XH (0.00)`, `PMAT=VH (1.56)` | 5.22 | 0.9622 | `ACAP=0.71`, `PCAP=0.76`, `APEX=0.81`, `PLEX=0.91`, `LTEX=0.91`, `TOOL=0.78`, `SITE=0.80`, `DOCU=0.91` | `0.205543` |

### C. Derived Financial, Depreciation & Efficiency Equations

```math
\begin{aligned}
K &= \frac{\mathrm{SLOC}}{1000}, \qquad E_{\mathrm{exp}} = 0.91 + 0.01 \sum_{j=1}^{5} SF_j, \qquad F_{\mathrm{sched}} = 0.28 + 0.2\,(E_{\mathrm{exp}} - 0.91) \\[6pt]
C_{\mathrm{COCOMO,USD}} &= \frac{E}{12} \times S_{\mathrm{annual}} \times F_{\mathrm{overhead}} = E \times 11{,}257.20\ \mathrm{USD}, \qquad \mathrm{Hours} = E \times 152 \\[6pt]
D_{\mathrm{monthly}} &= \frac{C_{\mathrm{HW}}}{L_{\mathrm{months}}} = \frac{\$941}{36} = \$26.14/\mathrm{mo}\ \left(\frac{80{,}000\ \mathrm{INR}}{36} = 2{,}222\ \mathrm{INR/mo}\right) \\[6pt]
C_{\mathrm{direct}}(m) &= C_{\mathrm{LLM}} + \left(D_{\mathrm{monthly}} \times m\right), \qquad R_{\mathrm{leverage}} = \frac{C_{\mathrm{COCOMO,USD}}}{C_{\mathrm{direct,USD}}}
\end{aligned}
```

---

## 3. Source Lines of Code (SLOC) Breakdown (`v3.0-iso` + `docs/developer/`)

### A. `alpine-os-ss-ranked` — Deduplicated Unique Footprint

| Language / Category | Files | Total Lines | Blank | Comments | SLOC | Share of Unique SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 188 | 12,549 | 385 | 5 | **12,159** | 68.4% |
| Shell Scripts (`.sh`, ISO/rootfs builders, OpenRC init/hooks) | 16 | 3,487 | 380 | 173 | **2,934** | 16.5% |
| Manifests / Package Lists | 5 | 1,402 | 0 | 0 | **1,402** | 7.9% |
| Python (`generate-manpages.py`, `tests/test_sanitization.py`) | 2 | 691 | 43 | 7 | **641** | 3.6% |
| Markdown (`README.md`, `docs/developer/*.md`) | 5 | 472 | 113 | 0 | **359** | 2.0% |
| System Config (`/etc/*`, incl. `searchsploit_rc`) | 10 | 159 | 23 | 26 | **110** | 0.6% |
| Config / INI (`.conf`, `.template`) | 5 | 1,492 | 100 | 1,308 | **84** | 0.5% |
| Shell / Dotfiles (`.bashrc`, `.bash_profile`, `.git*`) | 4 | 102 | 9 | 10 | **83** | 0.5% |
| **Total Unique (All Tracked Text)** | **235** | **20,354** | **1,053** | **1,529** | **17,772** | **100.0%** |
| **Unique Code, Scripts, Configs & Tests Only** | **37** | **5,931** | **555** | **1,524** | **3,852** | **21.7%** |

### B. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Code/Script/Config SLOC | All Tracked Text SLOC |
| :--- | ---: | ---: | ---: |
| `alpine-tui-desktop` (`v1.3.1` standalone) | 17 / 21 | **4,859** | **5,477** |
| `alpine-os-ss-ranked` *(deduplicated unique, `v3.0-iso`)* | 37 / 235 | **3,852** | **17,772** |
| **Combined Deduplicated Portfolio** | **54 / 256** | **8,711** | **23,249** |

---

## 4. COCOMO II.2000 & COCOMO 81 Estimates (USD & INR)

### A. Code, Scripts, Configs & Tests Only *(Recommended Engineering View)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 3.852 | COCOMO 81 Organic | 9.89 | 1,503.2 | 5.97 | 1.66 | **$111,330** | 94,63,050 |
| `alpine-os-ss-ranked` *(unique)* | 3.852 | COCOMO 81 Semi-Detached | 13.59 | 2,065.1 | 6.23 | 2.18 | **$152,940** | 1,29,99,876 |
| `alpine-os-ss-ranked` *(unique)* | 3.852 | **COCOMO II.2000 — Nominal** | 12.95 | 1,969.1 | 8.29 | 1.56 | **$145,833** | 1,23,95,836 |
| `alpine-os-ss-ranked` *(unique)* | 3.852 | **COCOMO II.2000 — Classical Calibrated** | 5.44 | 826.9 | 6.13 | 0.89 | **$61,244** | 52,05,751 |
| `alpine-os-ss-ranked` *(unique)* | **3.852** | **COCOMO II.2000 — AI-Tools Calibrated** | **2.21** | **336.2** | **4.62** | **0.48** | **$24,902** | **21,16,638** |
| **Combined Deduplicated** | 8.711 | COCOMO 81 Organic | 23.30 | 3,541.0 | 8.27 | 2.82 | **$262,249** | 2,22,91,124 |
| **Combined Deduplicated** | 8.711 | COCOMO 81 Semi-Detached | 33.88 | 5,150.4 | 8.58 | 3.95 | **$381,441** | 3,24,22,518 |
| **Combined Deduplicated** | 8.711 | **COCOMO II.2000 — Nominal** | 31.78 | 4,830.4 | 11.02 | 2.88 | **$357,742** | 3,04,08,110 |
| **Combined Deduplicated** | 8.711 | **COCOMO II.2000 — Classical Calibrated** | 12.56 | 1,909.6 | 7.90 | 1.59 | **$141,422** | 1,20,20,908 |
| **Combined Deduplicated** | **8.711** | **COCOMO II.2000 — AI-Tools Calibrated** | **4.85** | **737.3** | **5.81** | **0.84** | **$54,603** | **46,41,227** |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 17.772 | COCOMO 81 Organic | 49.25 | 7,486.5 | 10.99 | 4.48 | **$554,453** | 4,71,28,506 |
| `alpine-os-ss-ranked` *(unique)* | 17.772 | COCOMO 81 Semi-Detached | 75.31 | 11,446.4 | 11.35 | 6.64 | **$847,728** | 7,20,56,842 |
| `alpine-os-ss-ranked` *(unique)* | 17.772 | **COCOMO II.2000 — Nominal** | 69.61 | 10,581.0 | 14.14 | 4.92 | **$783,633** | 6,66,08,807 |
| `alpine-os-ss-ranked` *(unique)* | 17.772 | **COCOMO II.2000 — Classical Calibrated** | 26.10 | 3,967.6 | 9.86 | 2.65 | **$293,842** | 2,49,76,586 |
| `alpine-os-ss-ranked` *(unique)* | **17.772** | **COCOMO II.2000 — AI-Tools Calibrated** | **9.63** | **1,464.2** | **7.09** | **1.36** | **$108,437** | **92,17,128** |
| **Combined Deduplicated** | 23.249 | COCOMO 81 Organic | 65.30 | 9,926.1 | 12.24 | 5.34 | **$735,133** | 6,24,86,333 |
| **Combined Deduplicated** | 23.249 | COCOMO 81 Semi-Detached | 101.74 | 15,464.6 | 12.61 | 8.07 | **$1,145,314** | 9,73,51,658 |
| **Combined Deduplicated** | 23.249 | **COCOMO II.2000 — Nominal** | 93.54 | 14,217.6 | 15.54 | 6.02 | **$1,052,962** | 8,95,01,728 |
| **Combined Deduplicated** | 23.249 | **COCOMO II.2000 — Classical Calibrated** | 34.38 | 5,226.2 | 10.72 | 3.21 | **$387,052** | 3,28,99,383 |
| **Combined Deduplicated** | **23.249** | **COCOMO II.2000 — AI-Tools Calibrated** | **12.47** | **1,896.0** | **7.64** | **1.63** | **$140,422** | **1,19,35,855** |

---

## 5. Pro LLM Tool Cost & Laptop Depreciation (USD & INR)

### A. Hardware Depreciation Schedule (3-Year Straight-Line, 0% Salvage)

| Asset | CapEx (USD) | CapEx (INR) | Annual Depr. (USD/yr) | Annual Depr. (INR/yr) | Monthly Depr. (USD/mo) | Monthly Depr. (INR/mo) | Daily Depr. (USD/day) | Daily Depr. (INR/day) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Laptop 1 | **$353** | 30,000 | $118 | 10,000 | $9.80 | 833 | $0.33 | 28 |
| Laptop 2 | **$588** | 50,000 | $196 | 16,667 | $16.34 | 1,389 | $0.54 | 46 |
| **Combined (2 Laptops)** | **$941** | **80,000** | **$314** | **26,667** | **$26.14** | **2,222** | **$0.87** | **74** |

### B. Pro LLM Allocation Across Companion Projects

| Project | Unique Code/Script/Config SLOC | Allocation Share | Allocated LLM (USD) | Allocated LLM (INR) |
| :--- | ---: | ---: | ---: | ---: |
| `alpine-tui-desktop` (`v1.3.1`) | 4,859 | 55.8% | $197 | 16,734 |
| **`alpine-os-ss-ranked` (`v3.0-iso`, unique)** | **3,852** | **44.2%** | **$156** | **13,266** |
| **Combined Deduplicated Total** | **8,711** | **100.0%** | **$353** | **30,000** |

### C. Direct Spend vs. COCOMO II.2000 Benchmarks (`alpine-os-ss-ranked` Unique Code, $K = 3.852$)

| Cost Scenario | LLM Share (USD / INR) | HW Depr. (USD / INR) | Total Direct (USD) | Total Direct (INR) | vs. Classical ($61,244 / 52,05,751 INR) | vs. AI-Tools ($24,902 / 21,16,638 INR) | Direct Savings (vs. AI-Tools) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1-Month Actual Sprint** *(44.2% pro-rata HW)* | $156 / 13,266 | $12 / 983 | **$168** | 14,249 | **365x** | **149x** | 99.33% |
| **COCOMO II.2000 AI-Tools** *(4.62 mo, full 2 laptops)* | $156 / 13,266 | $121 / 10,271 | **$277** | 23,537 | **221x** | **90x** | 98.89% |
| **COCOMO II.2000 Classical** *(6.13 mo, full 2 laptops)* | $156 / 13,266 | $160 / 13,628 | **$316** | 26,894 | **194x** | **79x** | 98.73% |
| **Full 100% CapEx Upper Bound** *(44.2% of $941 / 80,000 INR)* | $156 / 13,266 | $416 / 35,376 | **$572** | 48,642 | **107x** | **44x** | 97.70% |

### D. Combined Deduplicated Portfolio Direct Spend vs. COCOMO II.2000 ($K = 8.711$)

| Cost Scenario | LLM Total (USD / INR) | HW Depr. (USD / INR) | Total Direct (USD) | Total Direct (INR) | vs. Classical ($141,422 / 1,20,20,908 INR) | vs. AI-Tools ($54,603 / 46,41,227 INR) | Direct Savings (vs. AI-Tools) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1-Month Actual Sprint** *(pro-rata HW)* | $353 / 30,000 | $26 / 2,222 | **$379** | 32,222 | **373x** | **144x** | 99.31% |
| **COCOMO II.2000 AI-Tools** *(5.81 mo, full 2 laptops)* | $353 / 30,000 | $152 / 12,901 | **$505** | 42,901 | **280x** | **108x** | 99.08% |
| **COCOMO II.2000 Classical** *(7.90 mo, full 2 laptops)* | $353 / 30,000 | $207 / 17,563 | **$560** | 47,563 | **253x** | **98x** | 98.98% |
| **Full 100% CapEx Upper Bound** *(100% of $941 / 80,000 INR)* | $353 / 30,000 | $941 / 80,000 | **$1,294** | 1,10,000 | **109x** | **42x** | 97.63% |

---

## 6. Executive Summary

| Key Metric | `alpine-os-ss-ranked` *(Unique Code)* | Combined Deduplicated *(Code Only)* | Combined Deduplicated *(All Text)* |
| :--- | ---: | ---: | ---: |
| **Codebase Size** | **3,852 SLOC** (`37` files) | **8,711 SLOC** (`54` files) | **23,249 SLOC** (`256` files) |
| **COCOMO II.2000 — Nominal** | **12.95 PM** · **$145,833** (`1,23,95,836 INR`) | **31.78 PM** · **$357,742** (`3,04,08,110 INR`) | **93.54 PM** · **$1,052,962** (`8,95,01,728 INR`) |
| **COCOMO II.2000 — Classical Calibrated** | **5.44 PM** · **$61,244** (`52,05,751 INR`) | **12.56 PM** · **$141,422** (`1,20,20,908 INR`) | **34.38 PM** · **$387,052** (`3,28,99,383 INR`) |
| **COCOMO II.2000 — AI-Tools Calibrated** | **2.21 PM** · **$24,902** (`21,16,638 INR`) | **4.85 PM** · **$54,603** (`46,41,227 INR`) | **12.47 PM** · **$140,422** (`1,19,35,855 INR`) |
| **1-Month Direct Spend (LLM + Laptop Depr.)** | **$168** (`14,249 INR`) | **$379** (`32,222 INR`) | **$379** (`32,222 INR`) |
| **Leverage ($R$, 1-Mo vs. AI-Tools / Classical)** | **149x** / **365x** | **144x** / **373x** | **370x** / **1,021x** |

<!-- BEGIN_BRAIN_DATA_ADDENDUM -->

---

## Antigravity Brain Data & AI Session Telemetry (`COCOMO II.2000 AI-Tools Calibrated Addendum`)

> Measured from `/home/userland/.gemini/antigravity-cli/brain` across **15** attributed AI session(s) and enriched via `gh` for `Mr-Kumar-Abhishek/alpine-os-ss-ranked`.

| Metric | Value |
| :--- | ---: |
| **GitHub Repository (`gh`)** | [`Mr-Kumar-Abhishek/alpine-os-ss-ranked`](https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked) (Public, `424 KB` on GitHub) |
| **Primary Language (`gh`)** | `Roff` |
| **Attributed AI Sessions** | **15** |
| **Deduplicated Brain Data** | **5.40 MB** (`5,526.2 KB`) |
| **Raw Brain On-Disk Footprint** | 11.19 MB (`11,462.0 KB`) |
| **Estimated AI Tokens (`chars / 4`)** | **325,128** tokens |
| **Recorded Tool Calls** | 0 |
| **Brain Density (`KB / Code SLOC`)** | `0.70 KB/SLOC` (`41.5 tokens/SLOC`) |
| **Brain-to-GitHub Repo Size Ratio** | `13.03x` |
| **COCOMO II.2000 AI-Tools Calibrated Cost** | **$49,351** (`41,94,854 INR`, `4.38 PM`) |
| **Brain-Weighted Pro LLM Allocation (6.35% share)** | **$22** (`1,904 INR`) |

### Brain Data Category Breakdown (Deduplicated)

| Brain Category | Size (KB) | Size (MB) | Share |
| :--- | ---: | ---: | ---: |
| Transcripts (`transcript_full.jsonl`) | 2,129.5 KB | 2.08 MB | 38.5% |
| Steps, Tasks & Messages | 2,133.9 KB | 2.08 MB | 38.6% |
| Scratch Scripts (`scratch/`) | 845.3 KB | 0.83 MB | 15.3% |
| Artifacts & Media (`.md`, `.png`, `.jpg`) | 417.4 KB | 0.41 MB | 7.6% |

<!-- END_BRAIN_DATA_ADDENDUM -->
