# 0. Paths
dir_samples <- "/media/ahmedamine/DataUse/MagribTB_Data/fastq_quarantine"
ref_csv     <- "~/Documents/FSR/Conférances/Hanta, Ebola & TB/MagribTB_Resistence2026/data_raw/samples_metadata.csv"
out_csv     <- "/media/ahmedamine/DataUse/MagribTB_Data/quarantine_samples.csv"

# 1. Read the 2 txt files -> one vector of sample names
txt_files <- list.files(dir_samples, pattern = "\\.txt$", full.names = TRUE)
cat("Found", length(txt_files), "txt file(s):\n")
print(basename(txt_files))

read_samples <- function(f) {
  x <- readLines(f, warn = FALSE)
  x <- trimws(x)
  x[nzchar(x)]                       # drop empty lines
}

samples <- unlist(lapply(txt_files, read_samples), use.names = FALSE)
samples <- trimws(samples)

cat("\nTotal sample lines read:", length(samples), "\n")
cat("Unique sample names:", length(unique(samples)), "\n")
if (anyDuplicated(samples))
  cat("⚠️ Duplicated sample names:", sum(duplicated(samples)), "\n")


# 2. Read the reference CSV
meta <- read.csv(ref_csv, stringsAsFactors = FALSE, check.names = FALSE)
cat("\nReference columns:", paste(names(meta), collapse = ", "), "\n")
stopifnot(all(c("sra_accession", "country", "collection_year", "notes") %in% names(meta)))


# 3. Match sample -> reference by sra_accession
idx <- match(samples, meta$sra_accession)

n_unmatched <- sum(is.na(idx))
cat("\nMatched  :", sum(!is.na(idx)), "/", length(samples), "\n")
if (n_unmatched > 0) {
  cat("Unmatched (no sra_accession match):\n")
  print(head(samples[is.na(idx)], 20))
}


# 4. Build the output table
out <- data.frame(
  sample  = samples,
  country = meta$country[idx],
  year    = meta$collection_year[idx],
  notes   = meta$notes[idx],
  stringsAsFactors = FALSE
)

# 5. Write CSV
write.csv(out, out_csv, row.names = FALSE, na = "")
cat("\nWrote:", out_csv, "\n")

out_unique <- unique(out)

# 6. Quick summary
cat("\n=== Samples per country ===\n")
print(sort(table(out_unique$country, useNA = "ifany"), decreasing = TRUE))

cat("\n=== Samples per year ===\n")
print(sort(table(out_unique$year, useNA = "ifany"), decreasing = TRUE))