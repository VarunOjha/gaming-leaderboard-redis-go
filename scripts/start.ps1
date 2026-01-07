# Gaming Leaderboard Startup Script
# This script starts the Redis cache and API backend Docker containers

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Gaming Leaderboard - Startup Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if Docker is running
Write-Host "Checking Docker status..." -ForegroundColor Yellow
try {
    $dockerStatus = docker info 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Docker is not running. Please start Docker Desktop and try again." -ForegroundColor Red
        exit 1
    }
    Write-Host " Docker is running" -ForegroundColor Green
}
catch {
    Write-Host "ERROR: Docker is not installed or not accessible." -ForegroundColor Red
    exit 1
}

Write-Host ""

# Stop and remove existing containers
Write-Host "Cleaning up existing containers..." -ForegroundColor Yellow
docker-compose down 2>$null
Write-Host " Cleanup complete" -ForegroundColor Green
Write-Host ""

# Build and start containers
Write-Host "Building and starting containers..." -ForegroundColor Yellow
Write-Host "This may take a few minutes on first run..." -ForegroundColor Gray
docker-compose up -d --build

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to start containers" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Wait for services to be ready
Write-Host "Waiting for services to be ready..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

# Check Redis status
Write-Host ""
Write-Host "Checking Redis status..." -ForegroundColor Yellow
$redisRunning = docker ps --filter "name=gaming-leaderboard-redis" --filter "status=running" --format "{{.Names}}"
if ($redisRunning -eq "gaming-leaderboard-redis") {
    Write-Host " Redis is running" -ForegroundColor Green
    
    # Test Redis connection
    $redisTest = docker exec gaming-leaderboard-redis redis-cli ping 2>&1
    if ($redisTest -eq "PONG") {
        Write-Host " Redis is responding to commands" -ForegroundColor Green
    }
    else {
        Write-Host " Redis container is running but not responding" -ForegroundColor Yellow
    }
}
else {
    Write-Host " Redis failed to start" -ForegroundColor Red
}

# Check API status
Write-Host ""
Write-Host "Checking API status..." -ForegroundColor Yellow
$apiRunning = docker ps --filter "name=gaming-leaderboard-api" --filter "status=running" --format "{{.Names}}"
if ($apiRunning -eq "gaming-leaderboard-api") {
    Write-Host " API is running" -ForegroundColor Green
    
    # Wait a bit more for API to fully initialize
    Start-Sleep -Seconds 3
    
    # Test API health endpoint
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8080/health" -UseBasicParsing -TimeoutSec 10
        if ($response.StatusCode -eq 200) {
            Write-Host " API health check passed" -ForegroundColor Green
            $healthData = $response.Content | ConvertFrom-Json
            Write-Host "  Status: $($healthData.status)" -ForegroundColor Gray
            Write-Host "  Redis: $($healthData.redis)" -ForegroundColor Gray
        }
    }
    catch {
        Write-Host " API is running but health check failed" -ForegroundColor Yellow
        Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Gray
    }
}
else {
    Write-Host " API failed to start" -ForegroundColor Red
}

# Display container logs
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Container Status:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
docker-compose ps

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Services Ready!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "API URL:    http://localhost:8080" -ForegroundColor White
Write-Host "Redis URL:  localhost:6379" -ForegroundColor White
Write-Host ""
Write-Host "Available Endpoints:" -ForegroundColor Yellow
Write-Host "  GET  /health              - Health check" -ForegroundColor Gray
Write-Host "  POST /scores              - Submit a score" -ForegroundColor Gray
Write-Host "  GET  /scores?gameId=...   - Get all scores" -ForegroundColor Gray
Write-Host "  GET  /scores/{userid}?gameId=... - Get user rank & nearby players" -ForegroundColor Gray
Write-Host "  GET  /top/scores?gameId=... - Get top 10 players" -ForegroundColor Gray
Write-Host ""
Write-Host "To view logs:" -ForegroundColor Yellow
Write-Host "  docker-compose logs -f" -ForegroundColor Gray
Write-Host ""
Write-Host "To stop services:" -ForegroundColor Yellow
Write-Host "  docker-compose down" -ForegroundColor Gray
Write-Host ""
