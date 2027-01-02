# Maghreb TB Resistance 2026

## Project Goal
A pilot genomic survey of drug-resistance mutations in *Mycobacterium tuberculosis* from Morocco and the Maghreb (Algeria, Tunisia).


## Status
- [x] Step 1: Data acquisition
  - [x] clean and finalize Metadata.
  
- [x] Step 2: Downloading raw sequencing data
  - [x] Test - 3 samples.
  - [x] Calculate total samples size.
        N.B.: 
              + You absolutely should verify that all files are downloaded.
              (You can use a script to compare the downloaded list in .txt file and the list from the folder using the terminal)
              + You can use ncbi or ena (based on your localisation).
  - [x] QC using fastp.
  - [x] Re-download error samples + redo QC.
  - [x] Quarantine error and low quality samples.
  - [x] Class quarantined samples by country and year.
  
- [x] Step 3: Variant calling & annotation
  - [x] Install tb-profiler in an environment.
  - [x] Test - 3 samples.
  - [x] Run tb-proliler with 2h timeout.
  - [x] ×2 Rerun tb-proliler on FAILD samples (the code skips the succeeded ones).
  - [#] Rerun tb-proliler with Xh timeout (If you have large % of timeouts).
  - [x] Class failed samples by country and year.
  
- [x] Step 4: Lineage assignment
        N.B.: + Already done bu tb-profiler

- [ ] Step 5: Presence/absence tables
- [ ] Step 6: Comparative analysis (Morocco vs. Algeria+Tunisia)
- [ ] Step 7: Machine learning proof-of-concept
- [ ] Step 8: Final report


## Folder Structure
- `data_raw/` — downloaded sequences (never modified)
- `data_processed/` — intermediate files
- `scripts/` — R and Bash code
- `results/` — tables and figures
- `docs/` — notes and manuscript

- `DataUse/` — 1TB external drive


## Log
|     Action    |           Notes            |
|---------------|----------------------------|
| Project setup | Created folders and README |
|---------------|----------------------------|
| Metadata extracted | Downloaded SRA metadata for Morocco, Algeria, Tunisia |
|---------------|----------------------------|
| Metadata cleaning | 384 unique samples retained (Morocco: 145, Algeria: 105, Tunisia: 134). |
|---------------|----------------------------|
| Test Download | Downloaded 3 test samples using SRA Toolkit to verify pipeline. |
|---------------|----------------------------|


## Important Decisions & Caveats
- *Excluded Libya and Mauritania:* No public *M. tuberculosis* genomic data found on NCBI SRA.
- *Sample Size:* This is a pilot study. The sample size (384) is too small for definitive population frequencies. Results will be reported as presence/absence and descriptive comparisons.
- *Data Security:* Raw data will not be pushed to any public repository (GitHub) to respect data size limits and privacy.
- *Quarantine:* Excluded: 24 fastp errors + 5 low QC = 29 samples.
   Morocco Tunisia Algeria 
     17      11       1 
- *Samples tb-profiler failed to process:*
Morocco Tunisia 
     32       2 
