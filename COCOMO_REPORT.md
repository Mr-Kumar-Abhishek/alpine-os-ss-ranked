# COCOMO II.2000 & COCOMO 81 Engineering Report — `alpine-os-ss-ranked`

## 1. Project Overview & Scope

| Attribute | Value |
| :--- | :--- |
| **Project** | `alpine-os-ss-ranked` (**`v2.2-iso`** + `docs/developer/`) |
| **Description** | Sanitized Alpine Linux 3.24.4 (`aarch64`) OS copy: hardening configs, OpenRC services, security tools, custom projects, Git LFS binaries, build-only key/`agy`/brain sanitization & bootable UEFI ARM64 ISO builder |
| **Repository** | https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked |
| **Latest Release** | [`v2.2-iso`](https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked/releases/tag/v2.2-iso) |
| **Companion Project** | https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop (`v1.3.1`) |
| **Author** | Abhishek Kumar (`mr.kumar.abhishek@outlook.in`) |
| **Excluded From SLOC** | `.git/` metadata, `__pycache__/`, compiled artifacts (`*.o`, `*.pyc`), Git LFS payloads (`binaries/`), external `v2.2-iso` release archives, `COCOMO_REPORT.md` |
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

## 3. Source Lines of Code (SLOC) Breakdown (`v2.2-iso` + `docs/developer/`)

### A. `alpine-os-ss-ranked` — Deduplicated Unique Footprint

| Language / Category | Files | Total Lines | Blank | Comments | SLOC | Share of Unique SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 96 | 7,262 | 362 | 3 | **6,897** | 58.1% |
| Shell Scripts (`.sh`, ISO/rootfs builders, OpenRC init/hooks) | 16 | 3,125 | 335 | 146 | **2,644** | 22.3% |
| Manifests / Package Lists | 5 | 1,402 | 0 | 0 | **1,402** | 11.8% |
| Python (`generate-manpages.py`) | 1 | 483 | 13 | 7 | **463** | 3.9% |
| Markdown (`README.md`, `docs/developer/*.md`) | 4 | 287 | 62 | 0 | **225** | 1.9% |
| Config / INI (`.conf`, `.template`) | 6 | 1,522 | 107 | 1,318 | **97** | 0.8% |
| Shell / Dotfiles (`.bashrc`, `.bash_profile`, `.git*`) | 4 | 102 | 9 | 10 | **83** | 0.7% |
| System Config (`/etc/*`, incl. `searchsploit_rc`) | 6 | 76 | 9 | 7 | **60** | 0.5% |
| **Total Unique (All Tracked Text)** | **138** | **14,259** | **897** | **1,491** | **11,871** | **100.0%** |
| **Unique Code, Scripts & Configs Only** | **33** | **5,308** | **473** | **1,488** | **3,347** | **28.2%** |

### B. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Code/Script/Config SLOC | All Tracked Text SLOC |
| :--- | ---: | ---: | ---: |
| `alpine-tui-desktop` (`v1.3.1` standalone) | 17 / 21 | **4,859** | **5,477** |
| `alpine-os-ss-ranked` *(deduplicated unique)* | 33 / 138 | **3,347** | **11,871** |
| **Combined Deduplicated Portfolio** | **50 / 159** | **8,206** | **17,348** |

---

## 4. COCOMO II.2000 & COCOMO 81 Estimates (USD & INR)

### A. Code, Scripts & Configs Only *(Recommended Engineering View)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 3.347 | COCOMO 81 Organic | 8.53 | 1,297.0 | 5.65 | 1.51 | **$96,057** | 81,64,866 |
| `alpine-os-ss-ranked` *(unique)* | 3.347 | COCOMO 81 Semi-Detached | 11.61 | 1,764.3 | 5.90 | 1.97 | **$130,667** | 1,11,06,698 |
| `alpine-os-ss-ranked` *(unique)* | 3.347 | **COCOMO II.2000 — Nominal** | 11.10 | 1,687.2 | 7.89 | 1.41 | **$124,952** | 1,06,20,881 |
| `alpine-os-ss-ranked` *(unique)* | 3.347 | **COCOMO II.2000 — Classical Calibrated** | 4.71 | 716.0 | 5.87 | 0.80 | **$53,024** | 45,07,030 |
| `alpine-os-ss-ranked` *(unique)* | **3.347** | **COCOMO II.2000 — AI-Tools Calibrated** | **1.93** | **293.7** | **4.44** | **0.43** | **$21,752** | **18,48,941** |
| **Combined Deduplicated** | 8.206 | COCOMO 81 Organic | 21.88 | 3,325.8 | 8.08 | 2.71 | **$246,309** | 2,09,36,238 |
| **Combined Deduplicated** | 8.206 | COCOMO 81 Semi-Detached | 31.69 | 4,817.2 | 8.38 | 3.78 | **$356,762** | 3,03,24,794 |
| **Combined Deduplicated** | 8.206 | **COCOMO II.2000 — Nominal** | 29.76 | 4,523.4 | 10.79 | 2.76 | **$335,003** | 2,84,75,218 |
| **Combined Deduplicated** | 8.206 | **COCOMO II.2000 — Classical Calibrated** | 11.82 | 1,796.1 | 7.76 | 1.52 | **$133,020** | 1,13,06,724 |
| **Combined Deduplicated** | **8.206** | **COCOMO II.2000 — AI-Tools Calibrated** | **4.58** | **696.1** | **5.71** | **0.80** | **$51,553** | **43,82,043** |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 11.871 | COCOMO 81 Organic | 32.24 | 4,900.8 | 9.36 | 3.45 | **$362,955** | 3,08,51,211 |
| `alpine-os-ss-ranked` *(unique)* | 11.871 | COCOMO 81 Semi-Detached | 47.92 | 7,284.3 | 9.69 | 4.95 | **$539,483** | 4,58,56,019 |
| `alpine-os-ss-ranked` *(unique)* | 11.871 | **COCOMO II.2000 — Nominal** | 44.66 | 6,789.0 | 12.28 | 3.64 | **$502,796** | 4,27,37,619 |
| `alpine-os-ss-ranked` *(unique)* | 11.871 | **COCOMO II.2000 — Classical Calibrated** | 17.26 | 2,623.0 | 8.70 | 1.98 | **$194,258** | 1,65,11,925 |
| `alpine-os-ss-ranked` *(unique)* | **11.871** | **COCOMO II.2000 — AI-Tools Calibrated** | **6.53** | **993.0** | **6.33** | **1.03** | **$73,545** | **62,51,310** |
| **Combined Deduplicated** | 17.348 | COCOMO 81 Organic | 48.02 | 7,299.1 | 10.89 | 4.41 | **$540,572** | 4,59,48,616 |
| **Combined Deduplicated** | 17.348 | COCOMO 81 Semi-Detached | 73.30 | 11,141.0 | 11.24 | 6.52 | **$825,108** | 7,01,34,209 |
| **Combined Deduplicated** | 17.348 | **COCOMO II.2000 — Nominal** | 67.79 | 10,303.7 | 14.02 | 4.83 | **$763,098** | 6,48,63,327 |
| **Combined Deduplicated** | 17.348 | **COCOMO II.2000 — Classical Calibrated** | 25.46 | 3,870.5 | 9.79 | 2.60 | **$286,655** | 2,43,65,635 |
| **Combined Deduplicated** | **17.348** | **COCOMO II.2000 — AI-Tools Calibrated** | **9.41** | **1,430.5** | **7.04** | **1.34** | **$105,946** | **90,05,444** |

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
| `alpine-tui-desktop` (`v1.3.1`) | 4,859 | 59.2% | $209 | 17,764 |
| **`alpine-os-ss-ranked` (`v2.2-iso`, unique)** | **3,347** | **40.8%** | **$144** | **12,236** |
| **Combined Deduplicated Total** | **8,206** | **100.0%** | **$353** | **30,000** |

### C. Direct Spend vs. COCOMO II.2000 Benchmarks (`alpine-os-ss-ranked` Unique Code, $K = 3.347$)

| Cost Scenario | LLM Share (USD) | HW Depr. (USD) | Total Direct (USD) | Total Direct (INR) | vs. Classical ($53,024) | vs. AI-Tools ($21,752) | Direct Savings (vs. AI-Tools) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1-Month Actual Sprint** *(40.8% pro-rata HW)* | $144 | $11 | **$155** | 13,143 | **343x** | **141x** | 99.29% |
| **COCOMO II.2000 AI-Tools** *(4.44 mo, full 2 laptops)* | $144 | $116 | **$260** | 22,111 | **204x** | **84x** | 98.80% |
| **COCOMO II.2000 Classical** *(5.87 mo, full 2 laptops)* | $144 | $153 | **$297** | 25,282 | **178x** | **73x** | 98.63% |
| **Full 100% CapEx Upper Bound** *(40.8% of $941)* | $144 | $384 | **$528** | 44,866 | **100x** | **41x** | 97.57% |

### D. Combined Deduplicated Portfolio Direct Spend vs. COCOMO II.2000 ($K = 8.206$)

| Cost Scenario | LLM Total (USD) | HW Depr. (USD) | Total Direct (USD) | Total Direct (INR) | vs. Classical ($133,020) | vs. AI-Tools ($51,553) | Direct Savings (vs. AI-Tools) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1-Month Actual Sprint** *(pro-rata HW)* | $353 | $26 | **$379** | 32,222 | **351x** | **136x** | 99.26% |
| **COCOMO II.2000 AI-Tools** *(5.71 mo, full 2 laptops)* | $353 | $149 | **$502** | 42,688 | **265x** | **103x** | 99.03% |
| **COCOMO II.2000 Classical** *(7.76 mo, full 2 laptops)* | $353 | $203 | **$556** | 47,240 | **239x** | **93x** | 98.92% |
| **Full 100% CapEx Upper Bound** *(100% of $941)* | $353 | $941 | **$1,294** | 1,10,000 | **103x** | **40x** | 97.49% |

---

## 6. Executive Summary

| Key Metric | `alpine-os-ss-ranked` *(Unique Code)* | Combined Deduplicated *(Code Only)* | Combined Deduplicated *(All Text)* |
| :--- | ---: | ---: | ---: |
| **Codebase Size** | **3,347 SLOC** (`33` files) | **8,206 SLOC** (`50` files) | **17,348 SLOC** (`159` files) |
| **COCOMO II.2000 — Nominal** | **11.10 PM** · **$124,952** (`1,06,20,881 INR`) | **29.76 PM** · **$335,003** (`2,84,75,218 INR`) | **67.79 PM** · **$763,098** (`6,48,63,327 INR`) |
| **COCOMO II.2000 — Classical Calibrated** | **4.71 PM** · **$53,024** (`45,07,030 INR`) | **11.82 PM** · **$133,020** (`1,13,06,724 INR`) | **25.46 PM** · **$286,655** (`2,43,65,635 INR`) |
| **COCOMO II.2000 — AI-Tools Calibrated** | **1.93 PM** · **$21,752** (`18,48,941 INR`) | **4.58 PM** · **$51,553** (`43,82,043 INR`) | **9.41 PM** · **$105,946** (`90,05,444 INR`) |
| **1-Month Direct Spend (LLM + Laptop Depr.)** | **$155** (`13,143 INR`) | **$379** (`32,222 INR`) | **$379** (`32,222 INR`) |
| **Leverage ($R$, 1-Mo vs. AI-Tools / Classical)** | **141x** / **343x** | **136x** / **351x** | **279x** / **756x** |
