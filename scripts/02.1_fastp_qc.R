library(here)
library(stringr)
library(jsonlite)
library(dplyr)

# 1. Your paths
data_dir <- "/media/.../DataUse/MagribTB_Data/fastq_files"
out_dir  <- "/media/.../DataUse/MagribTB_Data/qc"
temp_dir <- file.path(out_dir, "temp")

dir.create(temp_dir, recursive = TRUE, showWarnings = FALSE)
unlink(list.files(temp_dir, full.names = TRUE))  # clear leftovers from crashed run

# 2. All forward files
r1_files <- list.files(data_dir, pattern = "_1\\.fastq$", full.names = TRUE)
samples  <- str_remove(basename(r1_files), "_1\\.fastq$")
cat("r1_files", length(r1_files), "\n", r1_files[1:4], "\n")


# 3. Built function: 1-row data.frame for each fastp JSON or NULL corrupted/unreadable
parse_fastp_json <- function(json_file, sample_name) {
  j <- tryCatch(fromJSON(json_file), error = function(e) NULL)
  if (is.null(j)) return(NULL)
  
  # 3.1 Q20/Q30 = fraction of bases with Phred ≥ 20 (error rate < 1%) / ≥ 30 (error rate < 0.1%)
  q20   <- j$summary$before_filtering$q20_rate
  q30   <- j$summary$before_filtering$q30_rate
  reads <- j$summary$before_filtering$total_reads
  
  if (is.null(q20) || is.null(q30) || is.null(reads)) return(NULL)
  
  # 3.2 Pass if Q20 ≥ 0.80 AND Q30 ≥ 0.70.
  if (q20 >= 0.80 && q30 >= 0.70) {
    status <- "QC_pass"
  } else {
    status <- "QC_fail"
  }
  
  # 3.4 Set the columns
  data.frame(sample = sample_name, status = status,
             q20_rate = q20, q30_rate = q30, total_reads = reads)
}


corrupted <- character(0)


### In case of interruption
# Rebuild QC table from existing valid JSONs; delete corrupted ones
qc_list <- list()

# Loop to parse each sample has an existing JSON.
for (s in samples) {
  jf <- file.path(out_dir, paste0(s, "_fastp.json"))
  
  # No JSON => untouched; sample will be processed below.
  if (file.exists(jf)) {
    res <- parse_fastp_json(jf, s)
    
    # Corrupted (NULL) => delete JSON + HTML so the sample is retried below.
    if (is.null(res)) {
      cat("Corrupted JSON, removing ", s," files for rerun:", "\n")
      # Update "corrupted" list.
      corrupted <- c(corrupted, s)
      # Remove corrupted sample files.
      unlink(c(jf, file.path(out_dir, paste0(s, "_fastp.html"))))
      # Valid => stored in qc_list.
    } else {
      # Add the row as content to the sample s
      qc_list[[s]] <- res
    }
  }
}

# Create a file for the corrupted samples
writeLines(corrupted, file.path(out_dir, "corrupted_jsons.txt"))
cat("Corrupted JSONs:", length(corrupted), "\n")


# 4. Store QC results
qc <- bind_rows(qc_list)
cat("Valid completed samples:", nrow(qc), "\n")

remaining_samples <- setdiff(samples, qc$sample)
cat("Remaining to process:", length(remaining_samples), "\n")


# 5. The main loop below still iterates over ALL samples, so the count is complete.
count <- 0
for (s in samples) {
  count <- count + 1
  
  # 5.1 Skip if already done
  if (s %in% qc$sample) {
    cat("Skipping (already done):", s, "\n", "sample number:", count, "\n")
    next
  }
  
  r1 <- file.path(data_dir, paste0(s, "_1.fastq"))
  r2 <- file.path(data_dir, paste0(s, "_2.fastq"))
  json_file <- file.path(out_dir, paste0(s, "_fastp.json"))
  html_file <- file.path(out_dir, paste0(s, "_fastp.html"))
  
  # 5.2 Skip if pair missing
  if (!file.exists(r1) || !file.exists(r2)) {
    qc <- bind_rows(qc, data.frame(sample = s, status = "missing_pair",
                                   q20_rate = NA, q30_rate = NA, total_reads = NA))
    cat("Skipping (missing_pair):", s, "\n", "sample number:", count, "\n")
    next
  }
  
  # 5.3 Run fastp.
  cat("Processing:", s, "\n")
  cmd <- paste(
    "timeout 1h fastp",
    "-i", shQuote(r1),
    "-I", shQuote(r2),
    # Output trimmed reads go to temp and are deleted immediately.
    "-o", shQuote(file.path(temp_dir, paste0(s, "_R1.fastq"))),
    "-O", shQuote(file.path(temp_dir, paste0(s, "_R2.fastq"))),
    "--detect_adapter_for_pe",
    "--qualified_quality_phred", "20",
    "--length_required", "50",
    "--json", shQuote(json_file),
    "--html", shQuote(html_file),
    "-w 4"
  )
  rc <- system(cmd)
  
  # 5.4 Parse fastp JSON
  # Zero exit = no error
  if (rc == 0 && file.exists(json_file)) {
    res <- parse_fastp_json(json_file, s)
    cat("QC succeeded for:", s, "\n", "sample number:", count, "at", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")
    
    # JSON => status "fastp_error".
    if (!is.null(res)) {
      qc <- bind_rows(qc, res)
    } else {
      qc <- bind_rows(qc, data.frame(sample = s, status = "fastp_error",
                                     q20_rate = NA, q30_rate = NA, total_reads = NA))
    }
    
    # non-zero exit or unreadable JSON => status "fastp_error".
  } else {
    qc <- bind_rows(qc, data.frame(sample = s, status = "fastp_error",
                                   q20_rate = NA, q30_rate = NA, total_reads = NA))
  }
  
  # 5.5 Delete temporary trimmed files
  unlink(list.files(temp_dir, full.names = TRUE))
  
  cat("QC done for:", s, "\n", "sample number:", count, "at", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")
}

# 6. Final summary: one row per sample.
## Columns: "sample", "status", "q20_rate", "q30_rate", "total_reads".
## "status" {QC_pass, QC_fail, missing_pair, fastp_error}.
write.csv(qc, file.path(out_dir, "fastq_qc_summary.csv"), row.names = FALSE)
print(table(qc$status, useNA = "ifany"))

# 7. Sample IDs whose fastp run failed (inspect later / rerun manually).
fastp_err <- qc %>% filter(status == "fastp_error") %>% pull(sample)
# Create a file for them
writeLines(fastp_err, file.path(out_dir, "fastp_error_samples.txt"))

cat("fastp_error samples:", length(fastp_err), "\n")