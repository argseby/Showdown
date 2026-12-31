// Package muffin tells the Muffin portal about a player's profile, for
// players who want to see this instance there. The contract is docs/muffin.md.
//
// Only the player's name, the version and the browser are sent, and only
// after the player asked for a code.
package muffin

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

const (
	version        = 1
	app            = "showdown"
	requestTimeout = 10 * time.Second
	maxAnswer      = 4 << 10
)

// ErrOff: Muffin does not let anyone connect this app at the moment.
var ErrOff = errors.New("muffin: connecting is switched off")

// Account is what Muffin gets to know about a profile.
type Account struct {
	// Ref is how this instance calls the profile. Never shown to anyone.
	Ref     string `json:"ref"`
	Name    string `json:"name,omitempty"`
	SignIn  string `json:"sign_in,omitempty"`
	Version string `json:"version,omitempty"`
	Device  string `json:"device,omitempty"`
	// Family is the shared ID from revoked, only sent with a request for a
	// code. Muffin needs no code for someone it knows by it.
	Family *Family `json:"family,omitempty"`
}

// Family is a person as the apps of one operator know them.
type Family struct {
	Issuer  string `json:"issuer"`
	ID      string `json:"id"`
	Subject string `json:"sub"`
}

// Code connects a profile once it is entered in Muffin.
type Code struct {
	// Connected: Muffin recognised the player, and there is no code.
	Connected bool      `json:"connected"`
	Code      string    `json:"code"`
	ExpiresAt time.Time `json:"expires_at"`
}

type message struct {
	V       int     `json:"v"`
	App     string  `json:"app"`
	Action  string  `json:"action"`
	Account Account `json:"account"`
}

// Client sends to one Muffin.
type Client struct {
	url    string
	secret string
	appURL string
	http   *http.Client
	now    func() time.Time
}

// New makes a client. url takes the messages, appURL is where players open
// Muffin. The configuration has already checked both.
func New(url, secret, appURL string) *Client {
	return &Client{url: url, secret: secret, appURL: strings.TrimRight(appURL, "/"), now: time.Now, http: &http.Client{
		Timeout: requestTimeout,
		// A redirect would carry a player's name somewhere the operator
		// never named.
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}}
}

// Link opens Muffin with the code filled in. The player still has to confirm.
func (c *Client) Link(code string) string {
	return c.appURL + "/#/apps/" + app + "/verbinden?code=" + url.QueryEscape(code)
}

// NewCode asks for a code for a. It replaces the one before.
func (c *Client) NewCode(ctx context.Context, a Account) (Code, error) {
	var out Code
	if err := c.post(ctx, "code", a, &out); err != nil {
		return Code{}, err
	}
	if out.Code == "" && !out.Connected {
		return Code{}, errors.New("muffin: answer without a code")
	}
	return out, nil
}

// Update sends what has changed. False when the profile is not connected.
func (c *Client) Update(ctx context.Context, a Account) (bool, error) {
	var out struct {
		Connected bool `json:"connected"`
	}
	err := c.post(ctx, "update", a, &out)
	return out.Connected, err
}

// Remove ends the connection.
func (c *Client) Remove(ctx context.Context, ref string) error {
	return c.post(ctx, "remove", Account{Ref: ref}, nil)
}

func (c *Client) post(ctx context.Context, action string, a Account, out any) error {
	body, err := json.Marshal(message{V: version, App: app, Action: action, Account: a})
	if err != nil {
		return fmt.Errorf("muffin: encode: %w", err)
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.url, bytes.NewReader(body))
	if err != nil {
		return fmt.Errorf("muffin: request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-Muffin-Signature", Sign(c.secret, body, c.now()))
	res, err := c.http.Do(req)
	if err != nil {
		return fmt.Errorf("muffin: %w", err)
	}
	defer func() { _ = res.Body.Close() }()
	answer := io.LimitReader(res.Body, maxAnswer)
	switch {
	case res.StatusCode == http.StatusConflict:
		return ErrOff
	case res.StatusCode != http.StatusOK:
		return fmt.Errorf("muffin: status %d", res.StatusCode)
	case out == nil:
		return nil
	}
	if err := json.NewDecoder(answer).Decode(out); err != nil {
		return fmt.Errorf("muffin: answer: %w", err)
	}
	return nil
}

// Sign proves that a message comes from this instance, and when.
func Sign(secret string, body []byte, at time.Time) string {
	t := strconv.FormatInt(at.Unix(), 10)
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(t + "."))
	mac.Write(body)
	return "t=" + t + ",v1=" + hex.EncodeToString(mac.Sum(nil))
}
