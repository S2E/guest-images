# After a logon, Windows 10 starts the shell, the search UI, etc. S2E would
# repeat this work in every path if the snapshot was taken before it is done.
# This script waits until the CPU and the disk are idle for a while. The time
# must cover the short breaks between the programs that start after a logon.

$maxSeconds = 180
$idleSeconds = 15
$minIdlePercent = 90

$cpu = New-Object System.Diagnostics.PerformanceCounter("Processor", "% Idle Time", "_Total")
$disk = New-Object System.Diagnostics.PerformanceCounter("PhysicalDisk", "% Idle Time", "_Total")

# The first value of a counter is always 0.
[void] $cpu.NextValue()
[void] $disk.NextValue()

$start = Get-Date
$idle = 0
do {
    Start-Sleep -Seconds 1
    # Read both counters each time, so that they cover the same period.
    $c = $cpu.NextValue()
    $d = $disk.NextValue()
    if ($c -ge $minIdlePercent -and $d -ge $minIdlePercent) {
        $idle++
    } else {
        $idle = 0
    }
    $elapsed = [int] ((Get-Date) - $start).TotalSeconds
} while ($idle -lt $idleSeconds -and $elapsed -lt $maxSeconds)

if ($idle -ge $idleSeconds) {
    Write-Output "The guest is idle after $elapsed seconds"
} else {
    Write-Output "The guest is still busy after $elapsed seconds (CPU idle: $c %, disk idle: $d %)"
}
