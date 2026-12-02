# Jalan R, Saliba F, Pavesi M, et al. Development and validation of a
# prognostic score to predict mortality in patients with acute-on-chronic
# liver failure. J Hepatol. 2014;61(5):1038-1047. doi:10.1016/j.jhep.2014.06.012
# Page 1041: Table 2 (CLIF-C organ failure score), the CLIF-C ACLF score and
# the probability of death with CI(t) and beta(t) at 28, 90, 180 and 365 days.
.cl_hazard <- list(day28 = c(ci = 0.0022, beta = 0.0995), day90 = c(ci = 0.0079, beta = 0.0869),
                   day180 = c(ci = 0.0115, beta = 0.0824), day365 = c(ci = 0.0231, beta = 0.0731))

#' CLIF-C ACLF: mortality in acute-on-chronic liver failure (Jalan 2014)
#'
#' The CLIF-C organ failure (OF) score, the ACLF grade, and for patients with
#' ACLF the CLIF-C ACLF score and the probability of death within 28, 90,
#' 180 and 365 days, as in Jalan et al., J Hepatol 2014 (page 1041).
#'
#' * CLIF-C ACLF = 10 x (0.33 x CLIF-C OF + 0.04 x age + 0.63 x ln(WBC) - 2),
#'   trimmed to 0-100.
#' * P(death by t) = 1 - exp(-CI(t) x exp(beta(t) x CLIF-C ACLF)).
#'
#' The CLIF-C OF score is the sum of six organ subscores (1-3; Table 2 of the
#' paper). ACLF grade follows the CANONIC definition described in the paper:
#' grade 1 is a single kidney failure, or another single organ failure with
#' creatinine 1.5-1.9 mg/dL and/or grade 1-2 hepatic encephalopathy; grade
#' 2 is two organ failures and grade 3 three or more. The CLIF-C ACLF model
#' applies only to patients with ACLF; for others no probabilities are
#' returned (the CLIF-C AD score is not included).
#'
#' Instead of the organ measurements, a CLIF-C OF score can be given with
#' `clif_c_of`; ACLF is then not checked.
#'
#' @param age Age, years.
#' @param wbc White blood cell count, x10^9 cells/L.
#' @param bilirubin Serum bilirubin: mg/dL, or umol/L with `units = "si"`.
#' @param creatinine Serum creatinine: mg/dL, or umol/L with `units = "si"`.
#' @param rrt Renal replacement therapy: yes/no.
#' @param he_grade West Haven grade of hepatic encephalopathy, 0-4.
#' @param inr International normalised ratio.
#' @param map Mean arterial pressure, mm Hg (not needed with vasopressors).
#' @param vasopressors Use of vasopressors (dopamine, dobutamine,
#'   terlipressin, epinephrine or norepinephrine): yes/no.
#' @param pao2 Arterial PaO2, mm Hg. Give `pao2` or `spo2`.
#' @param spo2 Pulse-oximetric SpO2, %.
#' @param fio2_percent Fraction of inspired oxygen as a percentage, 21-100
#'   (room air 21).
#' @param mechanical_ventilation "no", "he" (ventilated because of hepatic
#'   encephalopathy, not respiratory failure: cerebral subscore 3) or
#'   "respiratory" (ventilated for any other reason: respiratory subscore 3).
#' @param units "conventional" (default) or "si" (bilirubin / 17.1,
#'   creatinine / 88.4).
#' @param clif_c_of Optional CLIF-C OF score (6-18), instead of the organ
#'   measurements.
#' @return A list with `organ_subscores`, `organ_failures`,
#'   `n_organ_failures`, `clif_c_of`, `aclf_grade` (0-3) and `aclf`, and for
#'   patients with ACLF `clif_c_aclf` (unrounded, trimmed 0-100),
#'   `mortality` (probabilities at 28, 90, 180 and 365 days, unrounded) and
#'   `percent` (1 decimal); plus `notes`.
#' @export
clif_c_aclf_risk <- function(age, wbc, bilirubin = NULL, creatinine = NULL, rrt = "no",
                             he_grade = NULL, inr = NULL, map = NULL, vasopressors = "no",
                             pao2 = NULL, spo2 = NULL, fio2_percent = NULL,
                             mechanical_ventilation = "no", units = "conventional",
                             clif_c_of = NULL) {
  age <- .cl_num(age, "age", 18, 110)
  wbc <- .cl_num(wbc, "wbc", 0.01, 500)
  notes <- character(0)

  if (!is.null(clif_c_of)) {
    of <- .cl_num(clif_c_of, "clif_c_of", 6, 18)
    if (of != round(of)) stop("`clif_c_of` must be a whole number from 6 to 18.", call. = FALSE)
    out <- list(organ_subscores = NULL, organ_failures = NULL, n_organ_failures = NULL,
                clif_c_of = of, aclf_grade = NA_integer_, aclf = NA)
    notes <- c(notes, "CLIF-C OF score given directly: ACLF was not checked. CLIF-C ACLF applies only to patients with ACLF.")
    has_aclf <- TRUE
  } else {
    units <- .cl_choice(units, "units", c(conventional = "conventional", us = "conventional",
                                          si = "si"))
    bil <- .cl_need(bilirubin, "bilirubin"); cre <- .cl_need(creatinine, "creatinine")
    if (units == "si") {
      bil <- .cl_num(bil, "bilirubin", 1, 2000) / 17.1
      cre <- .cl_num(cre, "creatinine", 5, 3000) / 88.4
    } else {
      bil <- .cl_num(bil, "bilirubin", 0.05, 120)
      cre <- .cl_num(cre, "creatinine", 0.05, 35)
    }
    rrt <- .cl_yesno(rrt, "rrt")
    he <- .cl_num(.cl_need(he_grade, "he_grade"), "he_grade", 0, 4)
    if (!he %in% 0:4) stop("`he_grade` must be 0, 1, 2, 3 or 4.", call. = FALSE)
    inr <- .cl_num(.cl_need(inr, "inr"), "inr", 0.5, 15)
    vaso <- .cl_yesno(vasopressors, "vasopressors")
    mv <- .cl_choice(mechanical_ventilation, "mechanical_ventilation",
                     c(no = "no", none = "no", `0` = "no", he = "he", brain = "he",
                       encephalopathy = "he", respiratory = "respiratory", other = "respiratory",
                       yes = "respiratory"))

    liver <- if (bil < 6) 1 else if (bil < 12) 2 else 3
    kidney <- if (rrt == 1 || cre >= 3.5) 3 else if (cre >= 2) 2 else 1
    brain <- if (he >= 3 || mv == "he") 3 else if (he >= 1) 2 else 1
    coag <- if (inr < 2) 1 else if (inr < 2.5) 2 else 3
    if (vaso == 1) {
      circ <- 3
    } else {
      mp <- .cl_num(.cl_need(map, "map (or vasopressors = yes)"), "map", 10, 250)
      circ <- if (mp >= 70) 1 else 2
    }
    if (mv == "respiratory") {
      resp <- 3
      ratio <- NA_real_
    } else {
      fio <- .cl_num(.cl_need(fio2_percent, "fio2_percent"), "fio2_percent", 21, 100)
      if (!is.null(pao2) && !is.null(spo2)) stop("Give `pao2` or `spo2`, not both.", call. = FALSE)
      if (!is.null(pao2)) {
        ratio <- .cl_num(pao2, "pao2", 10, 800) / (fio / 100)
        resp <- if (ratio > 300) 1 else if (ratio > 200) 2 else 3
      } else if (!is.null(spo2)) {
        ratio <- .cl_num(spo2, "spo2", 30, 100) / (fio / 100)
        resp <- if (ratio > 357) 1 else if (ratio > 214) 2 else 3
      } else {
        stop("Give `pao2` or `spo2` (with `fio2_percent`), or mechanical_ventilation = \"respiratory\".",
             call. = FALSE)
      }
    }
    subs <- c(liver = liver, kidney = kidney, brain = brain, coagulation = coag,
              circulation = circ, respiration = resp)
    fail <- c(liver = liver == 3, kidney = kidney >= 2, brain = brain == 3,
              coagulation = coag == 3, circulation = circ == 3, respiration = resp == 3)
    n <- sum(fail)
    grade <- if (n >= 3) 3L else if (n == 2) 2L else if (n == 1) {
      if (fail[["kidney"]] || (cre >= 1.5 && cre < 2) || he %in% 1:2) 1L else 0L
    } else 0L
    of <- sum(subs)
    has_aclf <- grade >= 1
    out <- list(organ_subscores = as.list(subs), organ_failures = as.list(fail),
                n_organ_failures = n, clif_c_of = of, aclf_grade = grade, aclf = has_aclf,
                inputs_conventional = list(bilirubin = bil, creatinine = cre,
                                           oxygenation_ratio = ratio))
    if (!has_aclf) {
      notes <- c(notes, paste("No ACLF by the CANONIC criteria, so the CLIF-C ACLF model does not",
                              "apply and no probabilities are returned (CLIF-C AD is not included)."))
    }
  }

  if (has_aclf) {
    raw <- 10 * (0.33 * of + 0.04 * age + 0.63 * log(wbc) - 2)
    sc <- min(max(raw, 0), 100)
    if (sc != raw) notes <- c(notes, sprintf("Score %.1f trimmed to %g, as in the paper.", raw, sc))
    p <- vapply(.cl_hazard, function(h) 1 - exp(-h[["ci"]] * exp(h[["beta"]] * sc)), numeric(1))
    out$clif_c_aclf <- sc
    out$mortality <- as.list(p)
    out$percent <- as.list(round(100 * p, 1))
  }
  out$notes <- notes
  out
}

.cl_need <- function(x, field) {
  if (is.null(x)) stop("`", field, "` is required.", call. = FALSE)
  x
}

.cl_num <- function(x, field, lo, hi) {
  if (is.character(x)) x <- suppressWarnings(as.numeric(x))
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < lo || x > hi) {
    stop("`", field, "` must be a number from ", lo, " to ", hi, ".", call. = FALSE)
  }
  as.numeric(x)
}

.cl_choice <- function(x, field, map) {
  key <- gsub("[^a-z0-9]", "", tolower(as.character(x)))
  if (length(key) != 1L || !key %in% names(map)) {
    stop("Unrecognised `", field, "`: \"", paste(x, collapse = ","), "\".", call. = FALSE)
  }
  map[[key]]
}

.cl_yesno <- function(x, field) {
  if (is.logical(x) && length(x) == 1L && !is.na(x)) return(as.numeric(x))
  if (is.numeric(x)) {
    if (length(x) != 1L || is.na(x) || !x %in% c(0, 1)) {
      stop("`", field, "` must be yes/no (or 1/0).", call. = FALSE)
    }
    return(as.numeric(x))
  }
  .cl_choice(x, field, c(yes = 1, y = 1, true = 1, `1` = 1, no = 0, n = 0, false = 0, `0` = 0))
}
