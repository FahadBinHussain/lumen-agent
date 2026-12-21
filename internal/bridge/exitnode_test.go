package bridge

import "testing"

func TestValidExitNode(t *testing.T) {
	cases := map[string]bool{
		"":              true,  // clear
		"100.76.10.50":  true,  // laptop-main
		"100.83.147.15": true,  // desktop-main
		"100.64.0.1":    true,  // range start
		"100.127.255.1": true,  // range end
		"100.128.0.1":   false, // just outside /10
		"100.63.0.1":    false, // just below /10
		"192.168.31.33": false, // LAN, not tailnet
		"8.8.8.8":       false,
		"laptop-main":   false, // hostname not accepted, Jarvis sends IP
		"100.76.10":     false,
		"::1":           false,
	}
	for in, want := range cases {
		if got := validExitNode(in); got != want {
			t.Errorf("validExitNode(%q) = %v, want %v", in, got, want)
		}
	}
}
