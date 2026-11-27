package routes

import (
	"kpr-backend/internal/controllers"
	"kpr-backend/internal/middleware"

	"github.com/gin-gonic/gin"
)

func SetupRouter() *gin.Engine {
	r := gin.Default()
	r.Use(middleware.CORSMiddleware())

	// Health check
	r.GET("/health", func(c *gin.Context) {
		c.JSON(200, gin.H{"status": "ok", "service": "kpr-backend"})
	})

	v1 := r.Group("/api/v1")
	{
		// Public routes
		auth := v1.Group("/auth")
		{
			auth.POST("/register", controllers.Register)
			auth.POST("/login", controllers.Login)
		}

		// Protected routes (wajib Bearer JWT token)
		protected := v1.Group("/")
		protected.Use(middleware.AuthRequired())
		{
			protected.POST("/auth/logout", controllers.Logout)
			protected.GET("/news", controllers.GetAllNews)

			// Role: user
			userGroup := protected.Group("/user")
			userGroup.Use(middleware.RoleRequired("user"))
			{
				userGroup.GET("/profile", controllers.GetUserProfile)
				userGroup.PUT("/profile", controllers.UpdateUserProfile)
				userGroup.GET("/financial-profile", controllers.GetFinancialProfile)
				userGroup.PUT("/financial-profile", controllers.UpsertFinancialProfile)
			}

			kprGroup := protected.Group("/kpr")
			kprGroup.Use(middleware.RoleRequired("user"))
			{
				kprGroup.POST("/calculate", controllers.CalculateKPR)
			}

			// Role: admin
			adminGroup := protected.Group("/admin")
			adminGroup.Use(middleware.RoleRequired("admin"))
			{
				adminGroup.GET("/users", controllers.AdminGetUsers)
				adminGroup.PUT("/users/:id", controllers.AdminUpdateUser)
				adminGroup.DELETE("/users/:id", controllers.AdminDeleteUser)

				adminGroup.POST("/news", controllers.AdminCreateNews)
				adminGroup.PUT("/news/:id", controllers.AdminUpdateNews)
				adminGroup.DELETE("/news/:id", controllers.AdminDeleteNews)

				adminGroup.GET("/banks", controllers.AdminGetBanks)
				adminGroup.POST("/banks", controllers.AdminCreateBank)
				adminGroup.POST("/products", controllers.AdminCreateProduct)
			}
		}
	}

	return r
}