-- 0027_munkki_recap: an evening's recap instead of single wins.
--
-- recap_key is what a recap is encrypted with. The phone gets it inside the
-- QR code; the receiver never does, which is why it cannot be made from the
-- secret. A connection from before has none and its phone cannot be given
-- one, so the player has to connect again.
ALTER TABLE account_munkki_links ADD COLUMN recap_key TEXT NOT NULL DEFAULT '';
UPDATE account_munkki_links SET trouble = 'gone';

-- recap_round is the last round that is in a recap already. What was played
-- before this existed stays untold.
ALTER TABLE tables ADD COLUMN recap_round INTEGER NOT NULL DEFAULT 0;
UPDATE tables SET recap_round = COALESCE(
    (SELECT MAX(round_index) FROM round_standings WHERE round_standings.table_id = tables.id), 0);
