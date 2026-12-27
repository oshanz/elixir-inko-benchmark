#!/usr/bin/env bash
# Usage: ./run.sh [startup|cpu|ring|spawn|largemsg|pipeline|churn|fairness|scaling|memory|faults|output|http|connections|broadcast|all]
# Sizes can be overridden, e.g. NBODY=1000000 ./run.sh cpu
set -euo pipefail
cd "$(dirname "$0")"

# Put the real tool binaries on PATH: mise shims would add to the startup times.
eval "$(mise env -s bash)"

: "${NBODY:=5000000}" "${SPECTRAL:=1500}" "${TREES:=19}" "${PARSE:=1000000}"
: "${SPAWNS:=1000000}" "${SPAWN_RUNS:=5}" "${PROCS:=1000}" "${HOPS:=5000000}" "${RING_RUNS:=5}"
: "${PIPE_RECORDS:=5000000}" "${PIPE_RUNS:=5}"
: "${CHURN_LIVE:=1000000}" "${CHURN_ITERS:=200000}" "${CHURN_RUNS:=5}"
: "${FAIR_HOGS:=100}" "${FAIR_REQUESTS:=10000}" "${FAIR_RUNS:=5}"
# One request per ms, so the time limit has to grow with the request count.
: "${FAIR_TIMEOUT:=$(( (FAIR_REQUESTS / 1000) + 50 ))}"
: "${SCALE_TASKS:=64}" "${SCALE_ITERS:=40000000}" "${SCALE_CORES:=1 2 4 8}" "${SCALE_RUNS:=5}"
: "${MEM_PROCS:=100000}" "${MEM_INTS:=100}" "${MEM_RUNS:=5}"
: "${FAULT_WORKERS:=100}" "${FAULT_REQUESTS:=1000000}" "${FAULT_EVERY:=0 1000 100 10}" "${FAULT_RUNS:=5}"
: "${RESP_ROWS:=10000}" "${RESPONSES:=500}" "${RESP_RUNS:=5}"
: "${HTTP_CONNS:=8 64 256}" "${HTTP_SECS:=10}" "${HTTP_RUNS:=5}" "${HTTP_PORT:=8000}"
: "${HTTP_RATE:=17000}"
: "${CONN_STEPS:=1000 10000 100000}" "${CONN_RUNS:=5}" "${CONN_SETTLE:=20}"
: "${CONN_RATE:=1000}" "${CONN_SECS:=10}"
: "${BCAST_SUBS:=10000}" "${BCAST_BYTES:=1024 1048576}" "${BCAST_ROUNDS:=100}" "${BCAST_RUNS:=5}"
: "${MSG_ROWS:=1000}" "${MSG_COLS:=1000}" "${MSG_HOPS:=200}" "${MSG_RUNS:=5}"
# Seconds before a measured run counts as hung and is killed.
: "${RUN_TIMEOUT:=600}"

# A folder name from the OS, CPU and memory, so each machine keeps its own results.
machine() {
  local cpu gb
  if [[ $(uname) == Darwin ]]; then
    cpu=$(sysctl -n machdep.cpu.brand_string)
    gb=$(( $(sysctl -n hw.memsize) / 1073741824 ))
  else
    # Some ARM kernels give no model name; the architecture stands in.
    cpu=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo)
    gb=$(awk '/^MemTotal/ {printf "%.0f", $2 / 1048576}' /proc/meminfo)
  fi
  echo "$(uname)-${cpu:-$(uname -m)}-${gb}gb" | tr '[:upper:]' '[:lower:]' |
    sed -e 's/([^)]*)//g' -e 's/ with .*graphics//' -e 's/ cpu @ [^-]*//' -e 's/[^a-z0-9]\{1,\}/-/g'
}
: "${RESULTS:=results/$(machine)}"

ebin=$(elixir -e 'IO.puts(Application.app_dir(:elixir, "ebin"))')
mix_lib=build/mix/_build/prod/lib
mkdir -p "$RESULTS"

build() {
  # A production Mix build: MIX_ENV=prod, with protocols consolidated.
  (
    export MIX_ENV=prod MIX_BUILD_ROOT="$PWD/build/mix/_build"
    cd bench/http_deps
    mix local.hex --if-missing --force
    mix local.rebar --if-missing --force
    mix deps.get
    mix compile
  )
  # inko writes its binaries to build/release/
  local f
  for f in bench/inko/*.inko; do inko build --release "$f"; done
}

elixir_cmd() { # name args...
  # ${1^} needs bash 4; macOS ships 3.2
  local module="Elixir.Bench.$(printf %s "${1:0:1}" | tr '[:lower:]' '[:upper:]')${1:1}"
  local paths="$ebin $mix_lib/http_deps/ebin"
  if [[ $1 == http || $1 == connections ]]; then
    local lib; lib=$(dirname "$(dirname "$ebin")")
    paths="$paths $lib/logger/ebin $lib/eex/ebin $(echo $mix_lib/*/ebin)"
  fi
  shift
  # erl puts the last -pa folder first, so the consolidated protocols go last to
  # win over the unconsolidated ones in $ebin.
  paths="$paths $mix_lib/http_deps/consolidated"
  echo "erl -noshell -pa $paths -s $module main -extra $*"
}

inko_cmd() { echo "build/release/$*"; }

compare() { # name args...
  local e i
  e=$($(elixir_cmd "$@"))
  i=$($(inko_cmd "$@"))
  if [[ $e != "$i" ]]; then
    echo "$1: outputs differ (elixir: $e, inko: $i)" >&2
    exit 1
  fi
}

bench() { # name args...
  compare "$@"
  hyperfine -N --warmup 3 \
    -n "elixir $1" "$(elixir_cmd "$@")" \
    -n "inko $1" "$(inko_cmd "$@")" \
    --export-markdown "$RESULTS/$1.md" --export-csv "$RESULTS/$1.csv"
}

# Runs a command and kills its child after $1 seconds, then exits 142 (128 +
# SIGALRM). It stays outside /usr/bin/time: peak RSS survives exec on Linux, so
# perl in the measured process would raise small programs' figures.
watchdog() { # seconds /usr/bin/time args...
  perl -e '
    my $limit = shift;
    my $pid = fork // die;
    exec @ARGV or die unless $pid;
    my $late;
    $SIG{ALRM} = sub { $late = 1; system "pkill", "-KILL", "-P", $pid };
    alarm $limit;
    waitpid $pid, 0;
    if ($late) { warn "timed out after ${limit}s\n"; exit 142 }
    exit($? & 127 ? 128 + ($? & 127) : $? >> 8)' "$@"
}

# Run a command, print its stdout, and write its peak RSS in KiB to file $1.
# The limit is RUN_TIMEOUT seconds, or $limit if set.
timed() { # statsfile cmd...
  local stats=$1 status=0
  shift
  if [[ $(uname) == Darwin ]]; then
    # BSD time: -l reports "<bytes>  maximum resident set size"
    watchdog "${limit:-$RUN_TIMEOUT}" /usr/bin/time -l -o "$stats" "$@" || status=$?
    echo $(( $(awk '/maximum resident set size/ {print $1}' "$stats") / 1024 )) > "$stats"
    return "$status"
  else
    watchdog "${limit:-$RUN_TIMEOUT}" /usr/bin/time -o "$stats" -f '%M' "$@"
  fi
}

spawn() {
  local lang cmd out stats run
  echo "language,run,sum,spawns_per_sec,peak_rss_kb" > "$RESULTS/spawn.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" spawn "$SPAWNS")
    for run in $(seq "$SPAWN_RUNS"); do
      stats=$(mktemp)
      out=$(timed "$stats" $cmd)
      echo "$lang,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/spawn.csv"
      rm "$stats"
    done
  done
  if (( $(tail -n +2 "$RESULTS/spawn.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "spawn: the reply sums differ" >&2
    exit 1
  fi
}

ring() {
  local lang cmd out stats
  echo "language,run,final_node,messages_per_sec,peak_rss_kb" > "$RESULTS/ring.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" ring "$PROCS" "$HOPS")
    for run in $(seq "$RING_RUNS"); do
      stats=$(mktemp)
      out=$(timed "$stats" $cmd)
      echo "$lang,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/ring.csv"
      rm "$stats"
    done
  done
  if (( $(tail -n +2 "$RESULTS/ring.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "ring: the token stopped on different nodes" >&2
    exit 1
  fi
}

largemsg() {
  local lang cmd out stats run
  echo "language,run,sum,messages_per_sec,peak_rss_kb" > "$RESULTS/largemsg.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" largemsg "$MSG_ROWS" "$MSG_COLS" "$MSG_HOPS")
    for run in $(seq "$MSG_RUNS"); do
      stats=$(mktemp)
      out=$(timed "$stats" $cmd)
      echo "$lang,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/largemsg.csv"
      rm "$stats"
    done
  done
  if (( $(tail -n +2 "$RESULTS/largemsg.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "largemsg: the checksums differ" >&2
    exit 1
  fi
}

pipeline() {
  local lang cmd out stats run
  echo "language,run,sum,records_per_sec,peak_rss_kb" > "$RESULTS/pipeline.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" pipeline "$PIPE_RECORDS")
    for run in $(seq "$PIPE_RUNS"); do
      stats=$(mktemp)
      out=$(timed "$stats" $cmd)
      echo "$lang,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/pipeline.csv"
      rm "$stats"
    done
  done
  if (( $(tail -n +2 "$RESULTS/pipeline.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "pipeline: the sums differ" >&2
    exit 1
  fi
}

churn() {
  local lang cmd out stats run
  echo "language,run,sum,p999_ns,max_ns,peak_rss_kb" > "$RESULTS/churn.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" churn "$CHURN_LIVE" "$CHURN_ITERS")
    for run in $(seq "$CHURN_RUNS"); do
      stats=$(mktemp)
      out=$(timed "$stats" $cmd)
      echo "$lang,$run,${out// /,},$(<"$stats")" | tee -a "$RESULTS/churn.csv"
      rm "$stats"
    done
  done
  if (( $(tail -n +2 "$RESULTS/churn.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "churn: the checksums differ" >&2
    exit 1
  fi
}

fairness() {
  local lang cmd out stats run status
  echo "language,run,sum,p99_ns,p999_ns,max_ns,late_p999_ns,peak_rss_kb" > "$RESULTS/fairness.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" fairness "$FAIR_HOGS" "$FAIR_REQUESTS")
    for run in $(seq "$FAIR_RUNS"); do
      stats=$(mktemp)
      status=0
      # A starved program can't stop itself, so timed kills it.
      out=$(limit=$FAIR_TIMEOUT timed "$stats" $cmd) || status=$?
      if (( status == 142 )); then # 128 + SIGALRM
        echo "$lang,$run,starved,,,,," | tee -a "$RESULTS/fairness.csv"
      elif (( status != 0 )) || [[ ${out%% *} != $(( FAIR_REQUESTS * (FAIR_REQUESTS + 1) / 2 )) ]]; then
        echo "fairness: $lang failed (status $status, output: $out)" >&2
        exit 1
      else
        echo "$lang,$run,${out// /,},$(<"$stats")" | tee -a "$RESULTS/fairness.csv"
      fi
      rm "$stats"
    done
  done
}

# Cores are limited through each runtime's scheduler thread count, not by
# pinning CPUs, which macOS can't do.
scaling() {
  local lang cmd out stats run cores
  echo "language,cores,run,sum,ns,peak_rss_kb" > "$RESULTS/scaling.csv"
  for lang in elixir inko; do
    for cores in $SCALE_CORES; do
      cmd=$("${lang}_cmd" scaling "$SCALE_TASKS" "$SCALE_ITERS")
      if [[ $lang == elixir ]]; then
        cmd="erl +S $cores:$cores ${cmd#erl }"
      else
        cmd="env INKO_PROCESS_THREADS=$cores $cmd"
      fi
      for run in $(seq "$SCALE_RUNS"); do
        stats=$(mktemp)
        out=$(timed "$stats" $cmd)
        echo "$lang,$cores,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/scaling.csv"
        rm "$stats"
      done
    done
  done
  if (( $(tail -n +2 "$RESULTS/scaling.csv" | cut -d, -f4 | sort -u | wc -l) != 1 )); then
    echo "scaling: the sums differ" >&2
    exit 1
  fi
}

# Each program prints "ready" once every process holds its state, then idles.
# Steady memory is the resident size read by ps during that idle time.
memory() {
  local lang cmd dir run job steady sum
  echo "language,run,sum,steady_rss_kb,peak_rss_kb" > "$RESULTS/memory.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" memory "$MEM_PROCS" "$MEM_INTS")
    for run in $(seq "$MEM_RUNS"); do
      dir=$(mktemp -d)
      # sh records its pid and then becomes the program.
      timed "$dir/peak" sh -c 'echo $$ > "$0"; exec "$@"' "$dir/pid" $cmd > "$dir/out" &
      job=$!
      until grep -qs ready "$dir/out"; do
        if ! kill -0 "$job" 2>/dev/null; then
          echo "memory: $lang exited before it was ready" >&2
          exit 1
        fi
        sleep 0.1
      done
      sleep 1
      steady=$(ps -o rss= -p "$(<"$dir/pid")" | tr -d ' ')
      wait "$job"
      sum=$(tail -n 1 "$dir/out")
      echo "$lang,$run,$sum,$steady,$(<"$dir/peak")" | tee -a "$RESULTS/memory.csv"
      rm -r "$dir"
    done
  done
  if (( $(tail -n +2 "$RESULTS/memory.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "memory: the sums differ" >&2
    exit 1
  fi
}

# Every Nth request fails (0: none) and its worker is replaced.
faults() {
  local lang cmd out stats run every
  echo "language,every,run,check,requests_per_sec,peak_rss_kb" > "$RESULTS/faults.csv"
  for lang in elixir inko; do
    for every in $FAULT_EVERY; do
      cmd=$("${lang}_cmd" faults "$FAULT_WORKERS" "$FAULT_REQUESTS" "$every")
      for run in $(seq "$FAULT_RUNS"); do
        stats=$(mktemp)
        out=$(timed "$stats" $cmd)
        echo "$lang,$every,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/faults.csv"
        rm "$stats"
      done
    done
  done
  for every in $FAULT_EVERY; do
    if (( $(awk -F, -v e="$every" '$2 == e {print $4}' "$RESULTS/faults.csv" | sort -u | wc -l) != 1 )); then
      echo "faults: the results differ at every=$every" >&2
      exit 1
    fi
  done
}

output() {
  local lang cmd out stats run
  echo "language,run,check,responses_per_sec,peak_rss_kb" > "$RESULTS/output.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" output "$RESP_ROWS" "$RESPONSES")
    for run in $(seq "$RESP_RUNS"); do
      stats=$(mktemp)
      out=$(timed "$stats" $cmd)
      echo "$lang,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/output.csv"
      rm "$stats"
    done
  done
  if (( $(tail -n +2 "$RESULTS/output.csv" | cut -d, -f3 | sort -u | wc -l) != 1 )); then
    echo "output: the responses differ" >&2
    exit 1
  fi
}

# Every subscriber replies with the payload size plus its last byte, "x" (120).
broadcast() {
  local lang bytes cmd out stats run
  echo "language,bytes,run,check,ns_per_broadcast,peak_rss_kb" > "$RESULTS/broadcast.csv"
  for lang in elixir inko; do
    for bytes in $BCAST_BYTES; do
      cmd=$("${lang}_cmd" broadcast "$BCAST_SUBS" "$bytes" "$BCAST_ROUNDS")
      for run in $(seq "$BCAST_RUNS"); do
        stats=$(mktemp)
        out=$(timed "$stats" $cmd)
        if [[ ${out%% *} != $(( BCAST_SUBS * BCAST_ROUNDS * (bytes + 120) )) ]]; then
          echo "broadcast: wrong sum from $lang at $bytes bytes: $out" >&2
          exit 1
        fi
        echo "$lang,$bytes,$run,${out/ /,},$(<"$stats")" | tee -a "$RESULTS/broadcast.csv"
        rm "$stats"
      done
    done
  done
}

# The server is under test and oha, on the same machine, is the load. "max"
# sends as fast as it can; "rate" sends HTTP_RATE requests per second and counts
# a late request from the time it was due.
HTTP_REPLY='{"id":1,"items":20,"quantity":60,"total":21750}'

load() { # seconds connections oha-args...
  local secs=$1 conns=$2
  shift 2
  oha --no-tui --output-format json -z "${secs}s" -w -t 5s -c "$conns" -m POST \
    -T application/json -D bench/http_deps/request.json "$@" "http://127.0.0.1:$HTTP_PORT/orders"
}

# Kills the running server, if any. Its pid is in the directory http_dir.
http_stop() {
  if [[ -s ${http_dir:-}/pid ]]; then
    kill "$(<"$http_dir/pid")" 2>/dev/null || true
    rm "$http_dir/pid"
  fi
}

http_reply() {
  curl -s -m 5 -H 'content-type: application/json' -d @bench/http_deps/request.json \
    "http://127.0.0.1:$HTTP_PORT/orders"
}

http() {
  local lang cmd conns run mode job reply row status i args
  # 256 connections need more open files than macOS allows by default.
  if [[ $(ulimit -n) != unlimited ]] && (( $(ulimit -n) < 4096 )); then
    ulimit -n 4096 || { echo "http: cannot raise the open file limit to 4096" >&2; exit 1; }
  fi
  trap http_stop EXIT
  trap 'exit 130' INT TERM
  echo "language,connections,run,mode,requests_per_sec,p50_ms,p99_ms,p999_ms,failed,peak_rss_kb" > "$RESULTS/http.csv"
  for lang in elixir inko; do
    cmd=$("${lang}_cmd" http "$HTTP_PORT")
    for conns in $HTTP_CONNS; do
      for run in $(seq "$HTTP_RUNS"); do
        for mode in max rate; do
          status=0
          curl -s -o /dev/null -m 5 "http://127.0.0.1:$HTTP_PORT/" || status=$?
          if (( status != 7 )); then # 7: connection refused
            echo "http: something is already listening on port $HTTP_PORT" >&2
            exit 1
          fi
          http_dir=$(mktemp -d)
          # sh records its pid and then becomes the server.
          timed "$http_dir/peak" sh -c 'echo $$ > "$0"; exec "$@"' "$http_dir/pid" $cmd > "$http_dir/out" 2>&1 &
          job=$!
          reply=
          for i in $(seq 100); do
            reply=$(http_reply) && break
            kill -0 "$job" 2>/dev/null || break
            sleep 0.1
          done
          # Inko's JSON has a space after each ':' and ','.
          if [[ ${reply// /} != "$HTTP_REPLY" ]]; then
            echo "http: $lang replied '$reply'" >&2
            cat "$http_dir/out" >&2
            exit 1
          fi
          load 2 "$conns" > /dev/null
          args=()
          if [[ $mode == rate ]]; then args=(-q "$HTTP_RATE" --latency-correction); fi
          # bash 3.2 treats an empty array as unset.
          row=$(load "$HTTP_SECS" "$conns" ${args[@]+"${args[@]}"} | jq -r '
            def ms: if . == null then "" else . * 1000000 | round / 1000 end;
            (.statusCodeDistribution["200"] // 0) as $ok
            | ([.errorDistribution[]] | add // 0) as $errors
            | ([.statusCodeDistribution[]] | add // 0) as $replies
            | [($ok / .summary.total | round),
               (.latencyPercentiles | (.p50 | ms), (.p99 | ms), (."p99.9" | ms)),
               $errors + $replies - $ok]
            | join(",")')
          http_stop
          wait "$job" || true # it was killed
          # GNU time adds a line about the signal before the number.
          echo "$lang,$conns,$run,$mode,$row,$(tail -n 1 "$http_dir/peak")" | tee -a "$RESULTS/http.csv"
          rm -r "$http_dir"
        done
      done
    done
  done
}

# One client, in Elixir, holds the connections open to either server. It prints
# "ready" once they are open and idles before it sends anything, so the server's
# resident size is read with ps during that time.
connections() {
  local lang conns run server client out sum connected p50 p99 p999 failed steady status i files
  local expected=$(( CONN_RATE * CONN_SECS * (CONN_RATE * CONN_SECS + 1) / 2 ))
  files=0
  for conns in $CONN_STEPS; do
    if (( conns + 1000 > files )); then files=$(( conns + 1000 )); fi
  done
  if [[ $(ulimit -n) != unlimited ]] && (( $(ulimit -n) < files )); then
    ulimit -n "$files" || { echo "connections: cannot raise the open file limit to $files" >&2; exit 1; }
  fi
  trap http_stop EXIT
  trap 'exit 130' INT TERM
  # Before the results file is overwritten.
  status=0
  curl -s -o /dev/null -m 5 "http://127.0.0.1:$HTTP_PORT/" || status=$?
  if (( status != 7 )); then
    echo "connections: something is already listening on port $HTTP_PORT" >&2
    exit 1
  fi
  echo "language,connections,run,check,connected,p50_ms,p99_ms,p999_ms,failed,steady_rss_kb,peak_rss_kb" > "$RESULTS/connections.csv"
  for lang in elixir inko; do
    server=$("${lang}_cmd" connections "$HTTP_PORT")
    for conns in $CONN_STEPS; do
      client=$(elixir_cmd connclient "$HTTP_PORT" "$conns" "$CONN_SETTLE" "$CONN_RATE" "$CONN_SECS")
      for run in $(seq "$CONN_RUNS"); do
        status=0
        curl -s -o /dev/null -m 5 "http://127.0.0.1:$HTTP_PORT/" || status=$?
        if (( status != 7 )); then # 7: connection refused
          echo "connections: something is already listening on port $HTTP_PORT" >&2
          exit 1
        fi
        http_dir=$(mktemp -d)
        # sh records its pid and then becomes the server.
        timed "$http_dir/peak" sh -c 'echo $$ > "$0"; exec "$@"' "$http_dir/pid" $server > "$http_dir/out" 2>&1 &
        job=$!
        for i in $(seq 100); do
          status=0
          curl -s -o /dev/null -m 1 "http://127.0.0.1:$HTTP_PORT/" || status=$?
          (( status == 7 )) || break
          sleep 0.1
        done
        $client > "$http_dir/client" &
        out=$!
        until grep -qs ready "$http_dir/client"; do
          if ! kill -0 "$out" 2>/dev/null; then
            echo "connections: the client exited before it was ready" >&2
            exit 1
          fi
          sleep 0.1
        done
        sleep $(( CONN_SETTLE - 1 ))
        steady=$(ps -o rss= -p "$(<"$http_dir/pid")" | tr -d ' ') || steady=
        if ! wait "$out" || [[ -z $steady ]]; then
          echo "connections: $lang failed at $conns connections" >&2
          cat "$http_dir/out" >&2
          exit 1
        fi
        read -r sum connected p50 p99 p999 failed <<< "$(tail -n 1 "$http_dir/client")"
        if (( failed == 0 && sum != expected )); then
          echo "connections: $lang echoed the wrong messages" >&2
          exit 1
        fi
        http_stop
        wait "$job" || true # it was killed
        echo "$lang,$conns,$run,$sum,$connected,$p50,$p99,$p999,$failed,$steady,$(tail -n 1 "$http_dir/peak")" | tee -a "$RESULTS/connections.csv"
        rm -r "$http_dir"
      done
    done
  done
}

case "${1:-all}" in
  startup) build; bench startup ;;
  cpu) build; bench nbody "$NBODY"; bench spectralnorm "$SPECTRAL"; bench binarytrees "$TREES"; bench parsing "$PARSE" ;;
  ring) build; ring ;;
  spawn) build; spawn ;;
  largemsg) build; largemsg ;;
  pipeline) build; pipeline ;;
  churn) build; churn ;;
  fairness) build; fairness ;;
  scaling) build; scaling ;;
  memory) build; memory ;;
  faults) build; faults ;;
  output) build; output ;;
  broadcast) build; broadcast ;;
  http) build; http ;;
  connections) build; connections ;;
  all) build; bench startup; bench nbody "$NBODY"; bench spectralnorm "$SPECTRAL"; bench binarytrees "$TREES"; bench parsing "$PARSE"; ring; spawn; largemsg; pipeline; churn; fairness; scaling; memory; faults; output; http; connections; broadcast ;;
  *) echo "usage: $0 [startup|cpu|ring|spawn|largemsg|pipeline|churn|fairness|scaling|memory|faults|output|http|connections|broadcast|all]" >&2; exit 1 ;;
esac
