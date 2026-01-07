package models

// ScoreEntry represents a player's score submission
type ScoreEntry struct {
	UserID     string  `json:"userId"`
	GameID     string  `json:"gameId"`
	Score      float64 `json:"score"`
	TotalScore float64 `json:"totalScore"`
}

// LeaderboardEntry represents a player's position in the leaderboard
type LeaderboardEntry struct {
	UserID     string  `json:"userId"`
	GameID     string  `json:"gameId"`
	TotalScore float64 `json:"totalScore"`
	Rank       int64   `json:"rank"`
}

// UserRankResponse contains user's rank and surrounding players
type UserRankResponse struct {
	User     LeaderboardEntry   `json:"user"`
	Above    []LeaderboardEntry `json:"playersAbove"`
	Below    []LeaderboardEntry `json:"playersBelow"`
}
