package roblox

import (
	"net/http"
	"net/url"
	"strings"
)

// credentialHeaders are the headers that let someone act as the logged in user.
var credentialHeaders = []string{"Cookie", "X-Csrf-Token", "X-Api-Key"}

// credentialGuard is the last stop before a request leaves this program. Whatever
// the calling code did, credentials only ever travel over https to roblox.com and
// its subdomains. Asset and icon downloads come from Roblox's CDN on other domains,
// which don't need them. It wraps the transport so redirects go through it too.
type credentialGuard struct {
	next http.RoundTripper
}

func mayReceiveCredentials(u *url.URL) bool {
	host := strings.ToLower(u.Hostname())
	return u.Scheme == "https" && (host == "roblox.com" || strings.HasSuffix(host, ".roblox.com"))
}

func (g credentialGuard) RoundTrip(req *http.Request) (*http.Response, error) {
	if !mayReceiveCredentials(req.URL) {
		req = req.Clone(req.Context())
		for _, name := range credentialHeaders {
			req.Header.Del(name)
		}
	}
	return g.next.RoundTrip(req)
}
