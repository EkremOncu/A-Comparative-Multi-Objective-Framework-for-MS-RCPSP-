# MS-RCPSP-J30: Controlled multi-skill instances derived from PSPLIB J30, instance generator and data-preparation code

**Authors:** Muhammed Ekrem Öncü, Yusuf Sönmez (Gazi University, Ankara, Türkiye)

**Related article:** Öncü, M. E., Sönmez, Y. *Skill deficiency, workload balance and makespan in multi-skill project scheduling: a controlled benchmark and a comprehensive evaluation of multi-objective evolutionary algorithms* (under review).

**Licences:** instances and results — CC BY 4.0; code — MIT (see `LICENSE.md`).

This record contains the benchmark instances, the code that builds them and maps PSPLIB J30 and iMOPSE to the tri-objective model, and the per-instance results and pairwise tests referred to in the article:

| File | Contents |
|---|---|
| `veri_seti.zip` | The 864 multi-skill instances (JSON), the instance index and the scenario definitions (folder `veri_seti/`) |
| `data_preparation.zip` | MATLAB code: PSPLIB reader, scenario definitions, instance generator, iMOPSE adaptation, evaluation of the three objectives and JSON export |
| `results.zip` | Per-instance results and all pairwise statistical tests of the experiments of the article: J30 main, J30 scenarios, iMOPSE, budget experiment, component analyses and design selection |

Some folder, file and column names are in Turkish, as they were produced by the original code; a glossary is given at the end of this file.

---

## 1. The problem

Tri-objective multi-skill resource-constrained project scheduling problem (MS-RCPSP). Each activity is performed by a team of individual workers (one of up to ten admissible teams, called *modes*); all three objectives are minimised:

* **C_max** — project makespan;
* **L_skill** — skill deficiency: average relative shortfall of the assigned workers' proficiency below the target level of their roles, L_skill = (1/Z) Σ_i c_{i,m_i}, Z = total number of roles;
* **B_load** — workload imbalance: mean absolute difference between the workers' utilisation rates, B_load = 2 / (|R|(|R|−1) C_max) · Σ_{r<r'} |B_r − B_r'|, B_r = busy time of worker r.

## 2. Instances (`veri_seti.zip`)

The 480 precedence networks of the PSPLIB J30 set (Kolisch & Sprecher, 1997) are kept; the four renewable resources of J30 are interpreted as four skills. The multi-skill layer (workers, skills, proficiencies, minimum and target levels, admissible teams and proficiency-dependent durations) is generated with a seeded procedure, so every instance can be reproduced exactly with the code in `data_preparation.zip` (Section 3).

| Folder / file | Contents |
|---|---|
| `ana/` | **Main experiment** — 480 instances: all J30 networks under the baseline scenario T0 (`j30<p>_<i>_T0.json`) |
| `senaryo/` | **Scenario experiment** — 384 instances: 48 networks `j30<p>_1` (one per J30 parameter class) × 8 scenarios |
| `ornek_indeksi.csv` | One row per instance: experiment, instance, PSPLIB file, scenario, seed, number of activities, number of workers, mean/maximum team size, mean number of modes, number of generator repairs (always 0) |
| `senaryolar.csv` | Scenario definitions (`kod` = code, `kappa` = pool size, `pi` = multi-skilling probability, `het` = 1 for heterogeneous proficiency) |

### Scenarios (baseline + 2 × 2 × 2 full factorial)

| Code | Pool size κ | Multi-skilling π | Proficiency |
|---|---|---|---|
| T0 (baseline) | 1.5 | 0.35 | heterogeneous U(0.4, 1.0) |
| S1_DKO / S2_DKH | 1.0 (narrow) | 0.2 (scarce) | homogeneous U(0.6, 0.9) / heterogeneous |
| S3_DCO / S4_DCH | 1.0 (narrow) | 0.5 (frequent) | homogeneous / heterogeneous |
| S5_GKO / S6_GKH | 2.0 (wide) | 0.2 (scarce) | homogeneous / heterogeneous |
| S7_GCO / S8_GCH | 2.0 (wide) | 0.5 (frequent) | homogeneous / heterogeneous |

(D/G = narrow/wide pool, K/C = scarce/frequent multi-skilling, O/H = homogeneous/heterogeneous proficiency.)

### JSON format (one file per instance)

All indices are **1-based**. Task 1 and task `n_tasks` are the dummy source and sink.

| Field | Size | Meaning |
|---|---|---|
| `durations_base` | n | J30 duration d_i (reference duration of a team at the target level) |
| `predecessors` | n lists | immediate predecessors of each task |
| `roles` | n × 4 | q_is, number of workers required with skill s |
| `min_proficiency`, `target_proficiency` | n × 4 | l_is, h_is |
| `worker_has_skill`, `proficiency` | W × 4 | skill ownership and proficiency w_rs ∈ [0, 1] |
| `modes` | n lists | admissible teams: `workers`, `skills` (role of each worker), `duration` d_im, `skill_loss` c_im |
| `source` | — | PSPLIB file, scenario parameters and generator seed |

The 36 iMOPSE instances used in the article are **not** redistributed here; they are available from the iMOPSE library (Myszkowski et al., 2019). They can be mapped to the three-objective model with `veri/imopse_oku.m` (Section 3; Section 4.3 of the article).

## 3. Data-preparation code (`data_preparation.zip`)

Requirements: MATLAB (developed with R2026a; no toolboxes required), the PSPLIB J30 files (`j30<p>_<i>.sm`, available from the PSPLIB website) and, for the iMOPSE adaptation, the iMOPSE `.def` files. Comments in the code are in Turkish.

| File | Contents |
|---|---|
| `veri/psplib_oku.m` | Reads a PSPLIB J30 `.sm` file (network, durations, resource requests and capacities) |
| `veri/senaryolar.m` | Definitions of the baseline scenario T0 and the eight factorial scenarios |
| `veri/senaryo_uret.m` | **Instance generator**: builds the multi-skill layer (roles, workforce, proficiencies, minimum and target levels, admissible teams, mode durations d_im and skill deficiencies c_im) from a J30 network, a scenario and a seed (Section 4.1 and Algorithm 1 of the article) |
| `veri/imopse_oku.m` | Reads an iMOPSE `.def` file and maps it to the tri-objective model (Section 4.3 of the article): proficiency w = (level + 1)/(L_max + 1); minimum level = required level; target level one level above the requirement; one worker per activity, each qualified worker being one mode; durations as in iMOPSE; c_im = max(0, h − w)/h |
| `cekirdek/mo_ssgs.m` | Evaluation of a solution: multi-mode serial schedule generation scheme for the random-key representation and computation of C_max, L_skill and B_load |
| `deney/is_listesi.m` | List of the instances of each experiment with their seeds |
| `deney/ornekleri_disa_aktar.m` | Regenerates the 864 instances and exports them as JSON together with `ornek_indeksi.csv` and `senaryolar.csv` |
| `deney/deney_ayarlari.m` | Data paths (reduced version of the original settings file): set the J30 and iMOPSE folders here |

Regenerate a single J30-derived instance or read an iMOPSE instance:

```matlab
addpath veri cekirdek deney
S = senaryolar();                                     % S(1) = T0, S(2..9) = S1_DKO ... S8_GCH
project = senaryo_uret('j3010_1.sm', S(1), 100101);   % PSPLIB file, scenario, seed
project = imopse_oku('100_5_20_9_D3.def');            % iMOPSE file
```

Regenerate and export all 864 instances (after setting the paths in `deney/deney_ayarlari.m`):

```matlab
addpath deney; ornekleri_disa_aktar
```

The seed of every instance is listed in `ornek_indeksi.csv` (column `tohum`) and in the `source` field of its JSON file; an optional fourth argument of `senaryo_uret` sets the maximum number of modes per activity (default 10). A solution x = [p_1..p_n | g_1..g_n] ∈ [0, 1]^{2n} (priority keys and mode keys, Section 5.1 of the article) is evaluated with `[C_max, L_skill, B_load] = mo_ssgs(project, x)`.

## 4. Results (`results.zip`)

These files contain the per-instance results and the statistical tests behind every table of the article. Per-instance values are medians over the independent runs. Unless stated otherwise, fronts are reduced to at most 100 solutions (the equal-output-size setting of the article).

| File | Experiment | Article |
|---|---|---|
| `sonuclar/analiz_ana_17alg_k100/Analiz_ana.xlsx` | J30 main experiment (480 instances, 17 algorithms) | Tables 7, S3, S7 |
| `sonuclar/analiz_senaryo_17alg_k100/Analiz_senaryo.xlsx` | J30 scenario experiment (384 instances) | Tables 7, S3 |
| `sonuclar_iMOPSE/analiz_imopse_17alg_k100/Analiz_imopse.xlsx` | iMOPSE instances (36 instances, 20,000 evaluations) | Tables 7, S3 |
| `sonuclar_kapsamli/Kapsamli_{ana,senaryo,imopse}_17alg_k100.xlsx` | Control-method tests (SLA-NSGA-III against each algorithm: W/T/L, A12, Holm), per-group tests, factor effects, Bayesian signed-rank tests, extreme-point ranks and tests | Tables 8, 9, 10, 13, S5 |
| `sonuclar/analiz_ana_17alg/`, `sonuclar/analiz_senaryo_17alg/`, `sonuclar_iMOPSE/analiz_imopse_17alg/` | Same experiments **without** output-size control (unbounded archives of NTGA2 and B-NTGA) | Table S4 |
| `sonuclar_dogrulama/Dogrulama_DTLZ.xlsx` | Verification of the baseline implementations against PlatEMO on DTLZ1–DTLZ4 | Table S1 |
| `sonuclar_butce/analiz_butce_5alg_k100/Analiz_butce.xlsx` | Budget experiment: 18 IM200 instances, 5 algorithms, 20,000 / 50,000 / 100,000 evaluations | Table 11 |
| `sonuclar_kapsamli/Kapsamli_butce_bayes.xlsx` | Bayesian signed-rank tests of the budget experiment | Table 11 |
| `sonuclar/analiz_ablasyon2/Analiz_ablasyon2.xlsx` | Component analysis on the 48 networks `j30<p>_1` (20,000 evaluations) | Table 12 |
| `sonuclar_butce/analiz_ablasyon_butce/Analiz_ablasyon_butce.xlsx` | Component analysis on the 18 IM200 instances at three budgets | Tables 12, S6 |
| `sonuclar/analiz_ayar/Analiz_ayar.xlsx` | Design selection on the separate tuning set (48 networks `j30<p>_2`) | Table S8 |

Main sheets: `Ornekler` / `Ornek_HV` (per-instance results), `Test_HV`, `Test_IGD`, `Test_Spacing` (pairwise Wilcoxon signed-rank tests with Holm's correction; in the budget files one sheet per budget, e.g. `Test_HV_50k`), `Friedman` (mean ranks), `Birlesik_Sira` (combined rank), `C_metrik` (coverage), `Yakinsama_HV` (convergence), `Amac_EnIyi` (extreme points), `SLA_vs_surumler` (full method against each variant), `Ozet` (summary). Sheets of `Kapsamli_*.xlsx`: `Grup_testleri`, `Grup_siralari` (tests and ranks per group), `Faktor_etkisi` (factor effects), `Bayes_isaretli_sira` (Bayesian signed-rank), `Amac_sira_*`, `Amac_testleri` (extreme points). The sheets `AOS_*` record the operator-selection probabilities of SLA-NSGA-III. Raw approximation sets of the individual runs are not included.

### Algorithm and variant names in the result files

| Result files | Article |
|---|---|
| `SLA-NSGA-III-v2` | SLA-NSGA-III (the method of the article) |
| `SLA-noHS`, `SLA-noLAM`, `SLA-noSAM` | without HS, without LAM, without SAM |
| `SLA-globalAOS`, `SLA-noAOS`, `SLA-SBXonly` | global AOS, uniform operator choice, SBX only |
| `SLA-v1` (tuning set) | Earlier version (problem-specific operators instead of SBX) |
| `SLA-v2` (tuning set) | HS + LAM + SAM + CPLS, contextual AOS |
| `SLA-v2-noCPLS` (tuning set) | HS + LAM + SAM, contextual AOS — **selected configuration** (= SLA-NSGA-III) |
| `SLA-v2-globalAOS`, `SLA-v2-noAOS` (tuning set) | HS + LAM + SAM + CPLS with global AOS / uniform operator choice |
| `SLA-v2-noSAM`, `SLA-v2-LAMonly` (tuning set) | HS + LAM + CPLS / HS + LAM, contextual AOS |

Column names replace hyphens by underscores (e.g. `HV_SLA_NSGA_III_v2`).

## 5. Glossary of Turkish names

| Turkish | English | Turkish | English |
|---|---|---|---|
| ana | main (experiment) | senaryo | scenario |
| sonuclar | results | analiz | analysis |
| ornek | instance | ornekler | instances |
| senaryolar | scenarios | tohum | seed |
| calisan | worker | ekip | team |
| ort / max | mean / maximum | mod | mode |
| onarim | repair | gercek_gorev | non-dummy activities |
| ozet | summary | sira / birlesik sira | rank / combined rank |
| butce | budget | ablasyon | ablation (component analysis) |
| ayar | tuning | kapsamli | comprehensive |
| surumler | variants | kazanci | gain |
| yakinsama | convergence | amac / en iyi | objective / best |
| deney | experiment | psplib_dosyasi | PSPLIB file |
| veri | data | cekirdek | core |
| oku / uret | read / generate | disa aktar | export |

## 6. How to cite

Please cite the related article and this record. The PSPLIB J30 set should be cited as: Kolisch, R., & Sprecher, A. (1997). PSPLIB – A project scheduling problem library. *European Journal of Operational Research*, 96(1), 205–216.
