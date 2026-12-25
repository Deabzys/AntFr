package main

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestLocalGuard(t *testing.T) {
	handler := withLocalGuard(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))

	cases := []struct {
		name, method, path, host string
		headers                  map[string]string
		want                     int
	}{
		{"studio poll", "GET", "/", "localhost:38073", nil, 200},
		{"studio reupload", "POST", "/reupload", "localhost:38073", nil, 200},
		{"ipv4", "GET", "/status", "127.0.0.1:38073", nil, 200},
		{"ipv6", "GET", "/status", "[::1]:38073", nil, 200},
		{"dashboard fetch", "POST", "/settings", "localhost:38073", map[string]string{"Origin": "http://localhost:38073", "Sec-Fetch-Site": "same-origin"}, 200},
		{"typed address", "GET", "/ui", "localhost:38073", map[string]string{"Sec-Fetch-Site": "none", "Sec-Fetch-Mode": "navigate"}, 200},
		{"link to dashboard", "GET", "/ui", "localhost:38073", map[string]string{"Sec-Fetch-Site": "cross-site", "Sec-Fetch-Mode": "navigate"}, 200},

		{"website starts reupload", "POST", "/reupload", "localhost:38073", map[string]string{"Origin": "https://evil.example"}, 403},
		{"sandboxed page", "POST", "/reupload", "localhost:38073", map[string]string{"Origin": "null"}, 403},
		{"other local port", "POST", "/reupload", "localhost:38073", map[string]string{"Origin": "http://localhost:3000"}, 403},
		{"website image tag", "GET", "/", "localhost:38073", map[string]string{"Sec-Fetch-Site": "cross-site", "Sec-Fetch-Mode": "no-cors"}, 403},
		{"website opens job url", "GET", "/convert/next", "localhost:38073", map[string]string{"Sec-Fetch-Site": "cross-site", "Sec-Fetch-Mode": "navigate"}, 403},
		{"dns rebinding", "GET", "/status", "evil.example:38073", nil, 403},
	}
	for _, c := range cases {
		req := httptest.NewRequest(c.method, "http://"+c.host+c.path, nil)
		for k, v := range c.headers {
			req.Header.Set(k, v)
		}
		rec := httptest.NewRecorder()
		handler.ServeHTTP(rec, req)
		if rec.Code != c.want {
			t.Errorf("%s: got %d, want %d", c.name, rec.Code, c.want)
		}
	}
}
