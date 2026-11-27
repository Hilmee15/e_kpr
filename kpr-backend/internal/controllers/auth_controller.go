package controllers

import (
	"net/http"
	"time"

	"kpr-backend/internal/middleware"
	"kpr-backend/internal/models"

	"github.com/gin-gonic/gin"
)

func Register(c *gin.Context) {
	var req models.RegisterRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Input registrasi tidak valid: " + err.Error(),
		})
		return
	}

	// TODO (Backend Dev): Simpan user baru ke database & hash password
	mockUser := models.User{
		IDUser:    1,
		Nama:      req.Nama,
		Email:     req.Email,
		NoHP:      req.NoHP,
		CreatedAt: time.Now(),
	}

	token, _ := middleware.GenerateToken(mockUser.IDUser, "user")

	c.JSON(http.StatusCreated, gin.H{
		"status":  "success",
		"message": "Registrasi berhasil",
		"data": gin.H{
			"token": token,
			"role":  "user",
			"user":  mockUser,
		},
	})
}

func Login(c *gin.Context) {
	var req models.LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Email dan password wajib diisi",
		})
		return
	}

	// TODO (Backend Dev): Cek kredensial user/admin dari database
	role := "user"
	userID := 1
	if req.Email == "admin@ekpr.id" {
		role = "admin"
	}

	token, err := middleware.GenerateToken(userID, role)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"status":  "error",
			"message": "Gagal membuat token sesi",
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Login berhasil",
		"data": gin.H{
			"token": token,
			"role":  role,
			"user": models.User{
				IDUser:    userID,
				Nama:      "Demo User",
				Email:     req.Email,
				NoHP:      "081234567890",
				CreatedAt: time.Now(),
			},
		},
	})
}

func Logout(c *gin.Context) {
	// TODO (Backend Dev): Tambahkan blacklist token jika memakai stateful logout
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Logout berhasil",
	})
}