# 01_download.R: pull ECLAC's published time-use indicators from the CEPALSTAT API.
#
# What it does
#   1. Downloads CEPALSTAT's thematic tree (every area and indicator).
#   2. Finds the time-use indicators: everything under an area whose name says
#      "paid and unpaid work" or "time use", plus any indicator whose name matches
#      TIME_USE_PATTERN, plus CORE_INDICATORS.
#   3. For each, saves the API's full data response (data, dimensions, footnotes,
#      sources) and its metadata response, byte for byte, as JSON.
#   4. Writes an inventory of what was found and a manifest (URL, time, size, SHA-256).
#
# Output: eclac/data/raw/<today>/ . Files in that folder are never edited by later steps.
# Needs: R >= 4.1 and jsonlite. Uses base R's libcurl downloader, nothing else.

source(file.path("eclac", "R", "00_config.R"))

run_date <- format(Sys.Date(), "%Y-%m-%d")
out      <- dir_ok(RAW_DIR, run_date)
log_file <- file.path(out, "download_log.txt")
logf <- function(...) {
  msg <- paste0(format(Sys.time(), "%H:%M:%S"), "  ", ...)
  cat(msg, "\n"); cat(msg, "\n", file = log_file, append = TRUE)
}

manifest <- data.frame(file = character(), url = character(), retrieved_utc = character(),
                       bytes = numeric(), sha256 = character(), ok = logical())

fetch <- function(url, dest, tries = 4) {
  for (i in seq_len(tries)) {
    ok <- tryCatch({
      download.file(url, dest, mode = "wb", quiet = TRUE, method = "libcurl")
      file.exists(dest) && file.size(dest) > 0
    }, error = function(e) { logf("  try ", i, " failed: ", conditionMessage(e)); FALSE })
    if (ok) break
    Sys.sleep(2^i)
  }
  sha <- if (ok) sha256_file(dest) else NA_character_
  manifest[nrow(manifest) + 1, ] <<- list(basename(dest), url,
    format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    if (ok) file.size(dest) else NA, sha, ok)
  ok
}

# SHA-256 of a file: sha256sum on Linux, shasum on macOS, certutil on Windows.
sha256_file <- function(f) {
  cmd <- if (nzchar(Sys.which("sha256sum"))) list("sha256sum", shQuote(f))
         else if (nzchar(Sys.which("shasum"))) list("shasum", c("-a", "256", shQuote(f)))
         else if (.Platform$OS.type == "windows") list("certutil", c("-hashfile", shQuote(f), "SHA256"))
         else return(NA_character_)
  o <- tryCatch(system2(cmd[[1]], cmd[[2]], stdout = TRUE), error = function(e) character())
  if (!length(o) || is.na(o[1])) return(NA_character_)
  if (cmd[[1]] == "certutil") tolower(gsub(" ", "", o[2])) else sub("\\s.*$", "", o[1])
}

logf("Run started; writing to ", out)

# 1. Thematic tree --------------------------------------------------------------
tree_file <- file.path(out, "thematic_tree.json")
fetch(paste0(API_BASE, "/thematic-tree?lang=en&format=json"), tree_file)

# Walk any nested JSON and return one row per node that has a name, with its path.
walk_tree <- function(x, path = character()) {
  rows <- list()
  if (is.list(x)) {
    nm <- x[["name"]] %||% x[["area_name"]] %||% x[["indicator_name"]]
    id <- x[["indicator_id"]] %||% x[["id"]] %||% x[["area_id"]]
    here <- path
    if (!is.null(nm) && length(nm) == 1) {
      here <- c(path, as.character(nm))
      is_ind <- !is.null(x[["indicator_id"]]) ||
                identical(tolower(as.character(x[["type"]] %||% "")), "indicator") ||
                (is.null(x[["children"]]) && is.null(x[["areas"]]) && is.null(x[["indicators"]]))
      rows[[length(rows) + 1]] <- data.frame(
        id = as.character(id %||% NA), name = as.character(nm),
        is_indicator = is_ind, path = paste(here, collapse = " / "))
    }
    for (child in x) if (is.list(child)) rows <- c(rows, list(walk_tree(child, here)))
  }
  do.call(rbind, rows)
}

ids <- CORE_INDICATORS
if (file.exists(tree_file) && file.size(tree_file) > 0) {
  tree  <- fromJSON(tree_file, simplifyVector = FALSE)
  nodes <- walk_tree(tree)
  nodes <- unique(nodes)
  write.csv(nodes, file.path(out, "thematic_tree_flat.csv"), row.names = FALSE)
  in_area  <- grepl("paid and unpaid work|time use|uso del tiempo", nodes$path, ignore.case = TRUE)
  by_name  <- grepl(TIME_USE_PATTERN, nodes$name, ignore.case = TRUE)
  hits     <- nodes[nodes$is_indicator & (in_area | by_name) & !is.na(nodes$id), ]
  ids <- unique(c(CORE_INDICATORS, suppressWarnings(as.integer(hits$id))))
  ids <- ids[!is.na(ids)]
  logf("Thematic tree: ", nrow(nodes), " nodes; ", nrow(hits), " time-use matches")
} else {
  logf("Thematic tree not downloaded; using CORE_INDICATORS only")
}

# 2. Indicator data and metadata ----------------------------------------------
inventory <- list()
for (id in ids) {
  logf("Indicator ", id)
  f_data <- file.path(out, sprintf("indicator_%d_data.json", id))
  f_meta <- file.path(out, sprintf("indicator_%d_metadata.json", id))
  ok_d <- fetch(sprintf("%s/indicator/%d/data?lang=en&format=json&in=1&path=0", API_BASE, id), f_data)
  ok_m <- fetch(sprintf("%s/indicator/%d/metadata?lang=en&format=json", API_BASE, id), f_meta)
  name <- NA_character_; n_rows <- NA_integer_; dims <- NA_character_
  if (ok_d) {
    j <- tryCatch(fromJSON(f_data, simplifyVector = TRUE), error = function(e) NULL)
    if (!is.null(j)) {
      name   <- j$body$metadata$indicator_name %||% NA_character_
      n_rows <- NROW(j$body$data)
      dims   <- paste(j$body$dimensions$name, collapse = "; ")
    }
  }
  inventory[[length(inventory) + 1]] <- data.frame(indicator_id = id, indicator_name = name,
    n_records = n_rows, dimensions = dims, data_ok = ok_d, metadata_ok = ok_m)
  Sys.sleep(0.5)  # be polite to the API
}
inventory <- do.call(rbind, inventory)
write.csv(inventory, file.path(out, "inventory.csv"), row.names = FALSE)
write.csv(manifest,  file.path(out, "manifest.csv"),  row.names = FALSE)
logf("Done: ", sum(inventory$data_ok), " of ", nrow(inventory), " indicators downloaded")
