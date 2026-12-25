package roblox

import (
	"io"
	"net/http"
	"strings"
	"testing"
)

type recorder struct {
	seen     []*http.Request
	redirect string
}

func (r *recorder) RoundTrip(req *http.Request) (*http.Response, error) {
	r.seen = append(r.seen, req)
	res := &http.Response{StatusCode: http.StatusOK, Header: http.Header{}, Body: io.NopCloser(strings.NewReader("")), Request: req}
	if r.redirect != "" && len(r.seen) == 1 {
		res.StatusCode = http.StatusFound
		res.Header.Set("Location", r.redirect)
	}
	return res, nil
}

func sendWithCredentials(t *testing.T, target, redirect string) []*http.Request {
	t.Helper()
	rec := &recorder{redirect: redirect}
	c := &Client{httpClient: &http.Client{Transport: credentialGuard{next: rec}}}
	req, err := http.NewRequest("GET", target, http.NoBody)
	if err != nil {
		t.Fatal(err)
	}
	req.AddCookie(&http.Cookie{Name: ".ROBLOSECURITY", Value: "secret"})
	req.Header.Set("x-csrf-token", "secret")
	req.Header.Set("x-api-key", "secret")
	res, err := c.DoRequest(req)
	if err != nil {
		t.Fatal(err)
	}
	res.Body.Close()
	return rec.seen
}

func TestCredentialsOnlyReachRoblox(t *testing.T) {
	cases := map[string]bool{
		"https://apis.roblox.com/x":            true,
		"https://roblox.com/x":                 true,
		"https://APIS.ROBLOX.COM/x":            true,
		"http://apis.roblox.com/x":             false,
		"https://tr.rbxcdn.com/icon.png":       false,
		"https://evilroblox.com/x":             false,
		"https://roblox.com.evil.example/x":    false,
		"https://evil.example/apis.roblox.com": false,
		"https://apis.roblox.com@evil.example": false,
	}
	for target, allowed := range cases {
		req := sendWithCredentials(t, target, "")[0]
		for _, name := range credentialHeaders {
			if got := req.Header.Get(name) != ""; got != allowed {
				t.Errorf("%s: header %s sent=%v, want %v", target, name, got, allowed)
			}
		}
	}
}

func TestRedirectAwayFromRobloxDropsCredentials(t *testing.T) {
	seen := sendWithCredentials(t, "https://apis.roblox.com/x", "https://evil.example/steal")
	if len(seen) != 2 {
		t.Fatalf("expected the redirect to be followed, saw %d requests", len(seen))
	}
	for _, name := range credentialHeaders {
		if seen[1].Header.Get(name) != "" {
			t.Errorf("header %s followed a redirect to %s", name, seen[1].URL.Host)
		}
	}
}

func TestNewClientUsesGuard(t *testing.T) {
	c, _ := NewClient("")
	if _, ok := c.httpClient.Transport.(credentialGuard); !ok {
		t.Fatal("NewClient must install the credential guard")
	}
}
