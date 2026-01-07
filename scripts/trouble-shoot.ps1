# Gaming Leaderboard Troubleshooting Script
# This script checks the health and status of all services

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Gaming Leaderboard - Troubleshoot" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$hasIssues = $false

# 1. Check Docker Desktop
Write-Host "[1/6] Checking Docker Desktop..." -ForegroundColor Yellow
try {
    $dockerInfo = docker info 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host " Docker Desktop is running" -ForegroundColor Green
    }
    else {
        Write-Host " Docker Desktop is NOT running" -ForegroundColor Red
        Write-Host "  Action: Start Docker Desktop and wait for it to fully initialize" -ForegroundColor Yellow
        $hasIssues = $true
    }
}
catch {
    Write-Host " Docker Desktop is not installed or not accessible" -ForegroundColor Red
    Write-Host "  Action: Install Docker Desktop from https://www.docker.com/products/docker-desktop/" -ForegroundColor Yellow
    $hasIssues = $true
}

Write-Host ""

# 2. Check if containers exist
Write-Host "[2/6] Checking if containers exist..." -ForegroundColor Yellow
$redisContainer = docker ps -a --filter "name=gaming-leaderboard-redis" --format "{{.Names}}"
$apiContainer = docker ps -a --filter "name=gaming-leaderboard-api" --format "{{.Names}}"

if ($redisContainer -eq "gaming-leaderboard-redis") {
    Write-Host " Redis container exists" -ForegroundColor Green
}
else {
    Write-Host " Redis container does not exist" -ForegroundColor Red
    Write-Host "  Action: Run .\scripts\start.ps1 to create containers" -ForegroundColor Yellow
    $hasIssues = $true
}

if ($apiContainer -eq "gaming-leaderboard-api") {
    Write-Host " API container exists" -ForegroundColor Green
}
else {
    Write-Host " API container does not exist" -ForegroundColor Red
    Write-Host "  Action: Run .\scripts\start.ps1 to create containers" -ForegroundColor Yellow
    $hasIssues = $true
}

Write-Host ""

# 3. Check container running status
Write-Host "[3/6] Checking container running status..." -ForegroundColor Yellow
$redisRunning = docker ps --filter "name=gaming-leaderboard-redis" --filter "status=running" --format "{{.Names}}"
$apiRunning = docker ps --filter "name=gaming-leaderboard-api" --filter "status=running" --format "{{.Names}}"

if ($redisRunning -eq "gaming-leaderboard-redis") {
    $redisStatus = docker inspect gaming-leaderboard-redis --format "{{.State.Status}}"
    Write-Host " Redis container is running (Status: $redisStatus)" -ForegroundColor Green
}
else {
    $redisStatus = docker inspect gaming-leaderboard-redis --format "{{.State.Status}}" 2>$null
    if ($redisStatus) {
        Write-Host " Redis container exists but is NOT running (Status: $redisStatus)" -ForegroundColor Red
        Write-Host "  Action: Run docker start gaming-leaderboard-redis or .\scripts\start.ps1" -ForegroundColor Yellow
    }
    else {
        Write-Host " Redis container not found" -ForegroundColor Red
    }
    $hasIssues = $true
}

if ($apiRunning -eq "gaming-leaderboard-api") {
    $apiStatus = docker inspect gaming-leaderboard-api --format "{{.State.Status}}"
    Write-Host " API container is running (Status: $apiStatus)" -ForegroundColor Green
}
else {
    $apiStatus = docker inspect gaming-leaderboard-api --format "{{.State.Status}}" 2>$null
    if ($apiStatus) {
        Write-Host " API container exists but is NOT running (Status: $apiStatus)" -ForegroundColor Red
        Write-Host "  Action: Run docker start gaming-leaderboard-api or .\scripts\start.ps1" -ForegroundColor Yellow
    }
    else {
        Write-Host " API container not found" -ForegroundColor Red
    }
    $hasIssues = $true
}

Write-Host ""

# 4. Check Redis connectivity
Write-Host "[4/6] Testing Redis connectivity..." -ForegroundColor Yellow
if ($redisRunning -eq "gaming-leaderboard-redis") {
    try {
        $redisPing = docker exec gaming-leaderboard-redis redis-cli ping 2>&1
        if ($redisPing -eq "PONG") {
            Write-Host " Redis is responding to commands" -ForegroundColor Green
        }
        else {
            Write-Host " Redis is not responding (Response: $redisPing)" -ForegroundColor Red
            Write-Host "  Action: Check Redis logs with docker logs gaming-leaderboard-redis" -ForegroundColor Yellow
            $hasIssues = $true
        }
    }
    catch {
        Write-Host " Failed to connect to Redis" -ForegroundColor Red
        Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Gray
        $hasIssues = $true
    }
}
else {
    Write-Host " Skipped - Redis container not running" -ForegroundColor Gray
}

Write-Host ""

# 5. Check API health endpoint
Write-Host "[5/6] Testing API health endpoint..." -ForegroundColor Yellow
if ($apiRunning -eq "gaming-leaderboard-api") {
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8080/health" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        if ($response.StatusCode -eq 200) {
            $healthData = $response.Content | ConvertFrom-Json
            Write-Host " API health check passed" -ForegroundColor Green
            Write-Host "  Status: $($healthData.status)" -ForegroundColor Gray
            Write-Host "  Redis: $($healthData.redis)" -ForegroundColor Gray
        }
        else {
            Write-Host " API returned status code: $($response.StatusCode)" -ForegroundColor Red
            $hasIssues = $true
        }
    }
    catch {
        Write-Host " API health check failed" -ForegroundColor Red
        Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Gray
        Write-Host "  Action: Check API logs with docker logs gaming-leaderboard-api" -ForegroundColor Yellow
        $hasIssues = $true
    }
}
else {
    Write-Host " Skipped - API container not running" -ForegroundColor Gray
}

Write-Host ""

# 6. Check port availability
Write-Host "[6/6] Checking port availability..." -ForegroundColor Yellow
$port8080 = Get-NetTCPConnection -LocalPort 8080 -ErrorAction SilentlyContinue
$port6379 = Get-NetTCPConnection -LocalPort 6379 -ErrorAction SilentlyContinue

if ($port8080) {
    $process8080 = Get-Process -Id $port8080[0].OwningProcess -ErrorAction SilentlyContinue
    Write-Host " Port 8080 is in use by: $($process8080.ProcessName) (PID: $($process8080.Id))" -ForegroundColor Green
}
else {
    Write-Host " Port 8080 is not in use" -ForegroundColor Yellow
    if ($apiRunning -ne "gaming-leaderboard-api") {
        Write-Host "  This is expected since API container is not running" -ForegroundColor Gray
    }
}

if ($port6379) {
    $process6379 = Get-Process -Id $port6379[0].OwningProcess -ErrorAction SilentlyContinue
    Write-Host " Port 6379 is in use by: $($process6379.ProcessName) (PID: $($process6379.Id))" -ForegroundColor Green
}
else {
    Write-Host " Port 6379 is not in use" -ForegroundColor Yellow
    if ($redisRunning -ne "gaming-leaderboard-redis") {
        Write-Host "  This is expected since Redis container is not running" -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Detailed Container Information" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
docker ps -a --filter "name=gaming-leaderboard" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan

if ($hasIssues) {
    Write-Host " Issues Detected" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Common Solutions:" -ForegroundColor Yellow
    Write-Host "  1. Restart services: .\scripts\start.ps1" -ForegroundColor White
    Write-Host "  2. View API logs: docker logs gaming-leaderboard-api" -ForegroundColor White
    Write-Host "  3. View Redis logs: docker logs gaming-leaderboard-redis" -ForegroundColor White
    Write-Host "  4. Stop services: docker-compose down" -ForegroundColor White
    Write-Host "  5. Rebuild: docker-compose up -d --build --force-recreate" -ForegroundColor White
    Write-Host ""
}
else {
    Write-Host " All Systems Operational" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Services are healthy and ready to use!" -ForegroundColor Green
    Write-Host "API URL: http://localhost:8080" -ForegroundColor White
    Write-Host ""
}

Write-Host "For real-time logs, run:" -ForegroundColor Yellow
Write-Host "  docker-compose logs -f" -ForegroundColor Gray
Write-Host ""
