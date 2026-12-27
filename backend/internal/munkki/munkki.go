// Package munkki talks to the Munkki receiver: it asks whether a player has
// approved a connection and hands over the recaps of their evenings. The
// contract is docs/munkki.md.
//
// It never sees a huddle or a key of one, and the receiver never sees what
// is in a recap: it is encrypted with a key only the player's phone has.
package munkki

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"time"
)

// Version is the protocol version every message carries.
const Version = 1

// requestTimeout bounds one request; an answer that takes longer counts as
// none.
const requestTimeout = 10 * time.Second

var (
	// ErrNotConnected: Munkki does not know this secret — not approved
	// yet, or no longer.
	ErrNotConnected = errors.New("munkki: not connected")
	// ErrRefused: Munkki will never take this message; sending it again is
	// pointless.
	ErrRefused = errors.New("munkki: message refused")
)

// KindRecap is the only kind of event there is.
const KindRecap = "session_recap"

// Event is one recap, as docs/munkki.md describes it. Its data is a box, see
// Seal.
type Event struct {
	// ID stays the same however often the event is sent.
	ID   string          `json:"id"`
	Kind string          `json:"kind"`
	At   int64           `json:"at"`
	Data json.RawMessage `json:"data"`
}

type message struct {
	V    int    `json:"v"`
	Type string `json:"type"`
	*Event
}

// Client sends to one receiver.
type Client struct {
	url  string
	http *http.Client
}

// New makes a client for the receiver at url, which the configuration has
// already checked.
func New(url string) *Client {
	return &Client{url: url, http: &http.Client{
		Timeout: requestTimeout,
		// A redirect would carry the player's secret somewhere the
		// operator never named.
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}}
}

// Status is nil once the player has approved the connection, and
// ErrNotConnected until then.
func (c *Client) Status(ctx context.Context, secret string) error {
	return c.post(ctx, secret, message{V: Version, Type: "status"})
}

// Send hands over one recap.
func (c *Client) Send(ctx context.Context, secret string, ev Event) error {
	return c.post(ctx, secret, message{V: Version, Type: "event", Event: &ev})
}

// Disconnect tells Munkki to forget the connection.
func (c *Client) Disconnect(ctx context.Context, secret string) error {
	return c.post(ctx, secret, message{V: Version, Type: "disconnect"})
}

func (c *Client) post(ctx context.Context, secret string, m message) error {
	body, err := json.Marshal(m)
	if err != nil {
		return fmt.Errorf("munkki: encode: %w", err)
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.url, bytes.NewReader(body))
	if err != nil {
		return fmt.Errorf("munkki: request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+secret)
	res, err := c.http.Do(req)
	if err != nil {
		return fmt.Errorf("munkki: %w", err)
	}
	defer func() { _ = res.Body.Close() }()
	// Read a little so that the connection can be used again; what it says
	// does not matter, the status does.
	_, _ = io.Copy(io.Discard, io.LimitReader(res.Body, 4<<10))
	switch {
	case res.StatusCode >= 200 && res.StatusCode < 300:
		return nil
	case res.StatusCode == http.StatusUnauthorized, res.StatusCode == http.StatusGone:
		return ErrNotConnected
	case res.StatusCode == http.StatusBadRequest, res.StatusCode == http.StatusConflict,
		res.StatusCode == http.StatusRequestEntityTooLarge, res.StatusCode == http.StatusUnprocessableEntity:
		return fmt.Errorf("%w: status %d", ErrRefused, res.StatusCode)
	default:
		return fmt.Errorf("munkki: status %d", res.StatusCode)
	}
}

// Seal encrypts a recap for the phone that has key, as the data of the event
// called id. A box opens under that id only, so the receiver cannot pass an
// old evening off as a new one.
func Seal(key, id string, recap []byte) (json.RawMessage, error) {
	nonce := make([]byte, nonceSize)
	// See newRandom about the error.
	_, _ = rand.Read(nonce)
	return seal(key, id, recap, nonce)
}

const nonceSize = 12

func seal(key, id string, recap, nonce []byte) (json.RawMessage, error) {
	raw, err := base64.RawURLEncoding.DecodeString(key)
	if err != nil || len(raw) != 32 {
		return nil, errors.New("munkki: not a recap key")
	}
	block, err := aes.NewCipher(raw)
	if err != nil {
		return nil, fmt.Errorf("munkki: seal: %w", err)
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, fmt.Errorf("munkki: seal: %w", err)
	}
	box := gcm.Seal(bytes.Clone(nonce), nonce, recap, []byte("showdown:"+KindRecap+":"+id))
	return json.Marshal(map[string]string{"box": base64.RawURLEncoding.EncodeToString(box)})
}

// NewSecret makes the secret of a new connection.
func NewSecret() string { return newRandom() }

// NewRecapKey makes the key its recaps are encrypted with. It has nothing to
// do with the secret, which the receiver is shown with every request.
func NewRecapKey() string { return newRandom() }

func newRandom() string {
	b := make([]byte, 32)
	// crypto/rand.Read never returns an error; it ends the program when the
	// system has no randomness to give.
	_, _ = rand.Read(b)
	return base64.RawURLEncoding.EncodeToString(b)
}

// Fingerprint is what Munkki stores and what the QR code carries instead of
// the secret.
func Fingerprint(secret string) string {
	sum := sha256.Sum256([]byte(secret))
	return base64.RawURLEncoding.EncodeToString(sum[:])
}

// AppLink opens the Munkki app with a connection to approve. It carries the
// fingerprint, not the secret, and the recap key, which opens nothing but
// recaps: whoever photographs the code can neither send nor fetch one.
func AppLink(secret, recapKey, instance string) string {
	q := url.Values{"connect": {Fingerprint(secret)}, "key": {recapKey}, "name": {instance}}
	return "munkki://showdown?" + q.Encode()
}
