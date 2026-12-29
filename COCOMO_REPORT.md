# COCOMO II.2000 & COCOMO 81 Engineering Report — `alpine-os-ss-ranked`

## 1. Project Overview & Scope

| Attribute | Value |
| :--- | :--- |
| **Project** | `alpine-os-ss-ranked` (**`v3.1-iso`** + `os-desktop` `v1.3.2`) |
| **Description** | Sanitized Alpine Linux 3.25.1 (`aarch64`) OS copy: hardening configs, OpenRC services, security tools (`sectools`, `man-db`), custom projects, Git LFS binaries, build-only key/credential/`.apk-new` sanitization with post-build TDD (`tests/test_sanitization.py`), & bootable UEFI ARM64 ISO builder |
| **Repository** | https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked |
| **Latest Release** | [`v3.1-iso`](https://github.com/Mr-Kumar-Abhishek/alpine-os-ss-ranked/releases/tag/v3.1-iso) |
| **Companion Project** | https://github.com/Mr-Kumar-Abhishek/alpine-tui-desktop (`v1.3.2`) |
| **Author** | Abhishek Kumar (`mr.kumar.abhishek@outlook.in`) |
| **Excluded From SLOC** | `.git/` metadata, `__pycache__/`, compiled artifacts (`*.o`, `*.pyc`), Git LFS payloads (`binaries/`), external `v3.1-iso` release archives, `COCOMO_REPORT.md` |
| **Deduplication Policy** | Unique figures exclude embedded `projects/alpine-tui-desktop/` and mirrored `usr/local/share/man/` (`os-desktop.1`, `desktop-tui.1`, `os-desktop.conf.5`) |
| **Currency** | **USD only** ($11,257.20 per Person-Month) |

---

## 2. Methodology & LaTeX/MathJax Formulas

### A. Model Equations (Boehm et al., 1981 & COCOMO II.2000 Post-Architecture)

| Model | Effort $E$ (Person-Months) | Schedule $T$ (Months) | Avg. Team Size $P$ | Best Fit |
| :--- | :--- | :--- | :--- | :--- |
| **Basic COCOMO 81 (Organic)** | $E = 2.4 \cdot K^{1.05}$ | $T = 2.5 \cdot E^{0.38}$ | $P = E / T$ | Small cohesive teams |
| **Basic COCOMO 81 (Semi-Detached)** | $E = 3.0 \cdot K^{1.12}$ | $T = 2.5 \cdot E^{0.35}$ | $P = E / T$ | OS hardening, OpenRC, ISO & systems tooling |
| **COCOMO II.2000 — Nominal** | $E = 2.94 \cdot K^{1.0997}$ | $T = 3.67 \cdot E^{0.31794}$ | $P = E / T$ | Post-Architecture uncalibrated baseline |
| **COCOMO II.2000 — Classical Calibrated** | $E = 2.94 \cdot K^{1.0256} \cdot 0.464095$ | $T = 3.67 \cdot E^{0.30312}$ | $P = E / T$ | Experienced Linux/systems engineer |

### B. COCOMO II.2000 Calibration Drivers

| Calibration Tier | Scale Factors ($SF_j$) | $\sum SF_j$ | $E_{\text{exp}}$ | Effort Multipliers ($EM_i \neq 1.0$) | $\mathrm{EAF}$ |
| :--- | :--- | ---: | ---: | :--- | ---: |
| **Nominal** | All Nominal | 18.97 | 1.0997 | All `1.00` | `1.000000` |
| **Classical Calibrated** | `PREC=H (2.48)`, `FLEX=H (2.03)`, `RESL=H (2.83)`, `TEAM=VH (1.10)`, `PMAT=H (3.12)` | 11.56 | 1.0256 | `ACAP=0.85`, `PCAP=0.88`, `APEX=0.88`, `PLEX=0.91`, `LTEX=0.91`, `TOOL=0.90`, `SITE=0.86`, `RELY=1.10` | `0.464095` |

### C. Cost & Schedule Equations

```math
\begin{aligned}
K &= \frac{\mathrm{SLOC}}{1000}, \qquad E_{\mathrm{exp}} = 0.91 + 0.01 \sum_{j=1}^{5} SF_j, \qquad F_{\mathrm{sched}} = 0.28 + 0.2\,(E_{\mathrm{exp}} - 0.91) \\[6pt]
C_{\mathrm{COCOMO,USD}} &= E \times \$11{,}257.20\ \mathrm{USD}, \qquad \mathrm{Hours} = E \times 152
\end{aligned}
```

---

## 3. Source Lines of Code (SLOC) Breakdown (`v3.1-iso` + `os-desktop` `v1.3.2`)

### A. `alpine-os-ss-ranked` — Deduplicated Unique Footprint

| Language / Category | Files | Total Lines | Blank | Comments | SLOC | Share of Unique SLOC |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Man Pages (`roff`: `.1`, `.5`, `.7`, `.8`) | 190 | 12,638 | 385 | 5 | **12,248** | 67.9% |
| Shell Scripts (`.sh`, ISO/rootfs builders, OpenRC init/hooks) | 13 | 3,127 | 333 | 120 | **2,674** | 14.8% |
| Manifests / Package Lists | 5 | 1,503 | 0 | 0 | **1,503** | 8.3% |
| Python (`generate-manpages.py`, `tests/test_sanitization.py`) | 2 | 691 | 43 | 9 | **639** | 3.5% |
| System Config (`/etc/*`, incl. `searchsploit_rc`) | 12 | 489 | 63 | 0 | **426** | 2.4% |
| Markdown (`README.md`, `docs/developer/*.md`) | 5 | 492 | 117 | 0 | **375** | 2.1% |
| Config / INI (`.conf`, `.template`) | 6 | 1,522 | 107 | 1,318 | **97** | 0.5% |
| Shell / Dotfiles (`.bashrc`, `.bash_profile`, `.git*`) | 4 | 102 | 9 | 9 | **84** | 0.5% |
| **Total Unique (All Tracked Text)** | **237** | **20,564** | **1,057** | **1,461** | **18,046** | **100.0%** |
| **Unique Code, Scripts, Configs & Tests Only** | **37** | **5,931** | **555** | **1,456** | **3,920** | **21.7%** |

### B. Portfolio Comparison (`alpine-os-ss-ranked` & `alpine-tui-desktop`)

| Scope | Files | Code/Script/Config SLOC | All Tracked Text SLOC |
| :--- | ---: | ---: | ---: |
| `alpine-tui-desktop` (`v1.3.2` standalone) | 18 / 22 | **5,444** | **6,088** |
| `alpine-os-ss-ranked` *(deduplicated unique, `v3.1-iso`)* | 37 / 237 | **3,920** | **18,046** |
| **Combined Deduplicated Portfolio** | **55 / 259** | **9,364** | **24,134** |

---

## 4. COCOMO II.2000 & COCOMO 81 Estimates (USD)

### A. Code, Scripts, Configs & Tests Only *(Recommended Engineering View)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 3.920 | COCOMO 81 Organic | 10.07 | 1,531.1 | 6.01 | 1.68 | **$113,395** |
| `alpine-os-ss-ranked` *(unique)* | 3.920 | COCOMO 81 Semi-Detached | 13.85 | 2,105.9 | 6.27 | 2.21 | **$155,967** |
| `alpine-os-ss-ranked` *(unique)* | 3.920 | **COCOMO II.2000 — Nominal** | 13.21 | 2,007.4 | 8.34 | 1.58 | **$148,667** |
| `alpine-os-ss-ranked` *(unique)* | **3.920** | **COCOMO II.2000 — Classical Calibrated** | **5.54** | **841.9** | **6.17** | **0.90** | **$62,353** |
| **Combined Deduplicated** | 9.364 | COCOMO 81 Organic | 25.13 | 3,820.2 | 8.51 | 2.95 | **$282,928** |
| **Combined Deduplicated** | 9.364 | COCOMO 81 Semi-Detached | 36.74 | 5,584.7 | 8.83 | 4.16 | **$413,608** |
| **Combined Deduplicated** | 9.364 | **COCOMO II.2000 — Nominal** | 34.41 | 5,230.1 | 11.30 | 3.04 | **$387,341** |
| **Combined Deduplicated** | **9.364** | **COCOMO II.2000 — Classical Calibrated** | **13.53** | **2,056.5** | **8.08** | **1.67** | **$152,305** |

### B. All Tracked Text *(Including Man Pages, Docs & Manifests)*

| Scope | $K$ ($\mathrm{KSLOC}$) | Model | Effort $E$ ($\mathrm{PM}$) | Hours (@152 h/PM) | Schedule $T$ ($\mathrm{mo}$) | Team $P$ | Est. Cost (USD) |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| `alpine-os-ss-ranked` *(unique)* | 18.046 | COCOMO 81 Organic | 50.05 | 7,607.7 | 11.06 | 4.53 | **$563,432** |
| `alpine-os-ss-ranked` *(unique)* | 18.046 | COCOMO 81 Semi-Detached | 76.61 | 11,644.2 | 11.41 | 6.71 | **$862,379** |
| `alpine-os-ss-ranked` *(unique)* | 18.046 | **COCOMO II.2000 — Nominal** | 70.79 | 10,760.5 | 14.22 | 4.98 | **$796,929** |
| `alpine-os-ss-ranked` *(unique)* | **18.046** | **COCOMO II.2000 — Classical Calibrated** | **26.52** | **4,030.3** | **9.91** | **2.68** | **$298,489** |
| **Combined Deduplicated** | 24.134 | COCOMO 81 Organic | 67.92 | 10,323.2 | 12.42 | 5.47 | **$764,544** |
| **Combined Deduplicated** | 24.134 | COCOMO 81 Semi-Detached | 106.09 | 16,125.4 | 12.79 | 8.29 | **$1,194,253** |
| **Combined Deduplicated** | 24.134 | **COCOMO II.2000 — Nominal** | 97.46 | 14,813.9 | 15.74 | 6.19 | **$1,097,123** |
| **Combined Deduplicated** | **24.134** | **COCOMO II.2000 — Classical Calibrated** | **35.73** | **5,430.3** | **10.85** | **3.29** | **$402,170** |

---

## 5. Sanitization & Release Verification (`v3.1-iso`)

| Check | Scope | Result |
| :--- | :--- | :--- |
| **`gitleaks detect --no-git`** | Full repository (`1.60 MB` scanned) | **0 leaks found** |
| **`tests/test_sanitization.py` (Repo)** | Git tree, shell dotfiles, developer docs, rules | **6 / 6 passed** (`1` artifact check skipped without `BUILD_ARTIFACT`) |
| **`tests/test_sanitization.py` (RootFS)** | `v3.1-iso` RootFS snapshot (`237,218` entries, `5.07 GiB`) | **7 / 7 passed**, **Forbidden paths: 0** |
| **UEFI ARM64 ISO Audit** | `v3.1-iso` SquashFS (`237,537` entries, `4.87 GiB`) | **AUDIT PASSED**, **Forbidden paths: 0** |

---

## 6. Executive Summary

| Key Metric | `alpine-os-ss-ranked` *(Unique Code)* | Combined Deduplicated *(Code Only)* | Combined Deduplicated *(All Text)* |
| :--- | ---: | ---: | ---: |
| **Codebase Size** | **3,920 SLOC** (`37` files) | **9,364 SLOC** (`55` files) | **24,134 SLOC** (`259` files) |
| **COCOMO II.2000 — Nominal** | **13.21 PM** · **$148,667** | **34.41 PM** · **$387,341** | **97.46 PM** · **$1,097,123** |
| **COCOMO II.2000 — Classical Calibrated** | **5.54 PM** · **$62,353** | **13.53 PM** · **$152,305** | **35.73 PM** · **$402,170** |
