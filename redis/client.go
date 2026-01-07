package redis

import (
	"context"
	"fmt"
	"strconv"

	"gaming-leaderboard/models"

	"github.com/go-redis/redis/v8"
)

type RedisClient struct {
	client *redis.Client
	ctx    context.Context
}

func NewRedisClient(addr string) *RedisClient {
	rdb := redis.NewClient(&redis.Options{
		Addr:     addr,
		Password: "",
		DB:       0,
	})

	return &RedisClient{
		client: rdb,
		ctx:    context.Background(),
	}
}

func (r *RedisClient) Ping() error {
	return r.client.Ping(r.ctx).Err()
}

func (r *RedisClient) Close() error {
	return r.client.Close()
}

// AddScore adds or updates a user's score in the leaderboard
func (r *RedisClient) AddScore(entry models.ScoreEntry) error {
	leaderboardKey := fmt.Sprintf("leaderboard:%s", entry.GameID)
	userKey := fmt.Sprintf("user:%s:%s", entry.GameID, entry.UserID)

	// Store user details
	err := r.client.HSet(r.ctx, userKey, map[string]interface{}{
		"userId":     entry.UserID,
		"gameId":     entry.GameID,
		"totalScore": entry.TotalScore,
	}).Err()
	if err != nil {
		return err
	}

	// Add to sorted set (leaderboard)
	return r.client.ZAdd(r.ctx, leaderboardKey, &redis.Z{
		Score:  entry.TotalScore,
		Member: entry.UserID,
	}).Err()
}

// GetTopScores retrieves the top N players from the leaderboard
func (r *RedisClient) GetTopScores(gameID string, limit int64) ([]models.LeaderboardEntry, error) {
	leaderboardKey := fmt.Sprintf("leaderboard:%s", gameID)

	// Get top scores in descending order
	results, err := r.client.ZRevRangeWithScores(r.ctx, leaderboardKey, 0, limit-1).Result()
	if err != nil {
		return nil, err
	}

	entries := make([]models.LeaderboardEntry, 0, len(results))
	for i, result := range results {
		entries = append(entries, models.LeaderboardEntry{
			UserID:     result.Member.(string),
			GameID:     gameID,
			TotalScore: result.Score,
			Rank:       int64(i + 1),
		})
	}

	return entries, nil
}

// GetUserRank retrieves a user's rank in the leaderboard
func (r *RedisClient) GetUserRank(gameID, userID string) (*models.LeaderboardEntry, error) {
	leaderboardKey := fmt.Sprintf("leaderboard:%s", gameID)

	// Get user's rank (0-indexed, descending order)
	rank, err := r.client.ZRevRank(r.ctx, leaderboardKey, userID).Result()
	if err != nil {
		return nil, err
	}

	// Get user's score
	score, err := r.client.ZScore(r.ctx, leaderboardKey, userID).Result()
	if err != nil {
		return nil, err
	}

	return &models.LeaderboardEntry{
		UserID:     userID,
		GameID:     gameID,
		TotalScore: score,
		Rank:       rank + 1, // Convert to 1-indexed
	}, nil
}

// GetUserWithSurrounding retrieves user's rank and 4 players above and below
func (r *RedisClient) GetUserWithSurrounding(gameID, userID string) (*models.UserRankResponse, error) {
	leaderboardKey := fmt.Sprintf("leaderboard:%s", gameID)

	// Get user's rank
	rank, err := r.client.ZRevRank(r.ctx, leaderboardKey, userID).Result()
	if err != nil {
		return nil, err
	}

	// Get user's score
	score, err := r.client.ZScore(r.ctx, leaderboardKey, userID).Result()
	if err != nil {
		return nil, err
	}

	userEntry := models.LeaderboardEntry{
		UserID:     userID,
		GameID:     gameID,
		TotalScore: score,
		Rank:       rank + 1,
	}

	// Get 4 players above
	var playersAbove []models.LeaderboardEntry
	startAbove := int64(0)
	if rank >= 4 {
		startAbove = rank - 4
	}
	endAbove := rank - 1
	if endAbove >= 0 {
		above, err := r.client.ZRevRangeWithScores(r.ctx, leaderboardKey, startAbove, endAbove).Result()
		if err != nil {
			return nil, err
		}
		for i, result := range above {
			playersAbove = append(playersAbove, models.LeaderboardEntry{
				UserID:     result.Member.(string),
				GameID:     gameID,
				TotalScore: result.Score,
				Rank:       startAbove + int64(i) + 1,
			})
		}
	}

	// Get 4 players below
	var playersBelow []models.LeaderboardEntry
	startBelow := rank + 1
	endBelow := rank + 4
	below, err := r.client.ZRevRangeWithScores(r.ctx, leaderboardKey, startBelow, endBelow).Result()
	if err != nil {
		return nil, err
	}
	for i, result := range below {
		playersBelow = append(playersBelow, models.LeaderboardEntry{
			UserID:     result.Member.(string),
			GameID:     gameID,
			TotalScore: result.Score,
			Rank:       startBelow + int64(i) + 1,
		})
	}

	return &models.UserRankResponse{
		User:  userEntry,
		Above: playersAbove,
		Below: playersBelow,
	}, nil
}

// GetAllScores retrieves all scores for a game (for testing)
func (r *RedisClient) GetAllScores(gameID string) ([]models.LeaderboardEntry, error) {
	leaderboardKey := fmt.Sprintf("leaderboard:%s", gameID)

	results, err := r.client.ZRevRangeWithScores(r.ctx, leaderboardKey, 0, -1).Result()
	if err != nil {
		return nil, err
	}

	entries := make([]models.LeaderboardEntry, 0, len(results))
	for i, result := range results {
		userID := result.Member.(string)
		entries = append(entries, models.LeaderboardEntry{
			UserID:     userID,
			GameID:     gameID,
			TotalScore: result.Score,
			Rank:       int64(i + 1),
		})
	}

	return entries, nil
}

// Helper function to convert string to int
func stringToInt(s string) int {
	val, _ := strconv.Atoi(s)
	return val
}
