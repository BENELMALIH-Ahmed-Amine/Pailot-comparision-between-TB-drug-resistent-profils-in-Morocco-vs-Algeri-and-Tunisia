library(here)
library(stringr)

# 1. Define paths
data_dir <- "/media/ahmedamine/DataUse/MagribTB_Data/fastq_files"
out_dir  <- "/media/ahmedamine/DataUse/MagribTB_Data/tb_profiler_results"
results_dir <- file.path(out_dir, "results")

# Create output folder if missing (recursive = creates parent folders too)
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# 2. List data
# Matches files ending exactly in "_1.fastq"
r1_files <- list.files(data_dir, pattern = "_1\\.fastq$", full.names = TRUE)
all_samples <- str_remove(basename(str_remove(basename(r1_files), data_dir)), "_1.fastq")

# Stop early if nothing found (prevents silent NA loop)
if (length(r1_files) == 0) stop("No *_1.fastq files found in: ", data_dir)
cat("Total forward files found:", length(r1_files), "\n")

## In case of interruption
existing_samples <- str_remove(basename(list.files(results_dir, pattern = "\\.results\\.csv$")), ".results.csv")
cat("Already completed (results exist):", length(existing_samples), "\n")

remaining_samples <- setdiff(all_samples, existing_samples)
remaining_paths <- paste0(data_dir, "/", remaining_samples, "_1.fastq")
cat("Remaining to process:", length(remaining_paths), "\n")

## Visualization
cat("r1_files", r1_files[1:4], "\n")
cat("existing", existing_samples[1:4], "\n")
cat("remaining_samples", remaining_samples[1:4], "\n")
cat("remaining_paths", remaining_paths[1:4], "\n")

# 3. Define log file paths
success_log <- file.path(out_dir, "success_log.txt")        # Successful samples + CSV time
failed_log <- file.path(out_dir, "failed_samples.txt")   # Failed samples
missing_log <- file.path(out_dir, "missing_Skipped.txt")    # Samples with missing paired file
timeout_log <- file.path(out_dir, "timed_out_samples.txt")   # timed out samples + time

# 4. Rebuild success log from actual CSV files
# Scans out_dir for *.results.csv, extracts sample name and CSV creation time
refresh_success_log <- function(out_dir, log_path) {
  csv_files <- list.files(out_dir, pattern = "\\.results\\.csv$", full.names = TRUE)
  if (length(csv_files) == 0) return(invisible(NULL))  # Nothing to log
  
  sample <- str_remove(basename(csv_files), "\\.results\\.csv$")
  
  times <- format(file.info(csv_files)$mtime, "%Y-%m-%d %H:%M:%S")
  
  df <- data.frame(time = times, sample = sample)
  
  df <- df[order(df$time), ]
  write.table(df, log_path, sep = "\t", row.names = FALSE, col.names = TRUE, quote = FALSE)
}

# 5. Log a missing-pair sample (no duplicates)
# Appends one line: time, sample, r1, r2. Checks existing lines to avoid repeats.
log_missing <- function(sample, r1, r2, log_path) {
  existing <- if (file.exists(log_path)) readLines(log_path) else character(0)  # Read current log
  key <- paste0("\t", sample, "\t")                                            # Unique key per sample
  if (!any(grepl(key, existing, fixed = TRUE))) {                              # Only add if not already logged
    cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), sample, r1, r2, "\n",
        file = log_path, append = TRUE, sep = "\t")                            # Append line
  }
}

# 6. Log any CSVs that already exist before starting
refresh_success_log(out_dir, success_log)

# 7. Main loop over all forward reads
for (r1 in remaining_paths) {
  sample_name <- str_remove(basename(r1), "_1\\.fastq$")
  
  r2 <- file.path(data_dir, paste0(sample_name, "_2.fastq"))
  
  csv_path <- file.path(results_dir, paste0(sample_name, ".results.csv"))
  
  # Skip if already done
  if (file.exists(csv_path)) {
    cat("Skipping (already done):", sample_name, "\n")
    next
  }
  
  # Skip if either paired file is missing, and log it
  if (!file.exists(r1) || !file.exists(r2)) {
    cat("Skipping missing pair:", sample_name, "\n")
    log_missing(sample_name, r1, r2, missing_log)
    next
  }
  
  cat("Processing:", sample_name, "\n")
  
  # Build TB-Profiler command as text
  # shQuote() wraps paths in quotes to handle spaces/special chars
  # 2>> redirects stderr to errors.log (append mode)
  cmd <- paste(
    "timeout 2h tb-profiler profile",        # Tool and subcommand - kills this sample after 2h
    "-1", shQuote(r1),
    "-2", shQuote(r2),
    "-p", shQuote(sample_name),   # Output prefix
    "-t 4",                       # Use 4 CPU threads
    "--csv",                      # Produce CSV output
    "-d", shQuote(out_dir),
    "2>>", shQuote(file.path(out_dir, "errors.log"))
  )
  
  # Execute the command in the Linux shell
  rc <- system(cmd)
  
  # Exit code 124 = killed by `timeout` → sample froze → skip it
  if (rc == 124) {
    cat("TIMEOUT (2h) — skipping:", sample_name, "\n")
    cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), sample_name, "\n",
        file = file.path(out_dir, "timed_out_samples.txt"), append = TRUE, sep = "\t")
    next
  }
  
  # 8. Check result and log
  if (file.exists(csv_path)) {
    # CSV exists → success. Use CSV's true arrival time.
    csv_time <- format(file.info(csv_path)$mtime, "%Y-%m-%d %H:%M:%S")
    cat("SUCCESS:", sample_name, "at", csv_time, "\n")   # Terminal message
    refresh_success_log(out_dir, success_log)             # Update log file
  } else {
    cat("FAILED:", sample_name, "\n",
        file = failed_log, append = TRUE, sep = "\t")
    
    cat("FAILED:", sample_name, "\n")
  }
}

cat("Done!\n")

new_s <- str_remove(basename(list.files(results_dir, pattern = "\\.results\\.csv$")), "\\.results\\.csv$")
cat("New this run: ", length(new_s) - length(existing_samples), " | Total Succeeded: ", length(new_s), "\n")
cat("rest: ", length(r1_files) - length(new_s))