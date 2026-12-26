test_that("keypress_supported returns FALSE when has_keypress_support errors", {
  testthat::local_mocked_bindings(
    has_keypress_support = function() cli::cli_abort("no support"),
    .package = "keypress"
  )
  expect_false(climenu:::keypress_supported())
})

test_that("keypress_supported returns FALSE when has_keypress_support is FALSE", {
  testthat::local_mocked_bindings(
    has_keypress_support = function() FALSE,
    .package = "keypress"
  )
  expect_false(climenu:::keypress_supported())
})

test_that("keypress_supported returns TRUE when has_keypress_support is TRUE", {
  testthat::local_mocked_bindings(
    has_keypress_support = function() TRUE,
    .package = "keypress"
  )
  expect_true(climenu:::keypress_supported())
})

test_that("ansi_supported reflects cli color detection", {
  testthat::local_mocked_bindings(
    num_ansi_colors = function(...) 1L,
    .package = "cli"
  )
  expect_false(climenu:::ansi_supported())

  testthat::local_mocked_bindings(
    num_ansi_colors = function(...) 256L,
    .package = "cli"
  )
  expect_true(climenu:::ansi_supported())
})

test_that("get_keypress maps keypress return values to menu actions", {
  get_mapped_key <- function(raw) {
    testthat::with_mocked_bindings(
      climenu:::get_keypress(),
      keypress = function(...) raw,
      .package = "keypress"
    )
  }

  # keypress::keypress() returns special keys as named strings
  expect_equal(get_mapped_key("escape"), "esc")
  expect_equal(get_mapped_key("enter"), "enter")
  expect_equal(get_mapped_key("up"), "up")
  expect_equal(get_mapped_key("down"), "down")
  # Regular keys come back as the character itself
  expect_equal(get_mapped_key(" "), "space")
  expect_equal(get_mapped_key("k"), "up")
  expect_equal(get_mapped_key("j"), "down")
  expect_equal(get_mapped_key("q"), "esc")
  expect_equal(get_mapped_key("Q"), "esc")
  expect_equal(get_mapped_key("x"), "x")
})

test_that("select_fallback returns chosen value for valid number", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "2")
  choices <- c("a", "b", "c")
  expect_message(
    result <- climenu:::select_fallback(choices, choices, "Pick:", 1L, return_index = FALSE),
    "Selected"
  )
  expect_equal(result, "b")
})

test_that("select_fallback returns index when return_index = TRUE", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "3")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::select_fallback(choices, choices, "Pick:", 1L, return_index = TRUE)
  )
  expect_equal(result, 3L)
})

test_that("select_fallback uses default on empty input", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::select_fallback(choices, choices, "Pick:", 2L, return_index = FALSE)
  )
  expect_equal(result, "b")
})

test_that("select_fallback returns NULL on 'q'", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "q")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::select_fallback(choices, choices, "Pick:", 1L, return_index = FALSE)
  )
  expect_null(result)
})

test_that("select_fallback retries once on invalid input then gives up", {
  inputs <- c("zzz", "xxx")
  i <- 0L
  testthat::local_mocked_bindings(read_line = function(prompt = "") {
    i <<- i + 1L
    inputs[i]
  })
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::select_fallback(choices, choices, "Pick:", 1L, return_index = FALSE)
  )
  expect_null(result)
  expect_equal(i, 2L)
})

test_that("select_fallback accepts valid number after an invalid retry", {
  inputs <- c("99", "2")
  i <- 0L
  testthat::local_mocked_bindings(read_line = function(prompt = "") {
    i <<- i + 1L
    inputs[i]
  })
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::select_fallback(choices, choices, "Pick:", 1L, return_index = FALSE)
  )
  expect_equal(result, "b")
})

test_that("checkbox_fallback toggles items via comma list", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "1,3")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", integer(0), return_index = FALSE, allow_select_all = FALSE)
  )
  expect_equal(result, c("a", "c"))
})

test_that("checkbox_fallback returns indices when return_index = TRUE", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "2,3")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", integer(0), return_index = TRUE, allow_select_all = FALSE)
  )
  expect_equal(result, c(2L, 3L))
})

test_that("checkbox_fallback empty input confirms pre-selected state", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", c(1L, 2L), return_index = FALSE, allow_select_all = FALSE)
  )
  expect_equal(result, c("a", "b"))
})

test_that("checkbox_fallback toggles off already-selected items", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "2")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", c(1L, 2L), return_index = FALSE, allow_select_all = FALSE)
  )
  expect_equal(result, "a")
})

test_that("checkbox_fallback 'a' toggles all when allow_select_all = TRUE", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "a")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", integer(0), return_index = FALSE, allow_select_all = TRUE)
  )
  expect_equal(result, c("a", "b", "c"))
})

test_that("checkbox_fallback 'a' deselects all when everything is selected", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "a")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", 1:3, return_index = FALSE, allow_select_all = TRUE)
  )
  expect_equal(result, character(0))
})

test_that("checkbox_fallback returns NULL on 'q'", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "q")
  choices <- c("a", "b", "c")
  result <- suppressMessages(
    climenu:::checkbox_fallback(choices, choices, "Pick:", integer(0), return_index = FALSE, allow_select_all = FALSE)
  )
  expect_null(result)
})

test_that("checkbox_fallback warns on out-of-range indices and ignores them", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "1,99")
  choices <- c("a", "b", "c")
  expect_message(
    result <- climenu:::checkbox_fallback(
      choices, choices, "Pick:", integer(0),
      return_index = FALSE, allow_select_all = FALSE
    ),
    "out-of-range"
  )
  expect_equal(result, "a")
})

test_that("checkbox_fallback warns on non-numeric tokens and ignores them", {
  testthat::local_mocked_bindings(read_line = function(prompt = "") "1,foo")
  choices <- c("a", "b", "c")
  expect_message(
    result <- climenu:::checkbox_fallback(
      choices, choices, "Pick:", integer(0),
      return_index = FALSE, allow_select_all = FALSE
    ),
    "non-numeric"
  )
  expect_equal(result, "a")
})

test_that("select and checkbox respect rlang::local_interactive()", {
  choices <- c("a", "b", "c")

  testthat::local_mocked_bindings(
    keypress_supported = function() FALSE,
    read_line = function(prompt = "") "2"
  )

  rlang::with_interactive(
    {
      suppressMessages(capture.output(
        res_select <- climenu::select(choices)
      ))
      expect_equal(res_select, "b")
    },
    value = TRUE
  )

  testthat::local_mocked_bindings(
    keypress_supported = function() FALSE,
    read_line = function(prompt = "") "1,3"
  )

  rlang::with_interactive(
    {
      suppressMessages(capture.output(
        res_checkbox <- climenu::checkbox(choices)
      ))
      expect_equal(res_checkbox, c("a", "c"))
    },
    value = TRUE
  )

  rlang::local_interactive(FALSE)
  expect_warning(
    res_non_int <- climenu::select(choices),
    "Not running in interactive mode"
  )
  expect_equal(res_non_int, "a")
  expect_warning(
    res_cb_non_int <- climenu::checkbox(choices),
    "Not running in interactive mode"
  )
  expect_equal(res_cb_non_int, character(0))
})
