===After downloading===

### set the work space
## create a folder named "qc" in the same parent with "fastq_files" folder, it should exist before runing the script.
mkdir -p .../MagribTB_Data/qc

# run the script to store the log in a fastp.log file and which it in the terminal 
nohup Rscript scripts/02.1_fastp_qc.R \
  >> /media/ahmedamine/DataUse/MagribTB_Data/fastp.log 2>&1 &
tail -f /media/ahmedamine/DataUse/MagribTB_Data/fastp.log

## "tail -f" will stay waiting new lines from the log file. when All samples processed! is catted press ctrl+c to exit.

### troubleshooting
## IF YOUR FASTQ FILES VANISHED:
## 1- check "fastq_quarantine" folder.
## 2- try to restore it if you didn't clear your cycle bin.
## 3- if you did clear it, DON'T PALNIQUE, there is methods you can search for, don't just do any thing.
## 4- if was not large data or nothing works, re-download.


## if you needed to rerun:
## 1- stop
ctrl+c
# 2- ensure if the process really stopped 
pgrep -af 02.1_fastp_qc.R
# or
pgrep -af Rscript
# 3- stop it 
pkill -f 02.1_fastp_qc.R
# or (xxxxx in the number shown there)
kill -9 xxxxx
## 4- MOVE fastq sample files from "fastq_quarantine" folder.
## 5- delete THE EMPTY "fastq_quarantine" folder preventing conflicts.
## 6- clean the folders (also /qc/temp).
## 7- diagnose and correct your problem.
## 8- rerun (the code skips the already done samples)