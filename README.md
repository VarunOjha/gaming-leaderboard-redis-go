# Gaming Leaderboard - Redis Go Backend

A real-time gaming leaderboard system built with Go and Redis, containerized with Docker. This project provides a high-performance backend API for managing game scores and leaderboards using Redis sorted sets.

## Features

- **Real-time Leaderboard**: Instant score updates and rankings
- **Redis-powered**: Leverages Redis sorted sets for efficient leaderboard operations
- **RESTful API**: Clean and intuitive API endpoints
- **Docker Support**: Fully containerized for easy deployment
- **No Persistent Storage**: Redis serves as the only data store (in-memory)
- **Fast Queries**: Get top players, user ranks, and surrounding players efficiently

## Architecture

- **Backend**: Go (Golang) with Gorilla Mux router
- **Cache/Database**: Redis 7 (Alpine)
- **Containerization**: Docker & Docker Compose
- **Deployment**: PowerShell scripts for Windows

## Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed and running
- PowerShell (Windows) or any shell for running scripts
- (Optional) Go 1.21+ for local development

## Quick Start

### 1. Clone or Navigate to the Project

```powershell
cd "c:\Users\Varun Ojha\Documents\Projects\gaming-leaderboard-redis-go"
```

### 2. Start the Services

Run the startup script to build and launch both Redis and the API:

```powershell
.\scripts\start.ps1
```

This script will:
- Check Docker status
- Clean up existing containers
- Build the Go API Docker image
- Start Redis and API containers
- Verify both services are healthy
- Display service URLs and available endpoints

### 3. Verify Services

The API will be available at: `http://localhost:8080`

Test the health endpoint:
```powershell
curl http://localhost:8080/health
```

Expected response:
```json
{
  "status": "healthy",
  "redis": "connected"
}
```

## API Endpoints

### 1. Health Check
```http
GET /health
```

**Response:**
```json
{
  "status": "healthy",
  "redis": "connected"
}
```

---

### 2. Submit Score
```http
POST /scores
```

**Request Body:**
```json
{
  "userId": "user123",
  "gameId": "game001",
  "score": 1500,
  "totalScore": 15000
}
```

**Response:**
```json
{
  "message": "Score added successfully",
  "data": {
    "userId": "user123",
    "gameId": "game001",
    "score": 1500,
    "totalScore": 15000
  }
}
```

---

### 3. Get All Scores
```http
GET /scores?gameId=game001
```

**Response:**
```json
{
  "gameId": "game001",
  "count": 15,
  "data": [
    {
      "userId": "user123",
      "gameId": "game001",
      "totalScore": 15000,
      "rank": 1
    },
    ...
  ]
}
```

---

### 4. Get User Rank with Surrounding Players
```http
GET /scores/{userid}?gameId=game001
```

**Example:**
```http
GET /scores/user123?gameId=game001
```

**Response:**
```json
{
  "user": {
    "userId": "user123",
    "gameId": "game001",
    "totalScore": 15000,
    "rank": 5
  },
  "playersAbove": [
    {
      "userId": "user101",
      "gameId": "game001",
      "totalScore": 18000,
      "rank": 1
    },
    ...
  ],
  "playersBelow": [
    {
      "userId": "user456",
      "gameId": "game001",
      "totalScore": 14500,
      "rank": 6
    },
    ...
  ]
}
```

Returns the user's rank along with up to 4 players above and 4 players below.

---

### 5. Get Top 10 Players
```http
GET /top/scores?gameId=game001
```

**Response:**
```json
{
  "gameId": "game001",
  "topCount": 10,
  "data": [
    {
      "userId": "user101",
      "gameId": "game001",
      "totalScore": 25000,
      "rank": 1
    },
    {
      "userId": "user202",
      "gameId": "game001",
      "totalScore": 23000,
      "rank": 2
    },
    ...
  ]
}
```

## Example Usage

### Using cURL

**Submit a score:**
```bash
curl -X POST http://localhost:8080/scores \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "player1",
    "gameId": "game001",
    "score": 500,
    "totalScore": 5000
  }'
```

**Get top 10:**
```bash
curl "http://localhost:8080/top/scores?gameId=game001"
```

**Get user rank:**
```bash
curl "http://localhost:8080/scores/player1?gameId=game001"
```

### Using PowerShell

**Submit a score:**
```powershell
$body = @{
    userId = "player1"
    gameId = "game001"
    score = 500
    totalScore = 5000
} | ConvertTo-Json

Invoke-RestMethod -Uri "http://localhost:8080/scores" -Method POST -Body $body -ContentType "application/json"
```

**Get top 10:**
```powershell
Invoke-RestMethod -Uri "http://localhost:8080/top/scores?gameId=game001"
```

## Project Structure

```
gaming-leaderboard-redis-go/
├── handlers/
│   └── handlers.go          # HTTP request handlers
├── models/
│   └── models.go            # Data models
├── redis/
│   └── client.go            # Redis client and operations
├── scripts/
│   ├── start.ps1            # Startup script
│   └── stop.ps1             # Stop script
├── Prompts/
│   └── project-prompt.txt   # Original project requirements
├── main.go                  # Application entry point
├── go.mod                   # Go module dependencies
├── go.sum                   # Go dependencies checksums
├── Dockerfile               # Docker image definition
├── docker-compose.yml       # Docker services configuration
├── .gitignore              # Git ignore rules
└── README.md               # This file
```

## Docker Commands

### View Logs
```powershell
docker-compose logs -f
```

### View API logs only
```powershell
docker-compose logs -f api
```

### View Redis logs only
```powershell
docker-compose logs -f redis
```

### Stop Services
```powershell
.\scripts\stop.ps1
# or
docker-compose down
```

### Restart Services
```powershell
docker-compose restart
```

### Rebuild and Restart
```powershell
docker-compose up -d --build
```

## Development

### Local Development (without Docker)

1. **Install Go 1.21+**

2. **Start Redis locally:**
```powershell
docker run -d -p 6379:6379 redis:7-alpine
```

3. **Set environment variables:**
```powershell
$env:REDIS_ADDR = "localhost:6379"
$env:PORT = "8080"
```

4. **Run the application:**
```powershell
go run main.go
```

### Running Tests

```powershell
go test ./...
```

## Data Model

### ScoreEntry
- `userId` (string): Unique user identifier
- `gameId` (string): Game identifier
- `score` (float64): Individual score for this submission
- `totalScore` (float64): User's total/cumulative score

### LeaderboardEntry
- `userId` (string): User identifier
- `gameId` (string): Game identifier
- `totalScore` (float64): Total score
- `rank` (int64): User's current rank (1-based)

## Redis Data Structure

The leaderboard uses Redis Sorted Sets:

- **Key Pattern**: `leaderboard:{gameId}`
- **Members**: User IDs
- **Scores**: Total scores
- **Sorted**: By score in descending order

Additional user data is stored in Redis hashes:
- **Key Pattern**: `user:{gameId}:{userId}`

## Performance Considerations

- **Redis Sorted Sets** provide O(log N) complexity for most operations
- **Rankings** are computed in real-time
- **No persistent storage** - all data is in-memory (Redis)
- **Horizontal scaling** can be achieved by sharding games across Redis instances

## Troubleshooting

### Docker not running
```
ERROR: Docker is not running. Please start Docker Desktop and try again.
```
**Solution**: Start Docker Desktop and wait for it to fully initialize.

### Port already in use
```
Error: bind: address already in use
```
**Solution**: Stop any services using ports 8080 or 6379, or modify the ports in `docker-compose.yml`.

### API not responding
**Solution**: Check logs with `docker-compose logs api` to see error messages.

### Redis connection failed
**Solution**: Ensure Redis container is running with `docker ps` and check logs with `docker-compose logs redis`.

## Future Enhancements

- [ ] Add persistent storage option (PostgreSQL/MongoDB)
- [ ] Implement authentication and authorization
- [ ] Add rate limiting
- [ ] Support for multiple game types
- [ ] WebSocket support for real-time updates
- [ ] Metrics and monitoring (Prometheus/Grafana)
- [ ] Automated tests and CI/CD pipeline

## License

This project is open source and available for educational and commercial use.

## Author

Created as a high-performance gaming leaderboard solution using Go and Redis.
