-- 0029_revoked_family: the shared ID of the operator's apps (REVOKED_FAMILY),
-- for players who allowed it when they signed in with revoked.
--
-- It only counts together with the issuer, and it never finds a profile: that
-- stays (issuer, subject). Both are empty without the player's consent.
ALTER TABLE account_identities ADD COLUMN family         TEXT NOT NULL DEFAULT '';
ALTER TABLE account_identities ADD COLUMN family_subject TEXT NOT NULL DEFAULT '';
