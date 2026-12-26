-- 0026_munkki: a profile's wins, on their way to Munkki.
--
-- A player connects their profile to their Munkki account, and this
-- instance then tells Munkki when they win a round or make a royal flush.
-- Nothing is written here for anybody who has not connected, and nothing at
-- all while MUNKKI_URL is empty. The contract is docs/munkki.md.
CREATE TABLE account_munkki_links (
    account_id TEXT    PRIMARY KEY REFERENCES accounts(id) ON DELETE CASCADE,
    -- What this instance proves itself with. Munkki has only its SHA-256.
    -- It can report wins for this one player and do nothing else.
    secret     TEXT    NOT NULL,
    -- 'gone' once Munkki no longer knows the connection; empty while all is
    -- well.
    trouble    TEXT    NOT NULL DEFAULT '',
    created_at INTEGER NOT NULL
);

-- The wins that have not arrived yet. A row goes when Munkki has taken it,
-- after a day, or with the connection.
CREATE TABLE munkki_events (
    id         TEXT    PRIMARY KEY,
    account_id TEXT    NOT NULL REFERENCES account_munkki_links(account_id) ON DELETE CASCADE,
    kind       TEXT    NOT NULL,
    data       TEXT    NOT NULL,
    at         INTEGER NOT NULL,
    attempts   INTEGER NOT NULL DEFAULT 0,
    next_at    INTEGER NOT NULL
);

CREATE INDEX munkki_events_due ON munkki_events(next_at);
CREATE INDEX munkki_events_account ON munkki_events(account_id);
