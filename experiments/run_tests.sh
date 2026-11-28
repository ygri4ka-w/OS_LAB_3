#!/bin/bash
# Execute from lab3 root; measurements run sequentially to avoid interference.
set -u
log=experiments/verified.txt
exec > >(tee "$log") 2>&1
run() {
  echo "+ $*"
  "$@"
  echo "exit=$?"
}
tsan() {
  local name="$1"; shift
  # Some launches fail in restricted containers before entering main.
  for attempt in 1 2 3 4 5; do
    echo "+ $* (TSan attempt $attempt)"
    timeout 30 "$@" > "experiments/$name.txt" 2>&1
    rc=$?
    cat "experiments/$name.txt"
    echo "exit=$rc"
    if [ "$rc" -eq 0 ] || { [ "$rc" -eq 66 ] && grep -q 'WARNING: ThreadSanitizer' "experiments/$name.txt"; }; then break; fi
  done
}
run make -B
for m in locked local; do tsan "counter-$m-tsan" ./part1-race/counter-tsan "$m" 4 100000; done
for m in racy locked local; do for t in 1 2 4; do run ./part1-race/counter "$m" "$t" 10000000; done; done
run taskset -c 0 ./part1-race/counter locked 4 10000000
gcc -O2 -Wall -Wextra -pthread part1-race/counter.c -o /tmp/counter-o2
for i in 1 2 3; do run /tmp/counter-o2 racy 4 1000000; done
gcc -O2 -g -Wall -Wextra -pthread -fsanitize=thread part1-race/counter.c -o /tmp/counter-o2-tsan
tsan counter-o2-tsan /tmp/counter-o2-tsan racy 4 1000000
run timeout 10 ./part2-buffer/bbuf 1 1 100000 4
run timeout 10 ./part2-buffer/bbuf 4 4 100000 4
tsan buffer-tsan ./part2-buffer/bbuf-tsan 3 3 100000 2
for x in part2-buffer/bbuf bonus-semaphore/bbuf_sem; do
  fails=0
  for i in $(seq 20); do
    timeout 30 ./"$x" 4 4 100000 1 > /tmp/lab3-output && grep -qx 'check: ok' /tmp/lab3-output || { echo "FAIL $x $i"; fails=$((fails+1)); }
  done
  echo "$x: $((20-fails))/20 passed"
done
for c in 1 4 64 1024; do run ./part2-buffer/bbuf 2 2 100000 "$c"; done
run taskset -c 0 ./part2-buffer/bbuf 2 2 100000 1
run taskset -c 0 ./part2-buffer/bbuf 2 2 100000 64
for a in "2 2 1000000" "4 10 1000000" "4 1000 1000000"; do run timeout 30 ./part3-deadlock/bank $a; done
tsan bank-fixed-tsan ./part3-deadlock/bank-tsan 4 10 100000
run timeout 10 ./bonus-semaphore/bbuf_sem 4 4 100000 4
tsan semaphore-tsan ./bonus-semaphore/bbuf_sem-tsan 3 3 100000 2
for c in 1 64; do run ./bonus-semaphore/bbuf_sem 2 2 100000 "$c"; done
run timeout 10 ./bonus-semaphore/bbuf_sem_swap 2 2 100000 1
