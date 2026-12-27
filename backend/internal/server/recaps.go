package server

import (
	"context"
	"crypto/rand"
	"encoding/json"
	"fmt"
	"slices"
	"time"

	"showdown/internal/munkki"
	"showdown/internal/recap"
	"showdown/internal/store"
)

const (
	// recapQuiet is how long after its last round an evening counts as
	// over, and recapAbandoned how long a round that was begun since holds
	// it open without a hand being dealt.
	recapQuiet     = 30 * time.Minute
	recapAbandoned = 2 * time.Hour
)

// makeRecaps queues the recaps of the evenings that are over.
func (s *Server) makeRecaps(ctx context.Context) {
	if s.munkki == nil || ctx.Err() != nil {
		return
	}
	tables, err := s.store.RecapTables(ctx, "")
	if err != nil {
		s.log.Error("recap tables", "err", err)
		return
	}
	for _, t := range tables {
		if err := s.recapTable(ctx, t, false); err != nil {
			s.log.Error("recap", "table", t.TableID, "err", err)
		}
	}
}

// recapDeletedTable tells a table's last evening before its records go: a
// host who tidies up right after the game should not take it from everybody.
func (s *Server) recapDeletedTable(ctx context.Context, tableID string) {
	tables, err := s.store.RecapTables(ctx, tableID)
	if err == nil && len(tables) > 0 {
		err = s.recapTable(ctx, tables[0], true)
	}
	if err != nil {
		s.log.Error("recap before delete", "table", tableID, "err", err)
	}
}

// recapTable queues what is over at one table: every evening but the last,
// and the last one too when nobody is playing on, or when over says so.
func (s *Server) recapTable(ctx context.Context, t store.RecapTableRow, over bool) error {
	rounds, err := s.store.ListRoundStandings(ctx, t.TableID)
	if err != nil {
		return err
	}
	untold := slices.IndexFunc(rounds, func(r store.RoundStandingRow) bool { return r.RoundIndex > t.RecapRound })
	if untold < 0 {
		return nil
	}
	evenings := recap.Evenings(rounds[untold:], sessionGap)
	now := s.now()
	if last := evenings[len(evenings)-1]; !over && !eveningOver(t, last, now) {
		evenings = evenings[:len(evenings)-1]
	}
	for _, evening := range evenings {
		if err := s.queueEvening(ctx, t, evening, now); err != nil {
			return err
		}
	}
	return nil
}

func eveningOver(t store.RecapTableRow, evening []store.RoundStandingRow, now time.Time) bool {
	quiet := func(since int64, d time.Duration) bool { return now.UnixMilli()-since >= d.Milliseconds() }
	if _, last := recap.HandRange(evening); t.LastHand > last {
		return quiet(t.LastDealt, recapAbandoned)
	}
	return quiet(evening[len(evening)-1].EndedAt, recapQuiet)
}

// queueEvening makes the recaps of one evening. One that is too old, from
// before a long downtime, is only noted as told.
func (s *Server) queueEvening(ctx context.Context, t store.RecapTableRow, evening []store.RoundStandingRow, now time.Time) error {
	end := evening[len(evening)-1]
	var rows []store.MunkkiEventRow
	if end.EndedAt >= now.Add(-munkkiKeep).UnixMilli() {
		recaps, err := s.buildRecaps(ctx, t, evening)
		if err != nil {
			return err
		}
		for account, r := range recaps {
			data, err := json.Marshal(r)
			if err != nil {
				return fmt.Errorf("encode recap: %w", err)
			}
			rows = append(rows, store.MunkkiEventRow{
				ID: rand.Text(), AccountID: account, Kind: munkki.KindRecap, Data: data, At: end.EndedAt,
			})
		}
	}
	return s.store.QueueRecaps(ctx, t.TableID, end.RoundIndex, rows)
}

func (s *Server) buildRecaps(ctx context.Context, t store.RecapTableRow, evening []store.RoundStandingRow) (map[string]recap.Recap, error) {
	first, last := recap.HandRange(evening)
	hands, err := s.store.FinishedHands(ctx, t.TableID, first, last)
	if err != nil {
		return nil, err
	}
	results, err := s.store.TableHandResults(ctx, t.TableID, first, last)
	if err != nil {
		return nil, err
	}
	pots, err := s.store.ListRoundHighlights(ctx, t.TableID)
	if err != nil {
		return nil, err
	}
	from, to := evening[0].RoundIndex, evening[len(evening)-1].RoundIndex
	pots = slices.DeleteFunc(pots, func(p store.RoundHighlightRow) bool { return p.RoundIndex < from || p.RoundIndex > to })
	return recap.Build(recap.Evening{Variant: t.Variant, Rounds: evening, Pots: pots, Hands: hands, Results: results}), nil
}
