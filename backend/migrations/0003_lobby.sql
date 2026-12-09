-- Friends start together: players join a room's lobby, the host starts it
-- and the server fixes the start time so everyone counts down in step.
-- next_code is a rematch offer: the room the first player to ask opened.
ALTER TABLE rooms ADD COLUMN host TEXT;
ALTER TABLE rooms ADD COLUMN start_at INTEGER;
ALTER TABLE rooms ADD COLUMN next_code TEXT;

CREATE TABLE members (
  code TEXT NOT NULL REFERENCES rooms(code) ON DELETE CASCADE,
  player TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 16),
  joined_at INTEGER NOT NULL,
  PRIMARY KEY(code, player)
);
