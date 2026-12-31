-- 0028_muffin: profiles whose player asked for a code to see them in Muffin.
--
-- Muffin alone knows whether the code was used. The row only says that it may
-- be told about a new name or version, and goes once it answers that the
-- profile is not connected. The contract is docs/muffin.md.
CREATE TABLE account_muffin_links (
    account_id TEXT    PRIMARY KEY REFERENCES accounts(id) ON DELETE CASCADE,
    -- When the last code was handed out. Until that has expired, "not
    -- connected" may only mean "not yet".
    asked_at   INTEGER NOT NULL
);
