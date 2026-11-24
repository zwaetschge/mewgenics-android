#!/bin/sh
# Re-lift into gen.new, apply direct calls, then replace only the files whose content changed
# (unchanged translation units keep their timestamps and are not recompiled). Run in mew-dev.
set -e
cd /w
rm -rf gen.new
PYTHONPATH=/w/third_party/pcrecomp python3 third_party/pcrecomp/tools/lift/generate64.py ref/Mewgenics.exe work/funcs.txt gen.new > work/lift.log 2>&1
python3 tools/directcalls.py gen.new config/keep_dispatch.txt >> work/lift.log
python3 tools/shadowcpu.py gen.new config/o0_units.txt >> work/lift.log
n=0
for f in gen.new/*; do
  b=$(basename $f)
  if ! cmp -s $f gen/$b; then cp $f gen/$b; n=$((n+1)); echo "changed $b"; fi
done
rm -rf gen.new
chown -R 1000:1000 gen
echo "$n files changed"; grep -E "recomp_todo_sites|lift_errors|functions " work/lift.log
