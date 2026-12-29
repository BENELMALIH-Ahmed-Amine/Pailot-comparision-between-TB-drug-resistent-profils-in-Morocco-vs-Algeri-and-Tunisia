library(here)
library(dplyr)

options(timeout = 600)

# 1. Read the accession list
accessions <- read.table(here("data_raw", "accessions_to_download.txt"), header = FALSE)$V1

# If you wish to stop the download to continue later, define the accessions you need to skip
#skip_list <- accessions[1:x]
#cat(skip_list)
# Keep only the accessions that are NOT in the skip list

#accessions <- accessions[!accessions %in% skip_list]

# 2. Define external drive path (Replace with your actual path)
# NOTE: Do NOT use here() for external drives. Use an absolute path.
data_dir <- "/media/.../DataUse/MagribTB_Data"

# Create the output directory (if it doesn't exist)
dir.create(data_dir, showWarnings = FALSE, recursive = TRUE)

# 3. Select all samples (or test batch)
test_batch <- accessions

# 4. Loop through the test batch
for (acc in test_batch) {
  cat("Processing:", acc, "\n")
  
  # Query the ENA API for the fastq link
  api_url <- paste0("https://www.ebi.ac.uk/ena/portal/api/filereport?accession=", 
                    acc, "&result=read_run&fields=fastq_ftp")
  
  # Read the API response
  ena_data <- read.delim(api_url, stringsAsFactors = FALSE)
  
  if (nrow(ena_data) == 0 || ena_data$fastq_ftp == "") {
    cat("WARNING: No FASTQ link found for", acc, "\n")
    next
  }
  
  # ENA returns paired-end links separated by a semicolon (e.g., "link_1;link_2")
  links <- strsplit(ena_data$fastq_ftp, ";")[[1]]
  
  # Download each file
  for (i in seq_along(links)) {
    # Add https:// prefix if missing
    url <- links[i]
    if (!startsWith(url, "http")) {
      url <- paste0("https://", url)
    }
    
    # Define the local filename
    # FIX: Use file.path() instead of here() for external drives
    dest_file <- file.path(data_dir, paste0(acc, "_", i, ".fastq.gz"))
    
    # Download with wget method (-c resumes the download)
    download.file(url, dest_file, method = "wget", extra = "-c -q")
    
    # Store the timing in a text log file 
    cat("Downloaded:", basename(dest_file), "at", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n", 
        file = file.path(data_dir, "download_log.txt"), append = TRUE)
  }
}
cat("Download complete!\n")