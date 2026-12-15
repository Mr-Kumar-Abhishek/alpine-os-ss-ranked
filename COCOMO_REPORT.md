# COCOMO II.2000 & COCOMO 81 Engineering Report — `alpine-os-ss-ranked`

## 1. Project Overview & Scope

| Attribute | Value |
| :--- | :--- |
| **Project** | `alpine-os-ss-ranked` (**`v2.1-iso`** + `docs/developer/`) |
| **Description** | Sanitized Alpine Linux 3.24.4 (`aarch64`) OS copy: hardening configs, OpenRC services, security tools, custom projects, Git LFS binaries, build-only key/`agy`/brain sanitization & bootable UEFI ARM64 ISO builder |
| **Repository** | https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked |
| **Latest Release** | [`v2.1-iso`](https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked/releases/tag/v2.1-iso) |
| **Companion Project** | https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop (`v1.1.0`) |
| **Author** | Abhishek Kumar (`mr.kumar.abhishek@outlook.in`) |
| **Excluded From SLOC** | `.git/` metadata, `__pycache__/`, compiled artifacts (`*.o`, `*.pyc`), Git LFS payloads (`binaries/`), external `v2.1-iso` release archives, `COCOMO_REPORT.md` |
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

## 3. Source Lines of Code (SLOC) Breakdown (`v2.1-iso` + `docs/developer/`)

### A. `alpine-os-ss-ranked` — Deduplicated Unique Footprint

| Language / Category | Files | Total Lines | Blank | Comments | SLOC | Share of Unique SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 96 | 7,262 | 362 | 3 | **6,897** | 58.1% |
| Shell Scripts (`.sh`, ISO/rootfs builders, OpenRC init/hooks) | 16 | 3,125 | 335 | 146 | **2,644** | 22.3% |
| Manifests / Package Lists | 5 | 1,402 | 0 | 0 | **1,402** | 11.8% |
| Python (`generate-manpages.py`) | 1 | 483 | 13 | 7 | **463** | 3.9% |
| Markdown (`README.md`, `docs/developer/*.md`) | 4 | 285 | 62 | 0 | **223** | 1.9% |
| Config / INI (`.conf`, `.template`) | 6 | 1,522 | 107 | 1,318 | **97** | 0.8% |
| Shell / Dotfiles (`.bashrc`, `.bash_profile`, `.git*`) | 4 | 101 | 9 | 10 | **82** | 0.7% |
| System Config (`/etc/*`, incl. `searchsploit_rc`) | 6 | 76 | 9 | 7 | **60** | 0.5% |
| **Total Unique (All Tracked Text)** | **138** | **14,256** | **897** | **1,491** | **11,868** | **100.0%** |
| **Unique Code, Scripts & Configs Only** | **33** | **5,307** | **473** | **1,488** | **3,346** | **28.2%** |

### B. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Code/Script/Config SLOC | All Tracked Text SLOC |
| :--- | ---: | ---: | ---: |
| `alpine-tui-desktop` (`v1.1.0` standalone) | 17 / 21 | **4,297** | **4,847** |
| `alpine-os-ss-ranked` *(deduplicated unique)* | 33 / 138 | **3,346** | **11,868** |
| **Combined Deduplicated Portfolio** | **50 / 159** | **7,643** | **16,715** |

---

## 4. COCOMO II.2000 & COCOMO 81 Estimates (USD & INR)

### A. Code, Scripts & Configs Only *(Recommended Engineering View)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 3.346 | COCOMO 81 Organic | 8.53 | 1,296.6 | 5.65 | 1.51 | **$96,027** | 81,62,304 |
| `alpine-os-ss-ranked` *(unique)* | 3.346 | COCOMO 81 Semi-Detached | 11.60 | 1,763.8 | 5.90 | 1.97 | **$130,623** | 1,11,02,981 |
| `alpine-os-ss-ranked` *(unique)* | 3.346 | **COCOMO II.2000 — Nominal** | 11.10 | 1,686.6 | 7.89 | 1.41 | **$124,910** | 1,06,17,391 |
| `alpine-os-ss-ranked` *(unique)* | 3.346 | **COCOMO II.2000 — Classical Calibrated** | 4.71 | 715.7 | 5.87 | 0.80 | **$53,007** | 45,05,585 |
| `alpine-os-ss-ranked` *(unique)* | **3.346** | **COCOMO II.2000 — AI-Tools Calibrated** | **1.93** | **293.6** | **4.44** | **0.43** | **$21,744** | **18,48,252** |
| **Combined Deduplicated** | 7.643 | COCOMO 81 Organic | 20.31 | 3,086.8 | 7.85 | 2.59 | **$228,596** | 1,94,30,662 |
| **Combined Deduplicated** | 7.643 | COCOMO 81 Semi-Detached | 29.27 | 4,448.6 | 8.15 | 3.59 | **$329,463** | 2,80,04,388 |
| **Combined Deduplicated** | 7.643 | **COCOMO II.2000 — Nominal** | 27.52 | 4,183.3 | 10.53 | 2.61 | **$309,815** | 2,63,34,308 |
| **Combined Deduplicated** | 7.643 | **COCOMO II.2000 — Classical Calibrated** | 10.99 | 1,669.8 | 7.59 | 1.45 | **$123,667** | 1,05,11,695 |
| **Combined Deduplicated** | **7.643** | **COCOMO II.2000 — AI-Tools Calibrated** | **4.28** | **650.0** | **5.60** | **0.76** | **$48,142** | **40,92,030** |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) | Est. Cost (INR) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 11.868 | COCOMO 81 Organic | 32.23 | 4,899.6 | 9.36 | 3.45 | **$362,859** | 3,08,43,025 |
| `alpine-os-ss-ranked` *(unique)* | 11.868 | COCOMO 81 Semi-Detached | 47.91 | 7,282.3 | 9.68 | 4.95 | **$539,330** | 4,58,43,039 |
| `alpine-os-ss-ranked` *(unique)* | 11.868 | **COCOMO II.2000 — Nominal** | 44.65 | 6,787.1 | 12.28 | 3.64 | **$502,656** | 4,27,25,742 |
| `alpine-os-ss-ranked` *(unique)* | 11.868 | **COCOMO II.2000 — Classical Calibrated** | 17.25 | 2,622.2 | 8.70 | 1.98 | **$194,205** | 1,65,07,410 |
| `alpine-os-ss-ranked` *(unique)* | **11.868** | **COCOMO II.2000 — AI-Tools Calibrated** | **6.53** | **992.7** | **6.33** | **1.03** | **$73,521** | **62,49,258** |
| **Combined Deduplicated** | 16.715 | COCOMO 81 Organic | 46.18 | 7,019.6 | 10.73 | 4.31 | **$519,880** | 4,41,89,822 |
| **Combined Deduplicated** | 16.715 | COCOMO 81 Semi-Detached | 70.31 | 10,686.9 | 11.08 | 6.35 | **$791,463** | 6,72,74,381 |
| **Combined Deduplicated** | 16.715 | **COCOMO II.2000 — Nominal** | 65.07 | 9,891.0 | 13.84 | 4.70 | **$732,534** | 6,22,65,392 |
| **Combined Deduplicated** | 16.715 | **COCOMO II.2000 — Classical Calibrated** | 24.51 | 3,725.7 | 9.68 | 2.53 | **$275,928** | 2,34,53,909 |
| **Combined Deduplicated** | **16.715** | **COCOMO II.2000 — AI-Tools Calibrated** | **9.08** | **1,380.2** | **6.97** | **1.30** | **$102,215** | **86,88,310** |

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
| `alpine-tui-desktop` (`v1.1.0`) | 4,297 | 56.2% | $198 | 16,866 |
| **`alpine-os-ss-ranked` (`v2.1-iso`, unique)** | **3,346** | **43.8%** | **$155** | **13,134** |
| **Combined Deduplicated Total** | **7,643** | **100.0%** | **$353** | **30,000** |

### C. Direct Spend vs. COCOMO II.2000 Benchmarks (`alpine-os-ss-ranked` Unique Code, $K = 3.346$)

| Cost Scenario | LLM Share (USD) | HW Depr. (USD) | Total Direct (USD) | Total Direct (INR) | vs. Classical ($53,007) | vs. AI-Tools ($21,744) | Direct Savings (vs. AI-Tools) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1-Month Actual Sprint** *(43.8% pro-rata HW)* | $155 | $11 | **$166** | 14,107 | **319x** | **131x** | 99.24% |
| **COCOMO II.2000 AI-Tools** *(4.44 mo, full 2 laptops)* | $155 | $116 | **$271** | 23,001 | **196x** | **80x** | 98.76% |
| **COCOMO II.2000 Classical** *(5.87 mo, full 2 laptops)* | $155 | $153 | **$308** | 26,178 | **172x** | **71x** | 98.58% |
| **Full 100% CapEx Upper Bound** *(43.8% of $941)* | $155 | $412 | **$567** | 48,157 | **94x** | **38x** | 97.39% |

### D. Combined Deduplicated Portfolio Direct Spend vs. COCOMO II.2000 ($K = 7.643$)

| Cost Scenario | LLM Total (USD) | HW Depr. (USD) | Total Direct (USD) | Total Direct (INR) | vs. Classical ($123,667) | vs. AI-Tools ($48,142) | Direct Savings (vs. AI-Tools) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **1-Month Actual Sprint** *(full 2 laptops)* | $353 | $26 | **$379** | 32,222 | **326x** | **127x** | 99.21% |
| **COCOMO II.2000 AI-Tools** *(5.60 mo, full 2 laptops)* | $353 | $146 | **$499** | 42,444 | **248x** | **96x** | 98.96% |
| **COCOMO II.2000 Classical** *(7.59 mo, full 2 laptops)* | $353 | $198 | **$551** | 46,867 | **224x** | **87x** | 98.85% |
| **Full 100% CapEx Upper Bound** *(100% of $941)* | $353 | $941 | **$1,294** | 1,10,000 | **96x** | **37x** | 97.31% |

---

## 6. Executive Summary

| Key Metric | `alpine-os-ss-ranked` *(Unique Code)* | Combined Deduplicated *(Code Only)* | Combined Deduplicated *(All Text)* |
| :--- | ---: | ---: | ---: |
| **Codebase Size** | **3,346 SLOC** (`33` files) | **7,643 SLOC** (`50` files) | **16,715 SLOC** (`159` files) |
| **COCOMO II.2000 — Nominal** | **11.10 PM** · **$124,910** (`1,06,17,391 INR`) | **27.52 PM** · **$309,815** (`2,63,34,308 INR`) | **65.07 PM** · **$732,534** (`6,22,65,392 INR`) |
| **COCOMO II.2000 — Classical Calibrated** | **4.71 PM** · **$53,007** (`45,05,585 INR`) | **10.99 PM** · **$123,667** (`1,05,11,695 INR`) | **24.51 PM** · **$275,928** (`2,34,53,909 INR`) |
| **COCOMO II.2000 — AI-Tools Calibrated** | **1.93 PM** · **$21,744** (`18,48,252 INR`) | **4.28 PM** · **$48,142** (`40,92,030 INR`) | **9.08 PM** · **$102,215** (`86,88,310 INR`) |
| **1-Month Direct Spend (LLM + Laptop Depr.)** | **$166** (`14,107 INR`) | **$379** (`32,222 INR`) | **$379** (`32,222 INR`) |
| **Leverage ($R$, 1-Mo vs. AI-Tools / Classical)** | **131x** / **319x** | **127x** / **326x** | **270x** / **728x** |
