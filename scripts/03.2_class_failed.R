library(stringr)

# 0. Paths
ref_csv     <- "~/Documents/FSR/Conférances/Hanta, Ebola & TB/MagribTB_Resistence2026/data_raw/samples_metadata.csv"
results_dir <- file.path("/media/ahmedamine/DataUse/MagribTB_Data/tb_profiler_results/results")
qrnt_dir <- "/media/ahmedamine/DataUse/MagribTB_Data/fastq_quarantine"
out_csv     <- "/media/ahmedamine/DataUse/MagribTB_Data/failed_profiler_samples.csv"


# 1. Read the reference CSV
ref <- read.csv(ref_csv, stringsAsFactors = FALSE)
cat("\nReference columns:", paste(names(ref), collapse = ", "), "\n")
stopifnot(all(c("sra_accession", "country", "collection_year", "notes") %in% names(ref)))

# 2. Put sample names in a vector
## Get all samples
all_samples <- ref$sra_accession
cat("All samples: ", length(all_samples), "\n")

## Get succeeded samples
succeeded_samples <- str_remove(basename(list.files(results_dir, pattern = "\\.results\\.csv$")), ".results.csv")
cat("Succeeded samples:", length(succeeded_samples), "\n")

## Get quarantined samples
txt_files <- list.files(qrnt_dir, pattern = "\\.txt$", full.names = TRUE, recursive = TRUE)
cat("Found", length(txt_files), "txt file(s):\n")
print(basename(txt_files))

read_samples <- function(f) {
  x <- readLines(f, warn = FALSE)
  x <- trimws(x)
  x[nzchar(x)]                       # drop empty lines
}
qrnt_samples <- trimws(unlist(lapply(txt_files, read_samples), use.names = FALSE))
cat("Quarantined samples:", length(qrnt_samples), "\n")

## Get failed samples
exclued <- c(succeeded_samples, qrnt_samples)
cat("To exclued:", length(exclued), "\n")

failed_samples <- setdiff(all_samples, exclued)
cat("Samples tb-profiler failed to process:", length(failed_samples), "\n")
if (anyDuplicated(failed_samples))
  cat("⚠️ Duplicated sample names:", sum(duplicated(failed_samples)), "\n")

# 3. Match sample -> reference by sra_accession
idx <- match(failed_samples, ref$sra_accession)

n_unmatched <- sum(is.na(idx))
cat("\nMatched  :", sum(!is.na(idx)), "/", length(failed_samples), "\n")
if (n_unmatched > 0) {
  cat("Unmatched (no sra_accession match):\n")
  print(head(failed_samples[is.na(idx)], 20))
}

# 4. Build the output table
out <- data.frame(
  sample  = failed_samples,
  country = ref$country[idx],
  year    = ref$collection_year[idx],
  notes   = ref$notes[idx],
  stringsAsFactors = FALSE
)

# 5. Write CSV
write.csv(out, out_csv, row.names = FALSE, na = "")
cat("\nWrote:", out_csv, "\n")

# 6. Quick summary
cat("\n=== Samples per country ===\n")
print(sort(table(out$country, useNA = "ifany"), decreasing = TRUE))

cat("\n=== Samples per year ===\n")
print(sort(table(out$year, useNA = "ifany"), decreasing = TRUE))