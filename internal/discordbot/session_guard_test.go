package discordbot

import "testing"

// the stale-session guard is what makes abandoning a wedged session safe:
// once a newer session is installed, events from the old one (a timed-out
// Open that later unblocks, an auto-reconnected replaced session) must be
// dropped by every handler wrapper.
func TestStaleSessionGuard(t *testing.T) {
	s := &Service{gatewayToken: "Bot test-token"}

	first, err := s.newSession()
	if err != nil {
		t.Fatalf("newSession: %v", err)
	}
	second, err := s.newSession()
	if err != nil {
		t.Fatalf("newSession: %v", err)
	}
	if first == second {
		t.Fatal("newSession must build a fresh session each call")
	}

	// nothing installed yet: no session is current
	if s.isCurrentSession(first) {
		t.Fatal("session reported current before setSession")
	}
	if s.isCurrentSession(nil) {
		t.Fatal("nil session reported current")
	}

	s.setSession(first)
	if s.session() != first {
		t.Fatal("session() did not return the installed session")
	}
	if !s.isCurrentSession(first) {
		t.Fatal("installed session not reported current")
	}
	if s.isCurrentSession(second) {
		t.Fatal("uninstalled session reported current")
	}

	// swap: the replaced session becomes stale immediately
	s.setSession(second)
	if s.isCurrentSession(first) {
		t.Fatal("replaced session still reported current")
	}
	if !s.isCurrentSession(second) {
		t.Fatal("replacement session not reported current")
	}
}
