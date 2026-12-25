package main

import (
	"net"
	"net/http"
)

func hostOnly(hostport string) string {
	if host, _, err := net.SplitHostPort(hostport); err == nil {
		return host
	}
	return hostport
}

// fromAnotherSite reports whether a browser sent this request on behalf of a page
// that is not our dashboard. Studio and other programs send neither header.
func fromAnotherSite(r *http.Request) bool {
	if origin := r.Header.Get("Origin"); origin != "" && origin != "http://"+r.Host {
		return true
	}
	switch r.Header.Get("Sec-Fetch-Site") {
	case "", "same-origin", "none":
		return false
	}
	// Following a link to the dashboard is fine: it only shows the page.
	opensPage := r.Method == http.MethodGet && r.Header.Get("Sec-Fetch-Mode") == "navigate" &&
		(r.URL.Path == "/" || r.URL.Path == "/ui")
	return !opensPage
}

// withLocalGuard protects the default, token-less setup. Any website open in the
// user's browser can send requests to localhost, so without this check a page could
// start uploads on their account. Checking Host also stops DNS rebinding, where a
// site points its own domain at 127.0.0.1.
func withLocalGuard(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if !loopbackOnly(hostOnly(r.Host)) || fromAnotherSite(r) {
			http.Error(w, "AntFr: request from another site refused", http.StatusForbidden)
			return
		}
		next.ServeHTTP(w, r)
	})
}
