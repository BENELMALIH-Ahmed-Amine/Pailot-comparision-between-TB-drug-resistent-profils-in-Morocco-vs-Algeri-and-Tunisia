library(here)
library(dplyr)

# 1- Set paths
data_dir       <- "/media/.../DataUse/MagribTB_Data/fastq_files"
out_dir        <- "/media/.../DataUse/MagribTB_Data/qc"
quarantine_dir <- "/media/.../DataUse/MagribTB_Data/fastq_quarantine"
error_samples <- "/media/.../DataUse/MagribTB_Data/fastq_quarantine/error_samples"
low_QC_samples <- "/media/.../DataUse/MagribTB_Data/fastq_quarantine/low_QC_samples"


# 2- Reach data
# 2.1- Read fastp error
error_file <- file.path(out_dir, "fastp_error_samples.txt")
error <- if (file.exists(error_file)) trimws(readLines(error_file, warn = FALSE)) else character(0)
error <- error[nzchar(error)]

# 2.2- Read the final QC table
qc <- read.csv(file.path(out_dir, "fastq_qc_summary.csv"))


# 2.3 Fallback
if (length(error) == 0 && any(qc$status == "fastp_error")) error <- qc %>% filter(status == "fastp_error") %>% pull(sample)


# 3- Quarantine
dir.create(quarantine_dir, showWarnings = FALSE, recursive = TRUE)

# 3.1- Errors
err <- unique(error) # Remove duplicates
dir.create(error_samples, showWarnings = FALSE, recursive = TRUE)

for (s in err) {
  for (suffix in c("_1.fastq", "_2.fastq")) {
    e <- file.path(data_dir, paste0(s, suffix)) 
    if (file.exists(e)) file.rename(e, file.path(error_samples, basename(e)))
  }
}

writeLines(err, file.path(quarantine_dir, "qc_error_samples.txt"))
cat("Quarantined:", length(err), "error samples\n")

# 3.2- QC_fail
bad <- qc %>% filter(status == "QC_fail") %>% pull(sample)
bad <- setdiff(bad, err) # If a sample an err AND marked "QC_fail" by mistake, remove it
dir.create(low_QC_samples, showWarnings = FALSE, recursive = TRUE)

for (s in bad) {
  for (suffix in c("_1.fastq", "_2.fastq")) {
    l <- file.path(data_dir, paste0(s, suffix)) 
    if (file.exists(l)) file.rename(l, file.path(low_QC_samples, basename(l)))
  }
}

writeLines(bad, file.path(quarantine_dir, "qc_low_samples.txt"))
cat("Quarantined:", length(bad), "low QC samples\n")


qrntd <- list.files(quarantine_dir, pattern = ".fastq", recursive = TRUE, include.dirs = FALSE)
cat("Quarantined:", length(qrntd), "\n")