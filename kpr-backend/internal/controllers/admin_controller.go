package controllers

import (
	"net/http"

	"kpr-backend/internal/models"

	"github.com/gin-gonic/gin"
)

func AdminGetUsers(c *gin.Context) {
	// TODO (Backend Dev): Query semua user
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Daftar user berhasil diambil",
		"data":    []models.User{},
	})
}

func AdminUpdateUser(c *gin.Context) {
	// TODO (Backend Dev): Update user berdasarkan c.Param("id")
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Data user berhasil diperbarui",
	})
}

func AdminDeleteUser(c *gin.Context) {
	// TODO (Backend Dev): Hapus user berdasarkan c.Param("id")
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "User berhasil dihapus",
	})
}

func AdminCreateNews(c *gin.Context) {
	// TODO (Backend Dev): Insert BeritaKPR baru dengan idAdmin dari c.MustGet("user_id")
	c.JSON(http.StatusCreated, gin.H{
		"status":  "success",
		"message": "Berita KPR berhasil diterbitkan",
	})
}

func AdminUpdateNews(c *gin.Context) {
	// TODO (Backend Dev): Update BeritaKPR berdasarkan c.Param("id")
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Berita KPR berhasil diperbarui",
	})
}

func AdminDeleteNews(c *gin.Context) {
	// TODO (Backend Dev): Hapus BeritaKPR berdasarkan c.Param("id")
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Berita KPR berhasil dihapus",
	})
}

func AdminGetBanks(c *gin.Context) {
	// TODO (Backend Dev): Query tabel Bank beserta relasi ProdukKPR
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Daftar bank dan produk KPR berhasil diambil",
		"data":    []models.Bank{},
	})
}

func AdminCreateBank(c *gin.Context) {
	// TODO (Backend Dev): Insert Bank baru
	c.JSON(http.StatusCreated, gin.H{
		"status":  "success",
		"message": "Bank berhasil ditambahkan",
	})
}

func AdminCreateProduct(c *gin.Context) {
	// TODO (Backend Dev): Insert ProdukKPR baru
	c.JSON(http.StatusCreated, gin.H{
		"status":  "success",
		"message": "Produk KPR berhasil ditambahkan",
	})
}