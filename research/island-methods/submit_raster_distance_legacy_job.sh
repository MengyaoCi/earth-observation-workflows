#!/bin/sh
#-- Name of the job --
#BSUB -J shizhongxin
# -- specify queue –
#BSUB -q normal
# -- number of processors --
#BSUB -n 20
# --specify that the cores MUST BE on a single host! --
#BSUB -R "span[hosts=1]"
# --Specify the output and error file. %J is the job-id --
# -- -o and -e mean append, -oo and -eo mean overwrite --
#BSUB -oo shizhongxin%J.out
#BSUB -eo shizhongxin%J.err
 
cd data/LOCAL_PATH_01/
matlab -nodesktop -nosplash -r "run ('raster_distance_to_centers_legacy.m'); exit;"
