-- Friend quiz rooms. No accounts: a room is a code, a player is a random
-- id the app generates once. Nothing personal is stored.
CREATE TABLE rooms (
  code TEXT PRIMARY KEY CHECK(length(code) = 6),
  created_at INTEGER NOT NULL
);
CREATE INDEX rooms_created ON rooms(created_at);

CREATE TABLE results (
  code TEXT NOT NULL REFERENCES rooms(code) ON DELETE CASCADE,
  player TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 16),
  correct INTEGER NOT NULL,
  total INTEGER NOT NULL,
  millis INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY(code, player),
  CHECK(total BETWEEN 1 AND 50),
  CHECK(correct BETWEEN 0 AND total),
  CHECK(millis BETWEEN 1000 AND 3600000)
);
