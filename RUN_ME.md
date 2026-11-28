# Як запустити лабораторну №3 в Ubuntu

1. Розпакуй архів. Відкрий термінал у папці `lab3` (де є Makefile).
2. Встанови необхідні інструменти:

   ```sh
   sudo apt update
   sudo apt install build-essential gdb libc6-dbg util-linux
   sh check_env.sh
   make
   ```

3. Запусти виправлені програми:

   ```sh
   ./part1-race/counter locked 4 100000
   ./part1-race/counter local 4 100000
   ./part2-buffer/bbuf 4 4 100000 4
   timeout 30 ./part3-deadlock/bank 4 10 1000000
   ./bonus-semaphore/bbuf_sem 4 4 100000 4
   ```

4. Повний повтор перевірок і вимірів після виправлення (може тривати кілька хвилин):

   ```sh
   bash experiments/run_tests.sh
   ```

   Результат буде у `experiments/verified.txt` (попередній журнал перезапишеться).
   Для власних вимірів racy:

   ```sh
   for i in 1 2 3; do
     for t in 1 2 4 8; do ./part1-race/counter racy "$t" 1000000; done
   done
   taskset -c 0 ./part1-race/counter racy 4 1000000
   taskset -c 0 ./part1-race/counter racy 4 100000000
   ./part1-race/counter-tsan racy 2 1000
   ```

5. Частина 3 до виправлення: оригінальний алгоритм збережений окремо, щоб не довелося псувати виправлений bank.c.

   ```sh
   gcc -std=c11 -Wall -Wextra -g -O0 -pthread experiments/bank_before.c -o experiments/bank-before
   gcc -std=c11 -g -O0 -pthread -fsanitize=thread experiments/bank_before.c -o experiments/bank-before-tsan
   timeout 10 ./experiments/bank-before 1 2 1000000; echo $?
   timeout 10 ./experiments/bank-before 2 2 1000000; echo $?
   timeout 10 ./experiments/bank-before 4 1000 1000000; echo $?
   ./experiments/bank-before-tsan 1 10 10000 > /tmp/bank-tsan.log 2>&1; echo $?
   grep -c WARNING /tmp/bank-tsan.log
   grep -A3 -m1 WARNING /tmp/bank-tsan.log
   tail -1 /tmp/bank-tsan.log
   ```

   GDB для завислої програми (за завданням; при завершенні програми повтори запуск):

   ```sh
   ./experiments/bank-before 2 2 1000000 &
   pid=$!
   sleep 1
   ps -L -o tid,stat,pcpu,wchan:16 -p "$pid"
   sudo gdb -p "$pid" -batch -ex "thread apply all bt" \
       -ex "p accounts[0].lock.__data.__owner" \
       -ex "p accounts[1].lock.__data.__owner"
   kill "$pid"
   ```

   На доступному для виконання середовищі GDB не був установлений; запиши свій вивід GDB та TID у answers.md. Альтернативний діагностичний експеримент вже наведено там.

6. Навмисне взаємоблокування на семафорах:

   ```sh
   timeout 10 ./bonus-semaphore/bbuf_sem_swap 2 2 100000 1
   echo $?
   ```

   Код 124 означає, що процес зупинив timeout. Це очікувано.

## Що здати

Архів з папкою lab3, вихідними файлами C, Makefile та заповненим answers.md. README.md і README.docx — оригінальні інструкції. Обрано Markdown-варіант відповідей, оскільки за умовою достатньо одного формату. Фактичні числа отримані в іншому Linux-середовищі, тож перед здаванням повтори вимірювання у своїй Ubuntu VM і внеси свої числа. На захисті використовуй пояснення у answers.md.
