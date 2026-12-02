cal <- jsonlite::fromJSON(test_path("calculator_cases.json"), simplifyVector = FALSE)$cases
run <- function(k) do.call(clif_c_aclf_risk, k$input)

test_that("organ subscores, CLIF-C OF and ACLF grade match the EF-CLIF calculator", {
  for (k in cal) {
    r <- run(k)
    exp_sub <- unlist(k$subscores)
    if (k$id == "B") exp_sub[6] <- 2  # Table 2: SpO2/FiO2 > 214 and <= 357 is subscore 2
    expect_equal(unname(unlist(r$organ_subscores)), exp_sub, label = paste("case", k$id))
    expect_equal(r$clif_c_of, k$clif_c_of + if (k$id == "B") 1 else 0, label = paste("case", k$id))
    expect_equal(r$aclf_grade, k$grade, label = paste("case", k$id))
  }
})

test_that("score and probabilities match the calculator at its whole-number display", {
  for (k in cal) {
    if (k$grade == 0 || k$id == "B") next
    r <- run(k)
    expect_equal(round(r$clif_c_aclf), min(k$clif_c_aclf, 100), label = paste("case", k$id))
    expect_equal(unname(round(100 * unlist(r$mortality))), unlist(k$percent), label = paste("case", k$id))
  }
  # Case B with the calculator's CLIF-C OF of 12 (its SpO2 rule) gives its figures.
  b <- cal[[which(vapply(cal, `[[`, "", "id") == "B")]]
  rb <- clif_c_aclf_risk(age = 60, wbc = 15, clif_c_of = 12)
  expect_equal(round(rb$clif_c_aclf), 61)
  expect_equal(unname(round(100 * unlist(rb$mortality))), unlist(b$percent))
})

test_that("patients without ACLF get no probabilities", {
  for (k in cal) {
    if (k$grade != 0) next
    r <- run(k)
    expect_false(r$aclf)
    expect_null(r$mortality)
    expect_length(r$notes, 1)
  }
})

test_that("the published formula is applied without rounding the score", {
  r <- model_run(get_default_input())
  sc <- 10 * (0.33 * 7 + 0.04 * 55 + 0.63 * log(10) - 2)
  expect_equal(r$clif_c_aclf, sc)
  expect_equal(r$mortality$day90, 1 - exp(-0.0079 * exp(0.0869 * sc)))
  # The calculator shows 22% at 3 months; rounding the score to 40 first would give 23%.
  expect_equal(round(100 * r$mortality$day90), 22)
  h <- run(cal[[which(vapply(cal, `[[`, "", "id") == "H")]])
  expect_equal(h$clif_c_aclf, 100)
  expect_length(h$notes, 1)
})

test_that("boundaries follow Table 2", {
  base <- get_default_input()
  sub <- function(...) unlist(do.call(clif_c_aclf_risk, modifyList(base, list(...)))$organ_subscores)
  expect_equal(sub(bilirubin = 5.99)[["liver"]], 1); expect_equal(sub(bilirubin = 6)[["liver"]], 2)
  expect_equal(sub(bilirubin = 12)[["liver"]], 3)
  expect_equal(sub(creatinine = 1.99)[["kidney"]], 1); expect_equal(sub(creatinine = 3.5)[["kidney"]], 3)
  expect_equal(sub(inr = 2)[["coagulation"]], 2); expect_equal(sub(inr = 2.5)[["coagulation"]], 3)
  expect_equal(sub(map = 69.9)[["circulation"]], 2); expect_equal(sub(map = 70)[["circulation"]], 1)
  expect_equal(sub(pao2 = 63, fio2_percent = 21)[["respiration"]], 2)   # ratio exactly 300
  expect_equal(sub(pao2 = 42, fio2_percent = 21)[["respiration"]], 3)   # 200
  expect_equal(clif_c_aclf_risk(age = 55, wbc = 10, bilirubin = 3, creatinine = 1, he_grade = 0, inr = 1,
                                map = 80, spo2 = 75, fio2_percent = 21)$organ_subscores$respiration, 1)  # 357.1
  expect_equal(clif_c_aclf_risk(age = 55, wbc = 10, bilirubin = 3, creatinine = 1, he_grade = 0, inr = 1,
                                map = 80, spo2 = 90, fio2_percent = 40)$organ_subscores$respiration, 2)
  expect_equal(clif_c_aclf_risk(age = 55, wbc = 10, bilirubin = 3, creatinine = 1, he_grade = 0, inr = 1,
                                map = 80, spo2 = 85, fio2_percent = 40)$organ_subscores$respiration, 3)
})

test_that("SI units and validation", {
  r1 <- model_run(get_default_input())
  si <- modifyList(get_default_input(), list(bilirubin = 3 * 17.1, creatinine = 2.5 * 88.4, units = "si"))
  expect_equal(model_run(si)$mortality, r1$mortality)
  expect_error(do.call(clif_c_aclf_risk, modifyList(get_default_input(), list(he_grade = 5))), "he_grade")
  b <- get_default_input(); b$pao2 <- NULL
  expect_error(do.call(clif_c_aclf_risk, b), "pao2")
  expect_error(clif_c_aclf_risk(age = 50, wbc = 10, clif_c_of = 5), "clif_c_of")
  expect_length(clif_c_aclf_risk(age = 50, wbc = 10, clif_c_of = 10)$notes, 1)
})

test_that("gateway returns full precision", {
  r <- model_run(get_default_input())
  g <- jsonlite::fromJSON(do.call(gateway, get_default_input()))
  expect_equal(g$mortality$day365, r$mortality$day365, tolerance = 1e-14)
  expect_error(gateway(), "No input")
})
