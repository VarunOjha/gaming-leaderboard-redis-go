# Gaming Leaderboard - Stop Script
# This script stops the Docker containers

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Gaming Leaderboard - Stop Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Stopping containers..." -ForegroundColor Yellow
docker-compose down

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✓ All containers stopped successfully" -ForegroundColor Green
} else {
    Write-Host ""
    Write-Host "⚠ Error stopping containers" -ForegroundColor Yellow
}

Write-Host ""
