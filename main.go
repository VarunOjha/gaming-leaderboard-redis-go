package main

import (
	"fmt"
	"log"
	"net/http"
	"os"

	"gaming-leaderboard/handlers"
	"gaming-leaderboard/redis"

	"github.com/gorilla/mux"
)

func main() {
	// Get Redis address from environment variable or use default
	redisAddr := os.Getenv("REDIS_ADDR")
	if redisAddr == "" {
		redisAddr = "redis:6379"
	}

	// Initialize Redis client
	redisClient := redis.NewRedisClient(redisAddr)
	defer redisClient.Close()

	// Test Redis connection
	if err := redisClient.Ping(); err != nil {
		log.Fatalf("Failed to connect to Redis: %v", err)
	}
	log.Println("Successfully connected to Redis")

	// Initialize handlers
	handler := handlers.NewHandler(redisClient)

	// Setup router
	router := mux.NewRouter()

	// API routes
	router.HandleFunc("/health", handler.HealthCheck).Methods("GET")
	router.HandleFunc("/scores", handler.PostScore).Methods("POST")
	router.HandleFunc("/scores", handler.GetAllScores).Methods("GET")
	router.HandleFunc("/scores/{userid}", handler.GetUserScore).Methods("GET")
	router.HandleFunc("/top/scores", handler.GetTopScores).Methods("GET")

	// Get port from environment variable or use default
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Start server
	addr := fmt.Sprintf("0.0.0.0:%s", port)
	log.Printf("Starting server on %s", addr)
	if err := http.ListenAndServe(addr, router); err != nil {
		log.Fatalf("Server failed to start: %v", err)
	}
}
