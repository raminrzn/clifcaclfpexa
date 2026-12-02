# clifcaclfpexa

The **CLIF-C ACLF** model (2014) applies to patients with cirrhosis and
acute-on-chronic liver failure (ACLF). It gives:

- the CLIF-C organ failure (OF) score and the ACLF grade;
- the CLIF-C ACLF score;
- the probability of death within 28, 90, 180 and 365 days.

Jalan R, Saliba F, Pavesi M, et al. Development and validation of a
prognostic score to predict mortality in patients with acute-on-chronic
liver failure. *J Hepatol.* 2014;61(5):1038–1047.
[doi:10.1016/j.jhep.2014.06.012](https://doi.org/10.1016/j.jhep.2014.06.012)

The model was derived in 275 patients with ACLF from the CANONIC study and
validated externally in 225.

## Source

The paper itself, page 1041, read from the open-access copy in the Leiden
University repository
([hdl:1887/117237](https://hdl.handle.net/1887/117237)). The supplement
(`mmc1.pdf`) holds only the older CLIF-SOFA table, a table of risk factors
and a figure.

- **CLIF-C OF score.** Table 2 of the paper: six organ subscores of 1–3,
  totalling 6–18.

  | Organ | 1 | 2 | 3 |
  |---|---|---|---|
  | Liver, bilirubin mg/dL | < 6 | 6 to < 12 | ≥ 12 |
  | Kidney, creatinine mg/dL | < 2 | 2 to < 3.5 | ≥ 3.5, or renal replacement |
  | Brain, West Haven grade | 0 | 1–2 | 3–4 |
  | Coagulation, INR | < 2.0 | 2.0 to < 2.5 | ≥ 2.5 |
  | Circulation | MAP ≥ 70 | MAP < 70 | vasopressors |
  | Respiration, PaO₂/FiO₂ (or SpO₂/FiO₂) | > 300 (> 357) | > 200 to ≤ 300 (> 214 to ≤ 357) | ≤ 200 (≤ 214) |

- **Organ failures** are the cells shaded in Table 2: subscore 3, or for
  the kidney subscore 2 or more.
- **Mechanical ventilation.**
  - Ventilated because of hepatic encephalopathy, not respiratory failure:
    cerebral subscore 3.
  - Ventilated for any other reason: respiratory subscore 3.
- **ACLF grade** follows the paper's CANONIC definition:
  - **Grade 1:** a single kidney failure, or another single organ failure
    with creatinine 1.5–1.9 mg/dL and/or grade 1–2 hepatic encephalopathy.
  - **Grade 2:** two organ failures.
  - **Grade 3:** three or more.
- **CLIF-C ACLF score** = 10 × [0.33 × CLIF-C OF + 0.04 × age + 0.63 ×
  ln(WBC) − 2]. As in the paper, it is trimmed to 0–100.
- **Probability of death** = 1 − exp[−CI(t) × exp(β(t) × CLIF-C ACLF)]:

  | t (days) | CI(t) | β(t) |
  |---|---|---|
  | 28 | 0.0022 | 0.0995 |
  | 90 | 0.0079 | 0.0869 |
  | 180 | 0.0115 | 0.0824 |
  | 365 | 0.0231 | 0.0731 |

**Time origin and transplantation.** Deaths were counted from study
enrolment. The score's inputs were measured at the diagnosis of ACLF, at
enrolment or within 28 days after it. The models treated liver
transplantation as a competing risk, with transplanted patients censored.

**Only ACLF.** For patients without ACLF the service returns the OF score
and grade but no probabilities. It does not include the CLIF-C AD score or
other variants, such as CLIF-C ACLF-lactate.

## Inputs

| Field | Meaning |
|---|---|
| `age`, `wbc` | years; white cell count ×10⁹/L |
| `bilirubin`, `creatinine` | mg/dL (µmol/L with `units = "si"`: ÷ 17.1, ÷ 88.4) |
| `rrt` | renal replacement therapy, yes/no |
| `he_grade` | West Haven grade 0–4 |
| `inr` | INR |
| `map`, `vasopressors` | mean arterial pressure (mm Hg); vasopressors yes/no |
| `pao2` or `spo2`, `fio2_percent` | PaO₂ (mm Hg) or SpO₂ (%), and FiO₂ **as a percentage** (21 on room air) |
| `mechanical_ventilation` | `no`, `he` (for hepatic encephalopathy) or `respiratory` (any other reason) |
| `clif_c_of` | optional: a CLIF-C OF score (6–18) instead of the organ measurements; ACLF is then not checked |

## Outputs

- **Organ assessment:** `organ_subscores`, `organ_failures`,
  `n_organ_failures`, `clif_c_of`, `aclf_grade` and `aclf`.
- **For patients with ACLF:**
  - `clif_c_aclf`: the score, unrounded and trimmed;
  - `mortality`: 28-, 90-, 180- and 365-day probabilities, unrounded;
  - `percent`.
- **`notes`**.

## Validation

Fourteen cases were entered in the EF-CLIF Foundation's calculator
(efclif.com, 2 December 2026; `tests/testthat/calculator_cases.json`). They
cover all grades, the Table 2 boundaries, both reasons for ventilation,
renal replacement, SpO₂ and patients without ACLF.

- **Organ assessment:** every subscore, CLIF-C OF score and ACLF grade
  agrees with the calculator, except for the SpO₂ difference below.
- **Score and probabilities:** the CLIF-C ACLF score and all probabilities
  agree at the calculator's whole-number display.
- **The calculator uses the unrounded score.** In the default case, 22% at
  3 months is reproduced only that way; rounding the score first gives 23%.

**Differences from the calculator** (this package follows the paper):

- **SpO₂/FiO₂ between 214 and 357.** Table 2 gives respiratory subscore 2;
  the calculator gives 1, so its PaO₂ and SpO₂ rules disagree. With the
  calculator's OF score of 12, case B reproduces its figures.
- **Scores above 100.** The calculator shows a score of 103; the paper
  trims it to 100. The probabilities are 100% either way.

**About the calculator.**
- Its "respiratory failure (medical opinion)" question, which is not in the
  paper, was left unanswered.
- Its terms grant no licence to the site's content or code. It was used
  only to check results, and nothing from it is copied here.

## Licence

GPL-3. The formulas are from the published paper. For research use; not a
substitute for clinical judgement.
