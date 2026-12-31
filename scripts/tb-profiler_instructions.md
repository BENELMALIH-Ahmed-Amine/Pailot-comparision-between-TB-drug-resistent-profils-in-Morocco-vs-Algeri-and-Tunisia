### set the environment 
## install tb-profiler via miniconda (install it)
## you can change the name "tb-profiler"
conda create -n tb-profiler
conda activate tb-profiler 
## instead of conda you can install & use mamba (×10 faster)
conda install tb-profiler
# to be sure of the installation
tb-profiler --help


### sample processing
## preventing troubles, run this command in the main terminal, not in RStudio Terminal:
nohup Rscript scripts/04_run_tb_profiler.R \
  >> /media/ahmedamine/DataUse/MagribTB_Data/tb_profiler_run.log 2>&1 &

tail -f /media/ahmedamine/DataUse/MagribTB_Data/tb_profiler_run.log

## "tail -f" will stay waiting new lines from the log file. when All samples processed! is catted press ctrl+c to exit.


# ensure if tb-profiler process really stopped 
pgrep -af 04_run_tb_profiler.R
# or
pgrep -af Rscript
# stop it 
pkill -f 04_run_tb_profiler.R
# or (xxxxx in the number shown there)
kill -9 xxxxx


## rerun.....


### troubleshooting
## it's advised to rerun "FAILED" samples.
## if you know a sample will just freeze:
# find it
ps -ef | grep tb-profiler | grep "<sample_name>"

# kill just that sample without killing the process.
pkill -f "<sample_name>"


## if you got in .errlog:
 SIGSEGV (0xb) ...
JRE version: OpenJDK Runtime Environment JBR-17.0.14+1-1367.22-nomod (17.0.14+1)
Problematic frame: ... G1ParScanThreadState::handle_evacuation_failure_par

## the cause it's likely JetBrains Runtime JBR 17.0.14
# fix swiching it to OpenJDK 8
conda activate tb-profiler
conda install -c conda-forge openjdk=8

# verify
conda activate tb-profiler
java -version
## the output should be openjdk version "1.8.0_..."