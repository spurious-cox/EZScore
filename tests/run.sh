#!/bin/zsh
# Transcript tests for the scoring engine.
#
#   tests/run.sh            run every case in tests/cases and compare with its .out file
#   tests/run.sh --update   rewrite the .out files from the current engine (review the diff!)
#   tests/run.sh NAME ...   run only the named cases
#
# A case is tests/cases/NAME.in (the lines typed at the prompt). The engine runs in a
# throwaway HOME, with tests/meet.ez copied into its data folder, so a run never
# touches ~/.EZScoring. Cases must not use printing commands.

setopt NO_CLOBBER
here=${0:A:h}
root=${here:h}
update=0
if [[ $1 == --update ]]; then update=1; shift; fi

make -s -C "$root" ezscoring || { print "build failed"; exit 2 }

cases=("$@")
if (( ${#cases} == 0 )); then
  cases=(${(f)"$(cd $here/cases && ls *.in | sed 's/\.in$//')"})
fi

pass=0; fail=0
for name in $cases; do
  tmp=$(mktemp -d)
  mkdir -p $tmp/home/.EZScoring $tmp/work
  cp $here/meet.ez $tmp/home/.EZScoring/
  cp $root/ezscoring.hlp $tmp/work/
  cp -R $root/app/Seed/examples $root/app/Seed/templates $tmp/home/.EZScoring/
  ( cd $tmp/work && HOME=$tmp/home TMPDIR=$tmp perl -e 'alarm 30; exec {$ARGV[0]} @ARGV' \
      $root/ezscoring < $here/cases/$name.in > $tmp/raw.txt 2>&1 )
  # text files a case writes (reports, exported meets) are part of its output
  for f in $tmp/work/*(N.) $tmp/home/.EZScoring/*(N.); do
    case ${f:t} in ezscoring.hlp|meet.ez|*.ez2) continue ;; esac
    if file -b $f | grep -q text; then
      print "=== file: ${f:t}" >> $tmp/raw.txt; cat $f >> $tmp/raw.txt
    fi
  done
  # an engine that printed nothing (not started, killed) is a failure, never a match
  if ! grep -q 'EZScoring done' $tmp/raw.txt; then
    print "FAIL     $name (engine did not run to its end)"; head -5 $tmp/raw.txt; fail=$((fail+1)); rm -rf $tmp; continue
  fi
  # same text on every run: no temp paths, no file dates
  sed -E -e "s#$tmp#<TMP>#g" -e "s#/private<TMP>#<TMP>#g" -e 's/[0-9]{6}:[0-9]{6}/<DATE>/g' $tmp/raw.txt > $tmp/out.txt
  if (( update )); then
    cp $tmp/out.txt $here/cases/$name.out
    print "updated  $name"
  elif [[ ! -f $here/cases/$name.out ]]; then
    print "MISSING  $name.out (run with --update to create it)"; fail=$((fail+1))
  elif diff -u $here/cases/$name.out $tmp/out.txt > $tmp/diff.txt; then
    print "pass     $name"; pass=$((pass+1))
  else
    print "FAIL     $name"; head -40 $tmp/diff.txt; fail=$((fail+1))
  fi
  rm -rf $tmp
done

(( update )) && exit 0
print "$pass passed, $fail failed"
(( fail == 0 ))
