package handlers

import (
	"encoding/json"
	"fmt"
	"net/http"

	"gaming-leaderboard/models"
	"gaming-leaderboard/redis"

	"github.com/gorilla/mux"
)

type Handler struct {
	redisClient *redis.RedisClient
}

func NewHandler(redisClient *redis.RedisClient) *Handler {
	return &Handler{
		redisClient: redisClient,
	}
}

// PostScore handles POST /scores - Submit a user's score
func (h *Handler) PostScore(w http.ResponseWriter, r *http.Request) {
	var entry models.ScoreEntry
	if err := json.NewDecoder(r.Body).Decode(&entry); err != nil {
		respondWithError(w, http.StatusBadRequest, "Invalid request payload")
		return
	}

	// Validate required fields
	if entry.UserID == "" || entry.GameID == "" {
		respondWithError(w, http.StatusBadRequest, "userId and gameId are required")
		return
	}

	// Add score to leaderboard
	if err := h.redisClient.AddScore(entry); err != nil {
		respondWithError(w, http.StatusInternalServerError, fmt.Sprintf("Failed to add score: %v", err))
		return
	}

	respondWithJSON(w, http.StatusCreated, map[string]interface{}{
		"message": "Score added successfully",
		"data":    entry,
	})
}

// GetTopScores handles GET /top/scores - Get top 10 players
func (h *Handler) GetTopScores(w http.ResponseWriter, r *http.Request) {
	gameID := r.URL.Query().Get("gameId")
	if gameID == "" {
		respondWithError(w, http.StatusBadRequest, "gameId query parameter is required")
		return
	}

	scores, err := h.redisClient.GetTopScores(gameID, 10)
	if err != nil {
		respondWithError(w, http.StatusInternalServerError, fmt.Sprintf("Failed to get top scores: %v", err))
		return
	}

	respondWithJSON(w, http.StatusOK, map[string]interface{}{
		"gameId":   gameID,
		"topCount": 10,
		"data":     scores,
	})
}

// GetAllScores handles GET /scores - Get all scores for a game
func (h *Handler) GetAllScores(w http.ResponseWriter, r *http.Request) {
	gameID := r.URL.Query().Get("gameId")
	if gameID == "" {
		respondWithError(w, http.StatusBadRequest, "gameId query parameter is required")
		return
	}

	scores, err := h.redisClient.GetAllScores(gameID)
	if err != nil {
		respondWithError(w, http.StatusInternalServerError, fmt.Sprintf("Failed to get scores: %v", err))
		return
	}

	respondWithJSON(w, http.StatusOK, map[string]interface{}{
		"gameId": gameID,
		"count":  len(scores),
		"data":   scores,
	})
}

// GetUserScore handles GET /scores/{userid} - Get user's rank and surrounding players
func (h *Handler) GetUserScore(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	userID := vars["userid"]

	gameID := r.URL.Query().Get("gameId")
	if gameID == "" {
		respondWithError(w, http.StatusBadRequest, "gameId query parameter is required")
		return
	}

	result, err := h.redisClient.GetUserWithSurrounding(gameID, userID)
	if err != nil {
		respondWithError(w, http.StatusNotFound, fmt.Sprintf("User not found: %v", err))
		return
	}

	respondWithJSON(w, http.StatusOK, result)
}

// HealthCheck handles GET /health - Health check endpoint
func (h *Handler) HealthCheck(w http.ResponseWriter, r *http.Request) {
	if err := h.redisClient.Ping(); err != nil {
		respondWithError(w, http.StatusServiceUnavailable, "Redis connection failed")
		return
	}

	respondWithJSON(w, http.StatusOK, map[string]string{
		"status": "healthy",
		"redis":  "connected",
	})
}

// Helper functions
func respondWithError(w http.ResponseWriter, code int, message string) {
	respondWithJSON(w, code, map[string]string{"error": message})
}

func respondWithJSON(w http.ResponseWriter, code int, payload interface{}) {
	response, _ := json.Marshal(payload)
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	w.Write(response)
}
