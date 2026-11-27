package middleware

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

func RoleRequired(allowedRole string) gin.HandlerFunc {
	return func(c *gin.Context) {
		role, exists := c.Get("role")
		if !exists || role.(string) != allowedRole {
			c.JSON(http.StatusForbidden, gin.H{
				"status":  "error",
				"message": "Akses ditolak: role tidak memiliki izin",
			})
			c.Abort()
			return
		}
		c.Next()
	}
}