param(
    [string]$Image = 'tasktracker:final-baseline',
    [ValidateRange(1, 1000)]
    [int]$RequestCount = 50,
    [ValidateRange(0, 60000)]
    [int]$MaxP95Ms = 500
)

$ErrorActionPreference = 'Stop'
$container = "tasktracker-perf-$PID"
$started = $false

try {
    # Let Docker pick a free port on this workstation.
    docker run --rm -d --name $container -p '127.0.0.1::8080' $Image | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not start the test container.' }
    $started = $true

    $binding = docker port $container '8080/tcp'
    if ($LASTEXITCODE -ne 0 -or $binding -notmatch '^127\.0\.0\.1:(\d+)$') {
        throw 'Could not find the test container port.'
    }
    $url = "http://${binding}/TaskServlet"

    # Wait for Tomcat before measuring request times.
    $ready = $false
    for ($attempt = 1; $attempt -le 15; $attempt++) {
        try {
            $response = Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 2
            if ($response.StatusCode -eq 200) { $ready = $true; break }
        } catch {
            Start-Sleep -Seconds 1
        }
    }
    if (-not $ready) { throw "TaskTracker did not become ready at $url." }

    $failures = 0
    $times = @(
        for ($request = 1; $request -le $RequestCount; $request++) {
            $timer = [System.Diagnostics.Stopwatch]::StartNew()
            try {
                $response = Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 5
                if ($response.StatusCode -ne 200) { throw "HTTP $($response.StatusCode)" }
                $timer.Elapsed.TotalMilliseconds
            } catch {
                $failures++
                Write-Warning "Request ${request} failed: $_"
            }
        }
    )

    Write-Host "Image: $Image"
    Write-Host "Requests: $RequestCount | Failed: $failures"
    if ($times.Count -eq 0) { throw 'No requests succeeded.' }

    $sorted = @($times | Sort-Object)
    $p95 = $sorted[([int][Math]::Ceiling(0.95 * $sorted.Count)) - 1]
    Write-Host ('95th percentile: {0:F2} ms | Limit: {1} ms' -f $p95, $MaxP95Ms)

    if ($failures -gt 0 -or $p95 -gt $MaxP95Ms) {
        throw 'Performance check FAILED.'
    }
    Write-Host 'Performance check PASSED.'
} finally {
    if ($started) { docker stop $container | Out-Null }
}