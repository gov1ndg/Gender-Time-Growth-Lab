# 02_tidy.R: turn the raw CEPALSTAT JSON responses into tidy tables.
#
# Reads  eclac/data/raw/<latest date>/indicator_<id>_data.json  (never edits them)
# Writes eclac/data/clean/
#   timeuse_long.csv   one row per published value: indicator, country, year, sex,
#                      every other breakdown, value, unit, source and note ids
#   indicators_all_downloaded.csv  every indicator in the raw pull
#   indicators.csv     one row per time-use indicator kept: name, unit, definition, method,
#                      dimensions, countries, years, last update
#   sources.csv        survey behind each source id
#   footnotes.csv      text of every note id
#   raw_folder.txt     which raw pull these tables came from
#
# Every value is ECLAC's own published figure; nothing is recomputed here.

source(file.path("eclac", "R", "00_config.R"))
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(purrr); library(readr) })

raw_dir <- latest_raw_dir()
dir_ok(CLEAN_DIR)
files <- list.files(raw_dir, pattern = "^indicator_\\d+_data\\.json$", full.names = TRUE)
if (!length(files)) stop("No indicator data files in ", raw_dir)

strip_html <- function(x) {
  x <- gsub("<br\\s*/?>", " ", x %||% "", ignore.case = TRUE)
  x <- gsub("<[^>]+>", "", x)
  trimws(gsub("\\s+", " ", x))
}
# "Country__ESTANDAR" -> "country", "Sex__population" -> "sex", "Type of work" -> "type_of_work"
clean_dim_name <- function(x) {
  x <- sub("__.*$", "", x)
  x <- tolower(gsub("[^A-Za-z0-9]+", "_", x))
  x <- sub("^years?$", "year", x)
  x <- sub("^quintil_de_ingreso.*$", "income_quintile", x)
  gsub("^_|_$", "", x)
}

read_indicator <- function(f) {
  j <- fromJSON(f, simplifyVector = TRUE)
  b <- j$body
  if (is.null(b$data) || !NROW(b$data)) return(NULL)
  md   <- b$metadata
  dims <- b$dimensions
  d    <- as_tibble(b$data)

  # Lookup table: dimension id -> clean name; member id -> member label
  dim_names <- setNames(clean_dim_name(dims$name), dims$id)
  members <- map2_dfr(dims$id, dims$members, function(id, m)
    tibble(dim_id = as.character(id), member_id = as.character(m$id), label = m$name)) %>%
    # ECLAC sometimes leaves an English label as "Translation in progress..." for two
    # different members; keep them apart by adding the member id.
    group_by(dim_id) %>%
    mutate(label = ifelse(duplicated(label) | duplicated(label, fromLast = TRUE),
                          paste0(label, " [member ", member_id, "]"), label)) %>%
    ungroup()

  dim_cols <- grep("^dim_\\d+$", names(d), value = TRUE)
  long <- d %>%
    mutate(row = row_number()) %>%
    select(row, all_of(dim_cols)) %>%
    pivot_longer(-row, names_to = "dim_id", values_to = "member_id") %>%
    mutate(dim_id = sub("^dim_", "", dim_id), member_id = as.character(member_id)) %>%
    left_join(members, by = c("dim_id", "member_id")) %>%
    mutate(dim = dim_names[dim_id]) %>%
    select(row, dim, label) %>%
    pivot_wider(names_from = dim, values_from = label)

  out <- d %>%
    mutate(row = row_number()) %>%
    select(row, value, any_of(c("iso3", "source_id", "notes_ids"))) %>%
    left_join(long, by = "row") %>%
    mutate(indicator_id   = md$indicator_id,
           indicator_name = trimws(gsub("\\s+", " ", md$indicator_name)),
           unit           = md$unit,
           value          = suppressWarnings(as.numeric(value)),
           year           = suppressWarnings(as.integer(year)),
           notes_ids      = as.character(notes_ids %||% ""),
           n_notes        = ifelse(is.na(notes_ids) | notes_ids == "", 0L,
                                   lengths(strsplit(notes_ids, ",")))) %>%
    select(-row)
  n_blank <- sum(is.na(out$value))
  out <- filter(out, !is.na(value))   # cells ECLAC publishes empty
  # Regional aggregates (e.g. "Latin America and the Caribbean") carry no ISO3 code; this
  # pipeline is about countries, so they are dropped and counted.
  is_agg <- is.na(out$iso3) | out$iso3 == ""
  n_agg  <- sum(is_agg)
  out <- out[!is_agg, ]
  # Flag values ECLAC marks as resting on too few observations.
  out$few_obs <- grepl(paste0("(^|,)", FEW_OBS_NOTE, "(,|$)"), out$notes_ids)
  # A few cells are published twice (differing only in source or note ids). Keep the first
  # so each breakdown has one value, but only if the copies carry the same value.
  key <- setdiff(names(out), c("value", "source_id", "notes_ids", "n_notes", "few_obs"))
  clash <- out %>% group_by(across(all_of(key))) %>% filter(n_distinct(value) > 1) %>% ungroup()
  if (nrow(clash)) stop("Indicator ", md$indicator_id, ": ", nrow(clash),
                        " duplicated cells carry different values; resolve by hand before going on")
  n_before <- nrow(out)
  out <- distinct(out, across(all_of(key)), .keep_all = TRUE)
  n_dupes <- n_before - nrow(out)

  meta <- tibble(
    indicator_id = md$indicator_id, indicator_name = trimws(gsub("\\s+", " ", md$indicator_name)),
    unit = md$unit, theme = md$theme %||% NA, area = md$area %||% NA,
    definition = strip_html(md$definition), calculation_methodology = strip_html(md$calculation_methodology),
    last_update = md$last_update %||% NA,
    dimensions = paste(setdiff(unname(dim_names), c("country", "year")), collapse = "; "),
    n_values = nrow(out), n_blank_cells_dropped = n_blank, n_duplicate_cells_dropped = n_dupes, n_aggregate_rows_dropped = n_agg, n_few_obs_flagged = sum(out$few_obs), n_countries = n_distinct(out$country), years = paste(range(out$year, na.rm = TRUE), collapse = "-"),
    raw_file = basename(f))
  srcs  <- if (NROW(b$sources))   as_tibble(b$sources)   %>% transmute(source_id = id, source = description, indicator_id = md$indicator_id) else NULL
  notes <- if (NROW(b$footnotes)) as_tibble(b$footnotes) %>% transmute(note_id = id, note = strip_html(description), indicator_id = md$indicator_id) else NULL
  list(data = out, meta = meta, sources = srcs, notes = notes)
}

parts <- map(files, read_indicator) %>% compact()
all_meta <- bind_rows(map(parts, "meta"))
write_csv(all_meta, file.path(CLEAN_DIR, "indicators_all_downloaded.csv"), na = "")
keep  <- grepl(TIME_USE_KEEP, all_meta$indicator_name, ignore.case = TRUE)
parts <- parts[keep]
kept_ids <- sort(unique(all_meta$indicator_id[keep]))
if (!setequal(kept_ids, EXPECTED_TIME_USE_IDS))
  warning("Time-use indicators kept differ from EXPECTED_TIME_USE_IDS in 00_config.R. New: ",
          paste(setdiff(kept_ids, EXPECTED_TIME_USE_IDS), collapse = ", "), "; missing: ",
          paste(setdiff(EXPECTED_TIME_USE_IDS, kept_ids), collapse = ", "))
src_names <- bind_rows(map(parts, "sources")) %>% distinct(source_id, source)
long  <- bind_rows(map(parts, "data")) %>%
  left_join(src_names, by = "source_id", relationship = "many-to-one") %>%
  # survey_id: ECLAC's source id with the corrections in SOURCE_FIX applied. Values untouched.
  left_join(SOURCE_FIX, by = c("country", "year", "source_id" = "wrong_source_id"),
            suffix = c("", "_fixed")) %>%
  mutate(survey_id = coalesce(source_id_fixed, source_id)) %>% select(-source_id_fixed) %>%
  left_join(rename(src_names, survey_id = source_id, survey = source), by = "survey_id",
            relationship = "many-to-one") %>%
  relocate(indicator_id, indicator_name, unit, country, iso3, year, any_of("sex"), value)

# coverage_notes: the note ids on each value that change what it counts (see
# COVERAGE_NOTE_PATTERN), sorted, so rounds can be compared like for like.
all_notes <- distinct(bind_rows(map(parts, "notes")), note_id, note)
cov_ids <- all_notes$note_id[grepl(COVERAGE_NOTE_PATTERN, all_notes$note, ignore.case = TRUE)]
long$coverage_notes <- vapply(strsplit(long$notes_ids, ","), function(n) {
  n <- suppressWarnings(as.integer(n)); paste(sort(intersect(n, cov_ids)), collapse = ",")
}, character(1))

write_csv(long,                                      file.path(CLEAN_DIR, "timeuse_long.csv"), na = "")
write_csv(bind_rows(map(parts, "meta")),             file.path(CLEAN_DIR, "indicators.csv"),   na = "")
write_csv(distinct(bind_rows(map(parts, "sources"))),file.path(CLEAN_DIR, "sources.csv"),      na = "")
write_csv(distinct(bind_rows(map(parts, "notes"))),  file.path(CLEAN_DIR, "footnotes.csv"),    na = "")
writeLines(raw_dir, file.path(CLEAN_DIR, "raw_folder.txt"))

# Labour market indicators (LABOUR_IDS), same treatment, for eclac/analysis/. No survey or
# coverage-note columns: these come from ECLAC's harmonised household surveys, not time use.
all_parts <- map(files, read_indicator) %>% compact()
lab_parts <- all_parts[vapply(all_parts, function(p) p$meta$indicator_id %in% LABOUR_IDS, logical(1))]
labour <- bind_rows(map(lab_parts, "data")) %>%
  relocate(indicator_id, indicator_name, unit, country, iso3, year, any_of("sex"), value)
write_csv(labour, file.path(CLEAN_DIR, "labour_long.csv"), na = "")
message("Labour tables: ", nrow(labour), " values across ", length(lab_parts), " indicators")
message("Tidy tables written from ", raw_dir, ": ", nrow(long), " values across ",
        length(parts), " time-use indicators (of ", nrow(all_meta), " downloaded)")
