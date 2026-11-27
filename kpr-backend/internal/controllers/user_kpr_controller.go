package controllers

import (
	"net/http"
	"time"

	"kpr-backend/internal/models"

	"github.com/gin-gonic/gin"
)

func GetUserProfile(c *gin.Context) {
	userID := c.MustGet("user_id").(int)

	// TODO (Backend Dev): Query tabel User berdasarkan userID
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Profil user berhasil diambil",
		"data": models.User{
			IDUser:    userID,
			Nama:      "Demo User",
			Email:     "user@ekpr.id",
			NoHP:      "081234567890",
			CreatedAt: time.Now(),
		},
	})
}

func UpdateUserProfile(c *gin.Context) {
	// TODO (Backend Dev): Update tabel User di database
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Profil user berhasil diperbarui",
	})
}

func GetFinancialProfile(c *gin.Context) {
	userID := c.MustGet("user_id").(int)

	// TODO (Backend Dev): Query tabel ProfilKeuangan berdasarkan userID
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Profil keuangan berhasil diambil",
		"data": models.ProfilKeuangan{
			IDUser:              userID,
			StatusPernikahan:    "Belum Menikah",
			Pekerjaan:           "Karyawan Swasta",
			PenghasilanBulanan:  12000000,
			PenghasilanPasangan: 0,
			JumlahAnak:          0,
			JumlahAnakSekolah:   0,
			BiayaPendidikan:     0,
			PengeluaranBulanan:  4000000,
			CicilanBerjalan:     1000000,
			TabunganDP:          150000000,
			TanggalUpdate:       time.Now(),
		},
	})
}

func UpsertFinancialProfile(c *gin.Context) {
	userID := c.MustGet("user_id").(int)

	var req models.ProfilKeuangan
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Format profil keuangan tidak valid: " + err.Error(),
		})
		return
	}
	req.IDUser = userID
	req.TanggalUpdate = time.Now()

	// TODO (Backend Dev): Insert / Update ke tabel ProfilKeuangan
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Profil keuangan berhasil disimpan",
		"data":    req,
	})
}

func CalculateKPR(c *gin.Context) {
	userID := c.MustGet("user_id").(int)

	var req models.KPRCalculationRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"status":  "error",
			"message": "Payload kalkulasi KPR tidak valid: " + err.Error(),
		})
		return
	}

	// TODO (Backend Dev):
	// 1. Ambil ProfilKeuangan user dari DB
	// 2. Ambil daftar ProdukKPR dari DB
	// 3. Hitung anuitas cicilan, rasio DSR, skor kelayakan, simpan ke HasilRekomendasi & DetailRekomendasi
	result := models.HasilRekomendasi{
		IDHasil:    1,
		IDUser:     userID,
		HargaRumah: req.HargaRumah,
		DPDiajukan: req.DPDiajukan,
		Tanggal:    time.Now(),
		Detail: []models.DetailRekomendasi{
			{
				IDDetail:        1,
				IDHasil:         1,
				IDProduk:        1,
				Peringkat:       1,
				CicilanPerBulan: 4250000,
				RasioDSR:        0.31,
				Skor:            89.5,
				Alasan:          "Rasio DSR aman dan tenor sesuai profil keuangan.",
			},
		},
	}

	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Rekomendasi KPR berhasil dihitung",
		"data":    result,
	})
}

func GetAllNews(c *gin.Context) {
	// TODO (Backend Dev): Query tabel BeritaKPR
	c.JSON(http.StatusOK, gin.H{
		"status":  "success",
		"message": "Daftar berita KPR berhasil diambil",
		"data":    []models.BeritaKPR{},
	})
}