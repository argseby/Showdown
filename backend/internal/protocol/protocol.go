// Package protocol defines the JSON wire types of docs/protocol.md. It is a
// pure data package: no game logic, no I/O. Cards travel as two-character
// strings ("As", "Td").
package protocol

import "encoding/json"

// Version is the protocol version clients must send in hello.
const Version = 1

// Envelope wraps every message. ID is set by the client on commands and
// echoed on ack/error; server pushes carry no ID.
type Envelope struct {
	Type    string          `json:"type"`
	ID      string          `json:"id,omitempty"`
	Payload json.RawMessage `json:"payload,omitempty"`
}

// Client → server message types.
const (
	TypeHello      = "hello"
	TypeAction     = "action"
	TypeSitOut     = "sit_out"
	TypeSitIn      = "sit_in"
	TypeRebuy      = "rebuy"
	TypeLeave      = "leave"
	TypeShowCards  = "show_cards"
	TypePreAction  = "pre_action"
	TypeChangeSeat = "change_seat"
	TypeVoice      = "voice"
	// TypeVoiceSignal travels both ways: client -> server with "to", server ->
	// the target client with "from".
	TypeVoiceSignal = "voice_signal"
	TypeRabbit      = "rabbit_hunt"
	TypeSay         = "say"
	TypeStraddle    = "straddle"
	TypeRunTwice    = "run_twice"
	// TypeHat puts a hat on the player's avatar (see Hats); TypeAvatar
	// changes the avatar itself.
	TypeHat    = "hat"
	TypeAvatar = "avatar"
	// Pencil drawings on the table: a stroke, erasing strokes by id, or
	// clearing own / all strokes.
	TypeDraw      = "draw"
	TypeDrawErase = "draw_erase"
	TypeDrawClear = "draw_clear"
	TypeChat      = "chat"
	TypePing      = "ping"
)

// Server → client message types.
const (
	TypeWelcome          = "welcome"
	TypeSnapshot         = "snapshot"
	TypeEvents           = "events"
	TypeChatHistory      = "chat_history"
	TypeChatRemoved      = "chat_removed"
	TypeAck              = "ack"
	TypeError            = "error"
	TypeKicked           = "kicked"
	TypeTableEnded       = "table_ended"
	TypeServerRestarting = "server_restarting"
	TypePong             = "pong"
	// TypePhrase broadcasts a quick phrase a player picked (say).
	TypePhrase = "phrase"
	// Drawings: one new stroke, strokes removed, and the full set on connect.
	TypeDrawing         = "drawing"
	TypeDrawingsRemoved = "drawings_removed"
	TypeDrawingHistory  = "drawing_history"
	// TypeUserEvent is the only push of the user socket (/ws/me): something
	// happened that concerns the signed-in profile, wherever it is.
	TypeUserEvent = "user_event"
)

// What a user event can be about.
const (
	// UserFriendRequest: somebody asked to be friends.
	UserFriendRequest = "friend_request"
	// UserFriendAccepted: an ask was answered with yes (either way round).
	UserFriendAccepted = "friend_accepted"
	// UserFriendsChanged: the friend list changed for a reason that needs
	// no words of its own — a friend left, say.
	UserFriendsChanged = "friends_changed"
	// UserTableInvite: a friend asked you to a table.
	UserTableInvite = "table_invite"
	// UserFriendsPlaying: the tables friends are at have changed.
	UserFriendsPlaying = "friends_playing"
)

// UserEvent is what the user socket pushes. Everything but Kind is
// optional: the app reloads the list the event points at.
type UserEvent struct {
	Kind        string `json:"kind"`
	Handle      string `json:"handle,omitempty"`
	DisplayName string `json:"display_name,omitempty"`
	// The invitation, when the event is one.
	InviteID  string `json:"invite_id,omitempty"`
	TableID   string `json:"table_id,omitempty"`
	TableName string `json:"table_name,omitempty"`
	At        int64  `json:"at,omitempty"`
}

// WebSocket close codes sent by the server.
const (
	CloseBadToken           = 4001
	CloseUnsupportedVersion = 4002
	CloseTableGone          = 4003
	CloseReplaced           = 4004
	CloseKicked             = 4005
	// CloseNotSeated: the session is a good one, but the seat it names is
	// gone. The client may drop it - unlike CloseBadToken it says nothing
	// about the token itself.
	CloseNotSeated = 4006
	// CloseTryAgain: the server could not check the token at all (a store
	// that would not answer). The client must keep its session and come
	// back; throwing it away would strand a player whose seat is fine.
	CloseTryAgain = 4007
	ClosePolicy   = 1008
)

// ErrForbidden is the answer to something the profile may not do — asking
// a profile that blocked it, inviting a stranger — without saying why.
const ErrForbidden = "forbidden"

// Error codes used in error messages and REST error envelopes.
const (
	ErrUnknownType        = "unknown_type"
	ErrBadRequest         = "bad_request"
	ErrNotYourTurn        = "not_your_turn"
	ErrIllegalAction      = "illegal_action"
	ErrAmountOutOfRange   = "amount_out_of_range"
	ErrChatDisabled       = "chat_disabled"
	ErrMuted              = "muted"
	ErrRateLimited        = "rate_limited"
	ErrRebuyNotAllowed    = "rebuy_not_allowed"
	ErrNotBetweenHands    = "not_between_hands"
	ErrNotSeated          = "not_seated"
	ErrTableEnded         = "table_ended"
	ErrWrongPassword      = "wrong_password"
	ErrNameTaken          = "name_taken"
	ErrTableFull          = "table_full"
	ErrJoinsClosed        = "joins_closed"
	ErrInvalidName        = "invalid_name"
	ErrSpectatorsDisabled = "spectators_disabled"
	ErrNotFound           = "not_found"
	ErrUnauthorized       = "unauthorized"
	ErrValidation         = "validation_failed"
	ErrTableRunning       = "table_running"
	ErrInvalidState       = "invalid_state"
	ErrTooManyTables      = "too_many_tables"
	ErrSeatTaken          = "seat_taken"
	ErrRabbitNotAllowed   = "rabbit_not_allowed"
	ErrTournamentLocked   = "tournament_locked"
	ErrAccountsOff        = "accounts_disabled"
	// Sign-in with revoked: off on this instance, the revoked server
	// could not be used, or the half-finished sign-in has expired.
	ErrRevokedOff    = "revoked_sign_in_disabled"
	ErrRevokedOnly   = "revoked_sign_in_required"
	ErrRevokedServer = "revoked_server_unusable"
	ErrRevokedState  = "revoked_sign_in_expired"
	// The table link in a player's own revoked vault: off for this
	// instance, or asked for by a profile that signs in with a password
	// and so has no vault for this to be about.
	ErrNowPlayingOff   = "revoked_now_playing_disabled"
	ErrRevokedIdentity = "revoked_identity_required"
	// Wins sent to Munkki: off for this instance, or the code on the screen
	// was not approved in time.
	ErrMunkkiOff     = "munkki_disabled"
	ErrMunkkiExpired = "munkki_connect_expired"
	// Profiles in Muffin: off for this instance, or it gave no answer.
	ErrMuffinOff         = "muffin_disabled"
	ErrMuffinUnreachable = "muffin_unreachable"
	ErrHandleTaken       = "handle_taken"
	ErrBadCredentials    = "bad_credentials"
	ErrInternal          = "internal_error"
)

// ---- client payloads ------------------------------------------------------------

// Hello is the first message on a connection.
type Hello struct {
	V     int    `json:"v"`
	Token string `json:"token"`
	// AdminToken is the table's admin token; a player or spectator who also
	// presents it is flagged as the table admin (you.is_admin).
	AdminToken string `json:"admin_token,omitempty"`
}

// ActionPayload is a betting action. Amount is the total the player bets or
// raises to; it is omitted for fold/check/call/all_in.
type ActionPayload struct {
	Kind   string `json:"kind"`
	Amount int64  `json:"amount,omitempty"`
}

// ChatPayload is an outgoing chat line.
type ChatPayload struct {
	Text string `json:"text"`
}

// ShowCardsPayload selects which hole cards to show in the result phase:
// "both" (default), "first" or "second".
type ShowCardsPayload struct {
	Cards string `json:"cards,omitempty"`
}

// SayPayload shows a quick phrase (one of Phrases) or a sticker (one of
// Stickers) next to the player's seat; exactly one of the two is set.
type SayPayload struct {
	Phrase  string `json:"phrase,omitempty"`
	Sticker string `json:"sticker,omitempty"`
}

// Stickers are the animated stickers a player may show; the client ships
// the animations, the server only knows the ids. The first 22 are poker
// scenes the client draws itself, the rest emoji.
var Stickers = []string{
	"all_in", "pocket_aces", "seven_deuce", "fold", "royal_flush",
	"chip_rain", "shuffle", "dealer_button", "chip_flip", "bad_beat", "good_fold", "nice_hand", "nice_bluff",
	"quads", "straight", "hearts", "tilt", "cooler", "river",
	"pot_splash", "fish", "shark", "knock", "raise", "time",
	"poker_face", "cool", "smirk", "thinking", "eyebrow", "monocle",
	"eyes", "speechless", "zipper", "grimace", "sweat", "downcast",
	"sob", "angry", "mind_blown", "scream", "giggle", "joy",
	"rofl", "sleeping", "drooling", "money_face", "star_struck", "party_face",
	"pleading", "eye_roll", "clown", "skull", "cold", "hot",
	"fire", "hundred", "party_popper", "money_wings", "clover", "fingers_crossed",
	"thumbs_up", "thumbs_down", "clap", "pray", "flex", "trophy", "cursing", "broken_heart",
}

// Phrases are the quick phrases a player may say; the client translates them.
var Phrases = []string{
	"nice_hand", "nice_call", "nice_fold", "nice_bluff", "well_played", "gg",
	"thanks", "sorry", "wow", "oops", "furious", "lol", "hurry_up", "brb",
}

// Hats are the hats a player may wear on their avatar; the client draws
// them, the server only knows the ids.
var Hats = []string{
	"top_hat", "cowboy", "crown", "party", "beanie", "wizard",
	"chef", "pirate", "cap", "halo", "viking", "sombrero",
	"fedora", "bowler", "santa", "tiara", "propeller", "bunny_ears",
	"flower_crown", "headband",
}

// HatPayload changes the hat on the player's avatar: one of Hats, or "none"
// (also "") to take it off.
type HatPayload struct {
	Hat string `json:"hat"`
}

// DrawPayload is one pencil stroke: points as x0,y0,x1,y1,... in 0..1 of
// the table area (at most MaxStrokePoints pairs).
type DrawPayload struct {
	Points []float64 `json:"points"`
}

// MaxStrokePoints caps the points of one stroke.
const MaxStrokePoints = 400

// DrawErasePayload removes strokes by id (anyone may erase any stroke).
type DrawErasePayload struct {
	IDs []int64 `json:"ids"`
}

// DrawClearPayload removes the sender's strokes, or every stroke with All.
type DrawClearPayload struct {
	All bool `json:"all,omitempty"`
}

// Stroke is one drawing as everyone sees it; Avatar picks its colour.
type Stroke struct {
	ID       int64     `json:"id"`
	PlayerID string    `json:"player_id"`
	Seat     int       `json:"seat"`
	Name     string    `json:"name"`
	Avatar   int       `json:"avatar"`
	Points   []float64 `json:"points"`
	TS       int64     `json:"ts"`
}

// DrawingsRemoved lists removed stroke ids, or All for a clear.
type DrawingsRemoved struct {
	IDs []int64 `json:"ids,omitempty"`
	All bool    `json:"all,omitempty"`
}

// DrawingHistory is every current stroke, sent on connect.
type DrawingHistory struct {
	Strokes []Stroke `json:"strokes"`
}

// AvatarPayload changes the player's avatar (0..19).
type AvatarPayload struct {
	Avatar int `json:"avatar"`
}

// PhrasePayload is a quick phrase or a sticker shown next to the player's
// avatar (one of the two is set).
type PhrasePayload struct {
	Seat    int    `json:"seat"`
	Name    string `json:"name"`
	Phrase  string `json:"phrase,omitempty"`
	Sticker string `json:"sticker,omitempty"`
	TS      int64  `json:"ts"`
}

// VoicePayload announces the sender's voice-chat state: "off", "on", "muted",
// plus whether their camera is on (video travels browser to browser too).
type VoicePayload struct {
	State  string `json:"state"`
	Camera bool   `json:"camera,omitempty"`
}

// StraddlePayload arms or disarms the player's straddle: when they are the
// seat left of the big blind, they post twice the big blind before the deal.
type StraddlePayload struct {
	On bool `json:"on"`
}

// RunTwicePayload is a player's answer to running out the board twice.
type RunTwicePayload struct {
	Agree bool `json:"agree"`
}

// VoiceSignal is one WebRTC signalling message (offer, answer or ICE
// candidate) relayed between two players; Data is opaque to the server.
type VoiceSignal struct {
	To   string `json:"to,omitempty"`
	From string `json:"from,omitempty"`
	Kind string `json:"kind"` // offer | answer | ice
	Data string `json:"data"`
}

// ChangeSeatPayload asks to move to a free seat at the next deal.
type ChangeSeatPayload struct {
	Seat int `json:"seat"`
}

// PreActionPayload sets an action to be performed automatically when the
// player's turn comes: "none", "check_fold" or "call_any".
type PreActionPayload struct {
	Kind string `json:"kind"`
}

// ---- server payloads ------------------------------------------------------------

// Welcome is sent once after a successful hello.
type Welcome struct {
	You      YouIdentity `json:"you"`
	Snapshot Snapshot    `json:"snapshot"`
}

// YouIdentity identifies the connection's role.
type YouIdentity struct {
	Role     string `json:"role"` // player | spectator | admin
	PlayerID string `json:"player_id,omitempty"`
	Seat     *int   `json:"seat,omitempty"`
}

// Snapshot is the full personalized table state.
type Snapshot struct {
	ServerTS    int64              `json:"server_ts"`
	Table       TableInfo          `json:"table"`
	Seats       []SeatView         `json:"seats"`
	Hand        *HandView          `json:"hand"`
	You         You                `json:"you"`
	Leaderboard []LeaderboardEntry `json:"leaderboard"`
	// LastRound is the standing of the round that finished before this one,
	// kept so the clients can still show it after a new round was opened on
	// the same table (nil until a round has ended).
	LastRound  *RoundResult `json:"last_round,omitempty"`
	Spectators int          `json:"spectators"`
	// SpectatorNames lists the connected spectators (for the invite dialog).
	SpectatorNames []string `json:"spectator_names,omitempty"`
}

// TableInfo is the table header inside a snapshot.
type TableInfo struct {
	ID         string         `json:"id"`
	Name       string         `json:"name"`
	State      string         `json:"state"`
	HandNumber int            `json:"hand_number"`
	Settings   PublicSettings `json:"settings"`
	// NextBlindsUpTS is when the blinds go up next (blind schedule), 0 = off.
	NextBlindsUpTS int64 `json:"next_blinds_up_ts,omitempty"`
	// NextHandTS is when a pending deal fires while the table idles between
	// hands (hand_delay_ms after the end of the last hand or a join).
	NextHandTS int64 `json:"next_hand_ts,omitempty"`
}

// PublicSettings are the settings every client may see.
type PublicSettings struct {
	SmallBlind       int64  `json:"small_blind"`
	BigBlind         int64  `json:"big_blind"`
	Ante             int64  `json:"ante"`
	TurnTime         int    `json:"turn_time"`
	MaxPlayers       int    `json:"max_players"`
	StartMoney       int64  `json:"start_money"`
	JoinPolicy       string `json:"join_policy"`
	AllowRebuy       bool   `json:"allow_rebuy"`
	ShowdownReveal   string `json:"showdown_reveal"`
	ChatEnabled      bool   `json:"chat_enabled"`
	SpectatorChat    bool   `json:"spectator_chat"`
	RequiresPassword bool   `json:"requires_password"`
	// TimeBankSeconds is each player's extra thinking time (0 = off);
	// TimeBankRefillSeconds is regained per hand played without the bank.
	TimeBankSeconds       int `json:"time_bank_seconds"`
	TimeBankRefillSeconds int `json:"time_bank_refill_seconds"`
	// AllowStraddle lets the seat left of the big blind post a straddle.
	AllowStraddle bool `json:"allow_straddle"`
	// RunItTwice offers to deal the run-out twice when everyone is all-in.
	RunItTwice      bool `json:"run_it_twice"`
	AllowRabbitHunt bool `json:"allow_rabbit_hunt"`
	// AllowDrawing lets players scribble on the table with the pencil.
	AllowDrawing bool `json:"allow_drawing"`
	// AllowAdvice lets a player ask the table what to do on their turn.
	// Public, because it is the table's rule and not the asker's secret.
	AllowAdvice bool `json:"allow_advice"`
	// Tournament locks every setting that could move chips or information
	// once the first hand is dealt, chip adjustments and seat changes too.
	Tournament bool `json:"tournament"`
	// Variant is the deck: "holdem" (52 cards) or "royal" (Ten to Ace only).
	Variant         string `json:"variant"`
	BlindsUpMinutes int    `json:"blinds_up_minutes"`
	BlindsUpPercent int    `json:"blinds_up_percent"`
}

// SeatView is one seat; Player is null for an empty seat.
type SeatView struct {
	Seat   int         `json:"seat"`
	Player *PlayerView `json:"player"`
}

// PlayerView is a seated player as seen by one recipient. HoleCards is
// present only for the recipient's own seat and for revealed hands.
type PlayerView struct {
	ID     string `json:"id"`
	Name   string `json:"name"`
	Avatar int    `json:"avatar"`
	// Hat is the hat worn on the avatar (one of Hats); absent without one.
	Hat string `json:"hat,omitempty"`
	// Heat is how hot the player is running, 1..3, from their streak of
	// hands won in a row (2, 3, 4+); absent when not on a streak.
	Heat   int    `json:"heat,omitempty"`
	Voice  string `json:"voice"`            // off | on | muted
	Muted  bool   `json:"muted,omitempty"`  // chat muted by the host
	Mucked bool   `json:"mucked,omitempty"` // declined to show at the showdown
	Camera bool   `json:"camera,omitempty"` // video on (browser to browser)
	// Equity is the seat's share of the pot in percent during a run-out.
	Equity *float64 `json:"equity,omitempty"`
	// TimeBank is the player's remaining extra thinking time in seconds.
	TimeBank int `json:"time_bank,omitempty"`
	// Place is the final placement once the player is out (no rebuy) or the
	// table ended; 0 = still playing.
	Place         int         `json:"place,omitempty"`
	Stack         int64       `json:"stack"`
	Status        string      `json:"status"`
	Connected     bool        `json:"connected"`
	InHand        bool        `json:"in_hand"`
	Folded        bool        `json:"folded"`
	AllIn         bool        `json:"all_in"`
	BetThisStreet int64       `json:"bet_this_street"`
	TotalBet      int64       `json:"total_bet"`
	HoleCards     []string    `json:"hole_cards,omitempty"`
	LastAction    *LastAction `json:"last_action"`
	// Account is the handle of the profile this seat belongs to, absent
	// for a guest. It is the badge at the table, nothing more.
	Account string `json:"account,omitempty"`
	// Bot marks a seat played by a program rather than a person. The client
	// declares it when it joins; nobody verifies it.
	Bot bool `json:"bot,omitempty"`
	// HandDescription and BestCards describe a revealed hand against the
	// current board (they follow every run-out street); only set for seats
	// whose hole cards are fully revealed.
	HandDescription string   `json:"hand_description,omitempty"`
	BestCards       []string `json:"best_cards,omitempty"`
}

// LastAction is the most recent action of a player in the current hand.
type LastAction struct {
	Kind   string `json:"kind"`
	Amount int64  `json:"amount"`
}

// HandView is the current hand; nil while the table idles.
type HandView struct {
	Street     string    `json:"street"`
	Board      []string  `json:"board"`
	ButtonSeat int       `json:"button_seat"`
	SBSeat     int       `json:"sb_seat"`
	BBSeat     int       `json:"bb_seat"`
	ToActSeat  *int      `json:"to_act_seat"`
	DeadlineTS *int64    `json:"deadline_ts"`
	CurrentBet int64     `json:"current_bet"`
	MinRaiseTo int64     `json:"min_raise_to"`
	Pots       []PotView `json:"pots"`
	Phase      string    `json:"phase"` // betting | runout | showdown | result
	// RabbitCards are the cards that would have completed the board (rabbit
	// hunt in the result phase); absent otherwise.
	RabbitCards []string `json:"rabbit_cards,omitempty"`
	// PhaseEndsTS is when the showdown or result phase ends (the next deal
	// follows the result phase); absent while betting.
	PhaseEndsTS int64 `json:"phase_ends_ts,omitempty"`
	// Board2 is the second board when the hand is run twice.
	Board2 []string `json:"board2,omitempty"`
	// StraddleSeat is the seat that posted a straddle this hand.
	StraddleSeat *int `json:"straddle_seat,omitempty"`
	// TimeBankActive: the player on turn is spending their time bank.
	TimeBankActive bool `json:"time_bank_active,omitempty"`
	// RunTwice is true once everyone agreed to run it twice.
	RunTwice bool `json:"run_twice,omitempty"`
	// RunTwiceEndsTS is when the run-it-twice vote closes (during a run-out).
	RunTwiceEndsTS int64 `json:"run_twice_ends_ts,omitempty"`
}

// PotView is one pot with the seats that can win it.
type PotView struct {
	Amount        int64 `json:"amount"`
	EligibleSeats []int `json:"eligible_seats"`
}

// NoteView is one thing worth noticing about the board, with the rank or
// suit that makes it concrete where there is one.
type NoteView struct {
	ID   string `json:"id"`
	Rank string `json:"rank,omitempty"`
	Suit string `json:"suit,omitempty"`
}

// You is the recipient-specific part of a snapshot.
type You struct {
	Role            string       `json:"role"`
	IsAdmin         bool         `json:"is_admin"`
	PlayerID        string       `json:"player_id,omitempty"`
	Seat            *int         `json:"seat,omitempty"`
	Options         *OptionsView `json:"options"`
	HandDescription string       `json:"hand_description"`
	CanRebuy        bool         `json:"can_rebuy"`
	CanShowCards    bool         `json:"can_show_cards"`
	// PreAction is the pending automatic action ("none", "check_fold", "call_any").
	PreAction string `json:"pre_action"`
	// BestCards are the recipient's cards that make their current hand.
	BestCards []string `json:"best_cards,omitempty"`
	// HandCategory ranks that hand the way the record does (0 high card ..
	// 8 straight flush), so a client can mark it in the hand rankings
	// without parsing HandDescription. Absent when there is no hand, and
	// withheld along with HandDescription where the instance serves no
	// player help.
	HandCategory *int `json:"hand_category,omitempty"`
	// HandRoyal tells the royal flush from any other straight flush.
	HandRoyal bool `json:"hand_royal,omitempty"`
	// HandRanks are the ranks that name the hand, most significant first
	// ("K" and "9" for kings and nines), in the spelling the cards use.
	// With HandCategory they are enough to write HandDescription in any
	// language, which is why a client never has to parse the English one.
	HandRanks []string `json:"hand_ranks,omitempty"`
	// Notes read the board back to the recipient: what it threatens for
	// anyone, and what their own hand can still become. Ids, because the
	// client has the words in the player's language. Absent before the
	// flop, where there is no board to read.
	Notes []NoteView `json:"notes,omitempty"`
	// CanRabbitHunt is true in the result phase when the board was not dealt
	// out and rabbit hunting is allowed.
	CanRabbitHunt bool `json:"can_rabbit_hunt"`
	// PendingSeat is the seat the player moves to at the next deal.
	PendingSeat *int `json:"pending_seat,omitempty"`
	// CanChangeSeat is false during the seat-change cooldown.
	CanChangeSeat bool `json:"can_change_seat"`
	// Straddle: the player posts a straddle whenever they are left of the
	// big blind (table setting allow_straddle).
	Straddle bool `json:"straddle,omitempty"`
	// CanRunTwice: the player may still answer the run-it-twice vote.
	CanRunTwice bool `json:"can_run_twice,omitempty"`
	// RunTwiceVote is the player's answer once given.
	RunTwiceVote *bool `json:"run_twice_vote,omitempty"`
}

// OptionsView lists the legal actions when it is the recipient's turn.
type OptionsView struct {
	Fold  bool       `json:"fold"`
	Check bool       `json:"check"`
	Call  int64      `json:"call"`
	Raise *RaiseView `json:"raise"`
	AllIn int64      `json:"all_in"`
}

// RaiseView is the legal raise-to interval.
type RaiseView struct {
	Min int64 `json:"min"`
	Max int64 `json:"max"`
}

// LeaderboardEntry is one row of the table leaderboard.
type LeaderboardEntry struct {
	Name       string `json:"name"`
	Stack      int64  `json:"stack"`
	Net        int64  `json:"net"`
	HandsWon   int    `json:"hands_won"`
	BiggestPot int64  `json:"biggest_pot"`
	// Statistics (omitted when zero): hands dealt in, hands with chips put
	// in voluntarily preflop, showdowns reached and won, final placement.
	HandsPlayed  int `json:"hands_played,omitempty"`
	VPIPHands    int `json:"vpip_hands,omitempty"`
	Showdowns    int `json:"showdowns,omitempty"`
	ShowdownsWon int `json:"showdowns_won,omitempty"`
	Place        int `json:"place,omitempty"`
}

// EventsPayload carries the events that led to the following snapshot.
type EventsPayload struct {
	HandNumber int     `json:"hand_number"`
	Events     []Event `json:"events"`
}

// Event is one hand or table event (docs/protocol.md §8.4). Only the fields
// relevant to Kind are present.
type Event struct {
	Seq  int    `json:"seq"`
	TS   int64  `json:"ts"`
	Kind string `json:"kind"`

	Seat        *int             `json:"seat,omitempty"`
	Name        string           `json:"name,omitempty"`
	Amount      *int64           `json:"amount,omitempty"`
	Delta       *int64           `json:"delta,omitempty"`
	AllIn       *bool            `json:"all_in,omitempty"`
	Action      string           `json:"action,omitempty"`      // action: fold|check|call|bet|raise
	Blind       string           `json:"blind,omitempty"`       // blind_posted: small|big
	ResolvedAs  string           `json:"resolved_as,omitempty"` // timeout: check|fold
	Street      string           `json:"street,omitempty"`
	Cards       []string         `json:"cards,omitempty"`
	Pots        []PotView        `json:"pots,omitempty"`
	Reveals     []Reveal         `json:"reveals,omitempty"`
	PotIndex    *int             `json:"pot_index,omitempty"`
	Description string           `json:"description,omitempty"`
	Results     *HandResults     `json:"results,omitempty"`
	Reason      string           `json:"reason,omitempty"`
	Fields      []string         `json:"fields,omitempty"`
	ButtonSeat  *int             `json:"button_seat,omitempty"`
	SBSeat      *int             `json:"sb_seat,omitempty"`
	BBSeat      *int             `json:"bb_seat,omitempty"`
	Blinds      *Blinds          `json:"blinds,omitempty"`
	Ante        *int64           `json:"ante,omitempty"`
	Stacks      map[string]int64 `json:"stacks,omitempty"` // seat -> stack (JSON object keys are strings)
	Board       int              `json:"board,omitempty"`  // street_dealt / pot_awarded: 2 = second board (run it twice)
}

// Blinds in a hand_started event.
type Blinds struct {
	Small int64 `json:"small"`
	Big   int64 `json:"big"`
}

// Reveal is one revealed hand. Best (the five cards forming the hand) is
// present from the flop on.
type Reveal struct {
	Seat        int      `json:"seat"`
	Cards       []string `json:"cards"` // a hidden card of a partial reveal is ""
	Description string   `json:"description"`
	Best        []string `json:"best,omitempty"`
}

// HandResults is the hand_ended payload.
type HandResults struct {
	Pots  []PotResult           `json:"pots"`
	Seats map[string]SeatResult `json:"seats"` // seat -> result
}

// PotResult is the outcome of one pot.
type PotResult struct {
	Index       int         `json:"index"`
	Amount      int64       `json:"amount"`
	Winners     []PotWinner `json:"winners"`
	Description string      `json:"description"`
	Board       int         `json:"board,omitempty"` // 1 or 2 when the hand was run twice
}

// PotWinner is one recipient of a pot.
type PotWinner struct {
	Seat   int   `json:"seat"`
	Amount int64 `json:"amount"`
}

// SeatResult is one player's outcome.
type SeatResult struct {
	Net         int64    `json:"net"`
	Won         int64    `json:"won"`
	Folded      bool     `json:"folded"`
	Revealed    bool     `json:"revealed"`
	Cards       []string `json:"cards,omitempty"`
	Description string   `json:"description,omitempty"`
	Best        []string `json:"best,omitempty"` // the five cards making the hand
}

// ChatMessage is one chat line (server → client "chat" and history entries).
type ChatMessage struct {
	ID         int64  `json:"id"`
	AuthorKind string `json:"author_kind"` // player | spectator | admin | system
	AuthorName string `json:"author_name"`
	Text       string `json:"text"`
	TS         int64  `json:"ts"`
}

// ChatHistory is sent on connect.
type ChatHistory struct {
	Messages []ChatMessage `json:"messages"`
}

// ChatRemoved announces a moderated message.
type ChatRemoved struct {
	ID int64 `json:"id"`
}

// Ack confirms a command.
type Ack struct {
	ID string `json:"id"`
}

// ErrorPayload reports a rejected command or protocol problem.
type ErrorPayload struct {
	ID      string `json:"id,omitempty"`
	Code    string `json:"code"`
	Message string `json:"message"`
}

// Kicked precedes close code 4005.
type Kicked struct {
	Reason string `json:"reason"`
}

// TableEnded carries the final standings.
type TableEnded struct {
	FinalLeaderboard []LeaderboardEntry `json:"final_leaderboard"`
}

// RoundResult is the final standing of a finished round. It outlives the
// round itself: a new round on the same table resets every stack and
// statistic, so this is the only place the result is still readable.
type RoundResult struct {
	EndedAt   int64              `json:"ended_at"`
	Hands     int                `json:"hands"`
	Standings []LeaderboardEntry `json:"standings"`
}

// TableStandings is a table's whole record: every round it has played and
// the all-time totals summed from them. Rounds survive the restart that
// puts the stacks back to the start money, which `last_round` in the
// snapshot could only do for the one round just finished.
type TableStandings struct {
	TableID   string          `json:"table_id"`
	TableName string          `json:"table_name"`
	Rounds    []RoundStanding `json:"rounds"`
	AllTime   []AllTimeEntry  `json:"all_time"`
	// Session is the same board over the current session only: the rounds
	// played one after another without a long break, the newest of them
	// recent. A group that meets every week on the same table wants
	// tonight, not the year. SessionFrom is the index of the first round of
	// it, 0 when no finished round belongs to the current session.
	Session     []AllTimeEntry `json:"session"`
	SessionFrom int            `json:"session_from"`
}

// RoundHighlight is the biggest pot of a round: who took it (several on a
// split), how much, at which hand and with what.
type RoundHighlight struct {
	Hand        int      `json:"hand"`
	Amount      int64    `json:"amount"`
	Winners     []string `json:"winners"`
	Description string   `json:"description,omitempty"`
}

// RoundLine is one player's result in one round, for the history of a
// player and the chart of the board over the rounds.
type RoundLine struct {
	Round    int   `json:"round"`
	Net      int64 `json:"net"`
	Place    int   `json:"place,omitempty"`
	HandsWon int   `json:"hands_won"`
}

// RoundStanding is one finished round of a table, oldest first. Index
// counts the rounds of that table from 1.
type RoundStanding struct {
	Index      int                `json:"index"`
	RoundStart int                `json:"round_start"`
	Hands      int                `json:"hands"`
	EndedAt    int64              `json:"ended_at"`
	BigBlind   int64              `json:"big_blind"`
	Standings  []LeaderboardEntry `json:"standings"`
	// BiggestPot is the round's biggest pot; absent for rounds recorded
	// before it was kept and for a round without a hand.
	BiggestPot *RoundHighlight `json:"biggest_pot,omitempty"`
}

// AllTimeEntry is one player's total across every finished round of a
// table. Players are the same player across rounds by profile where they
// have one and by name otherwise, which is what a guest is known by.
type AllTimeEntry struct {
	Name   string `json:"name"`
	Handle string `json:"handle,omitempty"`
	Avatar int    `json:"avatar"`
	Bot    bool   `json:"bot,omitempty"`
	// Rounds played and rounds finished in first place.
	Rounds int `json:"rounds"`
	Wins   int `json:"wins"`
	// Net is the sum of the round results (stack minus everything bought
	// in), which is the money the player is up or down at this table.
	Net          int64 `json:"net"`
	HandsPlayed  int   `json:"hands_played"`
	HandsWon     int   `json:"hands_won"`
	BiggestPot   int64 `json:"biggest_pot"`
	VPIPHands    int   `json:"vpip_hands,omitempty"`
	Showdowns    int   `json:"showdowns,omitempty"`
	ShowdownsWon int   `json:"showdowns_won,omitempty"`
	// BestPlace is the best placement reached, 0 when never placed.
	BestPlace  int   `json:"best_place,omitempty"`
	LastPlayed int64 `json:"last_played"`
	// History is the player's result in every round they sat in, oldest
	// first.
	History []RoundLine `json:"history"`
}

// Pong answers a ping.
type Pong struct {
	ServerTS int64 `json:"server_ts"`
}

// ---- helpers ----------------------------------------------------------------------

// Int returns a pointer to v (for optional fields).
func Int(v int) *int { return &v }

// Int64 returns a pointer to v.
func Int64(v int64) *int64 { return &v }

// Bool returns a pointer to v.
func Bool(v bool) *bool { return &v }

// Encode builds an envelope with the payload marshalled to JSON.
func Encode(typ, id string, payload any) (Envelope, error) {
	env := Envelope{Type: typ, ID: id}
	if payload == nil {
		return env, nil
	}
	b, err := json.Marshal(payload)
	if err != nil {
		return Envelope{}, err
	}
	env.Payload = b
	return env, nil
}

// MustEncode is Encode for payloads that cannot fail to marshal.
func MustEncode(typ, id string, payload any) Envelope {
	env, err := Encode(typ, id, payload)
	if err != nil {
		panic(err)
	}
	return env
}
