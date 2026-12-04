package httpx

import (
	"net"
	"net/http"
	"sync"
	"time"
)

// rateLimiter is a fixed-window counter per client IP for the auth endpoints,
// the smallest brake against credential stuffing and reset flooding. It is
// in-memory on purpose: per-instance limits, no external dependency. A real
// deployment should keep this AND add a proxy-level limit.
type rateLimiter struct {
	mu      sync.Mutex
	counts  map[string]int
	window  time.Time
	max     int
	perTime time.Duration
}

func newRateLimiter(max int, per time.Duration) *rateLimiter {
	return &rateLimiter{
		counts:  map[string]int{},
		max:     max,
		perTime: per,
	}
}

func (l *rateLimiter) allow(key string) bool {
	now := time.Now()
	l.mu.Lock()
	defer l.mu.Unlock()
	if now.Sub(l.window) >= l.perTime {
		l.window = now
		l.counts = map[string]int{}
	}
	l.counts[key]++
	return l.counts[key] <= l.max
}

// LimitAuth throttles requests to the auth endpoints by IP. 429 answers keep
// the same {"error": ...} shape as the rest of the API.
func LimitAuth(max int, per time.Duration) func(http.Handler) http.Handler {
	l := newRateLimiter(max, per)
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			// RemoteAddr includes the port; count per host.
			ip, _, err := net.SplitHostPort(r.RemoteAddr)
			if err != nil {
				ip = r.RemoteAddr
			}
			if !l.allow(ip) {
				Error(w, http.StatusTooManyRequests, "terlalu banyak permintaan, coba lagi nanti")
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}
