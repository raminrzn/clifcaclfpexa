.cl_vars <- c("age", "wbc", "bilirubin", "creatinine", "rrt", "he_grade", "inr", "map",
              "vasopressors", "pao2", "spo2", "fio2_percent", "mechanical_ventilation", "units",
              "clif_c_of")
.cl_alias <- c(white_cell_count = "wbc", white_blood_cell_count = "wbc", wbc_count = "wbc",
               renal_replacement_therapy = "rrt", he = "he_grade", west_haven_grade = "he_grade",
               hepatic_encephalopathy = "he_grade", mean_arterial_pressure = "map",
               fio2 = "fio2_percent", fio = "fio2_percent", ventilation = "mechanical_ventilation",
               mv = "mechanical_ventilation", clif_of = "clif_c_of", of_score = "clif_c_of")

#' CLIF-C ACLF (ModelsCloud entry point)
#' @param ... The input fields as named arguments, or one unnamed list.
#' @param model_input Named list of inputs; see [clif_c_aclf_risk()].
#' @return See [clif_c_aclf_risk()].
#' @export
model_run <- function(..., model_input = NULL) {
  dots <- list(...)
  if (is.null(model_input) && length(dots) == 1L && is.null(names(dots)) && is.list(dots[[1]])) {
    model_input <- dots[[1]]
    dots <- list()
  }
  args <- .cl_normalize(model_input, dots, .cl_vars, .cl_alias)
  if (is.null(args)) stop("No input supplied.", call. = FALSE)
  do.call(clif_c_aclf_risk, args)
}

#' Example inputs
#' @param n Optional number of rows.
#' @param ... Ignored.
#' @export
get_sample_input <- function(n = NULL, ...) {
  rows <- list(get_default_input(),
               list(age = 45, wbc = 20, bilirubin = 8, creatinine = 3.6, rrt = "no", he_grade = 2,
                    inr = 2.6, map = 60, vasopressors = "yes", pao2 = 150, fio2_percent = 60,
                    mechanical_ventilation = "no"))
  if (!is.null(n)) rows <- utils::head(rows, n)
  rows
}

#' Default input: ACLF grade 1 with kidney failure
#' @param ... Ignored.
#' @export
get_default_input <- function(...) {
  list(age = 55, wbc = 10, bilirubin = 3, creatinine = 2.5, rrt = "no", he_grade = 0, inr = 1.5,
       map = 75, vasopressors = "no", pao2 = 90, fio2_percent = 21, mechanical_ventilation = "no")
}
