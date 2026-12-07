# ============================================================================
# RV32I regression for Windows PowerShell (no make needed).
#   .\run_tests.ps1                      compile once, run tests A..G, status after each
#   .\run_tests.ps1 -Tests C             run only test C
#   .\run_tests.ps1 -Cycles 1200         change cycles per test
#   .\run_tests.ps1 -RtlSrcs a.sv,b.sv   extra files for the compile line (normally not needed)
# Run it from the folder you normally compile in (copy the tests\ folder there).
# If PowerShell blocks scripts:  powershell -ExecutionPolicy Bypass -File .\run_tests.ps1
# The Linux Makefile prints the same messages.
# ============================================================================
param(
    [string]$TB        = "five_stage_tb.sv",
    [string]$Top       = "proj_testbench",
    [string[]]$RtlSrcs = @(),
    [int]$Cycles       = 1000,
    [string[]]$Tests   = @("A","B","C","D","E","F","G")
)

$LINE = "=" * 58
$THIN = "-" * 58
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$inv = [System.Globalization.CultureInfo]::InvariantCulture

# tests\testX_info.txt holds: name=..., end_pc=..., instructions=...
function Read-Info([string]$path) {
    $h = @{ name = ""; end_pc = ""; instructions = "0" }
    if (Test-Path $path) {
        foreach ($l in (Get-Content $path)) {
            if ($l -match '^\s*(\w+)\s*=\s*(.*?)\s*$') { $h[$Matches[1]] = $Matches[2] }
        }
    }
    return $h
}

# cycles until the program reaches its final spin loop (first time its PC shows up in the trace)
function Get-FinishCycles([string]$log, [string]$endPc) {
    if (-not (Test-Path $log) -or [string]::IsNullOrEmpty($endPc)) { return $null }
    $prev = $null; $period = $null
    foreach ($l in (Get-Content $log)) {
        if ($l -match '^\[(\d+)\]\s+PC=0x([0-9A-Fa-f]{8})') {
            $time = [int64]$Matches[1]
            $pc   = $Matches[2].ToUpper()
            if ($null -ne $prev -and $null -eq $period) { $period = $time - $prev }
            $prev = $time
            if ($pc -eq $endPc.ToUpper()) {
                if ($period -gt 0) { return [int][math]::Floor($time / $period) }
                return $null
            }
        }
    }
    return $null
}

Write-Host $LINE
Write-Host "  RV32I regression"
Write-Host ("  testbench : {0}   top : {1}" -f $TB, $Top)
Write-Host ("  tests     : {0}   ({1} cycles each)" -f ($Tests -join " "), $Cycles)
Write-Host $LINE

foreach ($tool in @("iverilog", "vvp")) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        Write-Host "ERROR: '$tool' not found in PATH" -ForegroundColor Red
        exit 1
    }
}

# ---- compile once ----
Write-Host "Compiling testbench ..."
& iverilog -g2012 -s $Top -o sim.vvp $TB @RtlSrcs
if ($LASTEXITCODE -ne 0) { Write-Host "  COMPILE FAILED" -ForegroundColor Red; exit 1 }
Write-Host "  compile OK" -ForegroundColor Green
Write-Host ""

# ---- run tests one after another ----
Write-Host "Starting simulation"
Write-Host $THIN
New-Item -ItemType Directory -Force -Path logs, results | Out-Null

$results = @()
$idx = 0
foreach ($t in $Tests) {
    $idx++
    $info = Read-Info "tests\test${t}_info.txt"
    $exp  = "tests\test${t}_expected.txt"
    $log  = "logs\test${t}_sim.log"
    Write-Host ("Running test {0}  ({1} of {2})  {3}" -f $t, $idx, $Tests.Count, $info.name)

    Remove-Item -Force -ErrorAction SilentlyContinue results.txt   # never compare a stale file
    Copy-Item -Force "tests\test${t}_binary.bin" inst.bin           # the file the testbench reads
    & vvp sim.vvp "+RUN_CYCLES=$Cycles" "+RESULT_FILE=results.txt" 2>&1 | Out-File -Encoding ascii $log

    $instr = [int]$info.instructions
    $cyc = Get-FinishCycles $log $info.end_pc
    $cpi = $null
    if ($null -ne $cyc -and $instr -gt 0) { $cpi = [math]::Round($cyc / $instr, 2) }
    $cycS = if ($null -ne $cyc) { "$cyc" } else { "n/a" }
    $cpiS = if ($null -ne $cpi) { $cpi.ToString("0.00", $inv) } else { "n/a" }
    $status = "FAIL"

    if (-not (Test-Path results.txt)) {
        Write-Host "  Test ${t}: FAIL  (no results.txt produced)" -ForegroundColor Red
        Write-Host "      log      : $log"
    } else {
        Copy-Item -Force results.txt "results\test${t}_result.txt"
        $got  = @(Get-Content results.txt | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })
        $want = @(Get-Content $exp        | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })
        $same = ($got.Count -eq $want.Count)
        if ($same) {
            for ($i = 0; $i -lt $got.Count; $i++) {
                if ($got[$i] -ne $want[$i]) { $same = $false; break }
            }
        }
        if ($same) {
            $status = "PASS"
            Write-Host ("  Test {0}: PASS   {1} cycles to finish, {2} instructions, CPI {3}" -f $t, $cycS, $instr, $cpiS) -ForegroundColor Green
        } else {
            # full diff goes to a file (< got, > expected); the console only shows where to look
            $diffLines = @(Compare-Object $got $want | ForEach-Object {
                $sign = if ($_.SideIndicator -eq "<=") { "<" } else { ">" }
                "$sign $($_.InputObject)"
            })
            $diffLines | Out-File -Encoding ascii "results\test${t}_diff.txt"
            Write-Host ("  Test {0}: FAIL   {1} line(s) differ" -f $t, $diffLines.Count) -ForegroundColor Red
            Write-Host "      log      : $log"
            Write-Host "      got      : results\test${t}_result.txt"
            Write-Host "      expected : $exp"
            Write-Host "      diff     : results\test${t}_diff.txt   (< got, > expected)"
        }
    }
    $results += [pscustomobject]@{ Test = $t; Status = $status; Cycles = $cyc; Instr = $instr; Cpi = $cpiS; Name = $info.name }
    Write-Host ""
}

# ---- summary ----
$passed   = @($results | Where-Object { $_.Status -eq "PASS" })
$failed   = @($results | Where-Object { $_.Status -ne "PASS" })
$sumC = 0; $sumI = 0
foreach ($r in $passed) { if ($null -ne $r.Cycles) { $sumC += $r.Cycles; $sumI += $r.Instr } }

Write-Host $LINE
Write-Host "  SUMMARY"
Write-Host $THIN
Write-Host ("  {0,-5} {1,-6} {2,7} {3,7} {4,6}  {5}" -f "Test", "Result", "Cycles", "Instrs", "CPI", "Description")
foreach ($r in $results) {
    $c = if ($null -ne $r.Cycles) { "$($r.Cycles)" } else { "n/a" }
    $color = if ($r.Status -eq "PASS") { "Green" } else { "Red" }
    Write-Host ("  {0,-5} " -f $r.Test) -NoNewline
    Write-Host ("{0,-6}" -f $r.Status) -ForegroundColor $color -NoNewline
    Write-Host (" {0,7} {1,7} {2,6}  {3}" -f $c, $r.Instr, $r.Cpi, $r.Name)
}
Write-Host $THIN
Write-Host ("  Passed : {0} / {1}" -f $passed.Count, $results.Count)
if ($failed.Count -gt 0) { Write-Host ("  Failed : {0}" -f (($failed | ForEach-Object { $_.Test }) -join " ")) -ForegroundColor Red }
if ($sumI -gt 0) {
    Write-Host ("  Total cycles to finish (passed)    : {0}" -f $sumC)
    Write-Host ("  Total instructions (passed)        : {0}" -f $sumI)
    Write-Host ("  Overall CPI                        : {0}" -f ([math]::Round($sumC / $sumI, 2)).ToString("0.00", $inv))
}
Write-Host ("  Elapsed time                       : {0:N0} s" -f $sw.Elapsed.TotalSeconds)
Write-Host $LINE
if ($failed.Count -gt 0) { exit 1 }