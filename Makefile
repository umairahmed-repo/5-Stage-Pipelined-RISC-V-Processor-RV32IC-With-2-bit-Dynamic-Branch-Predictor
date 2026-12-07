# ============================================================================
# RV32I regression (Linux). Same flow and messages as run_tests.ps1.
#   make              compile, then run tests A..G one after another
#   make test_C       run a single test
#   make clean
# Per test: tests/testX_binary.bin is copied to inst.bin, the simulation runs, the
# testbench writes results.txt, and it is compared with tests/testX_expected.txt.
# ============================================================================

# ---- edit these for your project -------------------------------------------
TB       ?= five_stage_tb.sv
TOP      ?= proj_testbench
# extra files for the compile line. Empty by default: the testbench already pulls in the RTL.
RTL_SRCS ?=
# cycles to simulate per test (overrides RUN_CYCLES inside the testbench)
CYCLES   ?= 1000
TESTS    ?= A B C D E F G
# ----------------------------------------------------------------------------
IVERILOG ?= iverilog
VVP      ?= vvp

export TB TOP RTL_SRCS CYCLES TESTS IVERILOG VVP
export RUNNER

.PHONY: all clean

all:
	@bash -c "$$RUNNER"

# run one test: make test_A, make test_B, ...
test_%:
	@TESTS=$* bash -c "$$RUNNER"

clean:
	rm -rf sim.vvp inst.bin results.txt logs results

define RUNNER
# ---- RV32I regression runner (bash). Same flow and messages as run_tests.ps1 ----
set -u
LINE="=========================================================="
THIN="----------------------------------------------------------"
if [ -t 1 ]; then GRN=$$'\033[32m'; RED=$$'\033[31m'; YEL=$$'\033[33m'; RST=$$'\033[0m'; else GRN=""; RED=""; YEL=""; RST=""; fi
START=$$SECONDS

set -- $$VVP; for tool in "$$IVERILOG" "$$1"; do
  if ! command -v "$$tool" > /dev/null 2>&1; then echo "$${RED}ERROR: '$$tool' not found in PATH$${RST}"; exit 1; fi
done

echo "$$LINE"
echo "  RV32I regression"
echo "  testbench : $$TB   top : $$TOP"
echo "  tests     : $$TESTS   ($$CYCLES cycles each)"
echo "$$LINE"

echo "Compiling testbench ..."
if ! $$IVERILOG -g2012 -s "$$TOP" -o sim.vvp "$$TB" $$RTL_SRCS; then
  echo "  $${RED}COMPILE FAILED$${RST}"; exit 1
fi
echo "  $${GRN}compile OK$${RST}"
echo
echo "Starting simulation"
echo "$$THIN"
mkdir -p logs results

total=$$(echo $$TESTS | wc -w); n=0; passed=0; failed=""; sumc=0; sumi=0; rows=""

for t in $$TESTS; do
  n=$$((n+1))
  info="tests/test$${t}_info.txt"
  name=$$(sed -n 's/^name=//p' "$$info" 2>/dev/null | head -n1)
  endpc=$$(sed -n 's/^end_pc=//p' "$$info" 2>/dev/null | head -n1)
  instr=$$(sed -n 's/^instructions=//p' "$$info" 2>/dev/null | head -n1); instr=$${instr:-0}
  echo "Running test $$t  ($$n of $$total)  $$name"
  if [ ! -f "$$info" ]; then echo "  $${YEL}WARNING: $$info not found - no description / cycles / CPI report for this test$${RST}"; fi

  rm -f results.txt
  cp "tests/test$${t}_binary.bin" inst.bin
  $$VVP sim.vvp +RUN_CYCLES=$$CYCLES +RESULT_FILE=results.txt > "logs/test$${t}_sim.log" 2>&1

  # cycles until the program reaches its final spin loop (first time its PC shows up in the trace)
  cyc=$$(awk -v pc="$$endpc" '
    /^\[[0-9]+\] PC=0x[0-9A-Fa-f]+/ {
      t=$$1; gsub(/[\[\]]/,"",t); t=t+0
      p=toupper(substr($$0, index($$0,"PC=0x")+5, 8))
      if (per=="" && prev!="") per=t-prev
      prev=t
      if (p==toupper(pc)) { if (per>0) printf "%d", int(t/per); exit }
    }' "logs/test$${t}_sim.log" 2>/dev/null)
  cpi=""; if [ -n "$$cyc" ] && [ "$$instr" -gt 0 ]; then cpi=$$(awk -v c="$$cyc" -v i="$$instr" 'BEGIN{printf "%.2f", c/i}'); fi
  cyc_s=$${cyc:-n/a}; cpi_s=$${cpi:-n/a}

  status=FAIL
  if [ ! -f results.txt ]; then
    echo "  Test $$t: $${RED}FAIL$${RST}  (no results.txt produced)"
    echo "      log      : logs/test$${t}_sim.log"
  else
    cp results.txt "results/test$${t}_result.txt"
    if diff -q results.txt "tests/test$${t}_expected.txt" > /dev/null; then
      status=PASS; passed=$$((passed+1))
      echo "  Test $$t: $${GRN}PASS$${RST}   $$cyc_s cycles to finish, $$instr instructions, CPI $$cpi_s"
    else
      diff results.txt "tests/test$${t}_expected.txt" > "results/test$${t}_diff.txt"
      nd=$$(grep -c '^[<>]' "results/test$${t}_diff.txt")
      echo "  Test $$t: $${RED}FAIL$${RST}   $$nd line(s) differ"
      echo "      log      : logs/test$${t}_sim.log"
      echo "      got      : results/test$${t}_result.txt"
      echo "      expected : tests/test$${t}_expected.txt"
      echo "      diff     : results/test$${t}_diff.txt   (< got, > expected)"
    fi
  fi
  if [ "$$status" = PASS ]; then col=$$GRN; else col=$$RED; failed="$$failed $$t"; fi
  if [ "$$status" = PASS ] && [ -n "$$cyc" ]; then sumc=$$((sumc+cyc)); sumi=$$((sumi+instr)); fi
  rows="$$rows$$(printf '  %-5s ' "$$t")$${col}$$(printf '%-6s' "$$status")$${RST}$$(printf ' %7s %7s %6s  %s' "$$cyc_s" "$$instr" "$$cpi_s" "$$name")"$$'\n'
  echo
done

echo "$$LINE"
echo "  SUMMARY"
echo "$$THIN"
printf '  %-5s %-6s %7s %7s %6s  %s\n' Test Result Cycles Instrs CPI Description
printf '%s' "$$rows"
echo "$$THIN"
echo "  Passed : $$passed / $$total"
if [ -n "$$failed" ]; then echo "  Failed :$${RED}$$failed$${RST}"; fi
if [ "$$sumi" -gt 0 ]; then
  echo "  Total cycles to finish (passed)    : $$sumc"
  echo "  Total instructions (passed)        : $$sumi"
  echo "  Overall CPI                        : $$(awk -v c=$$sumc -v i=$$sumi 'BEGIN{printf "%.2f", c/i}')"
fi
echo "  Elapsed time                       : $$((SECONDS-START)) s"
echo "$$LINE"
if [ "$$passed" -ne "$$total" ]; then exit 1; fi
endef
