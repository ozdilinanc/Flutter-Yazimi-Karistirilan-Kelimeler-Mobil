-- Per-question answers and the points, so a later player can race the
-- earlier one's run ("ghost"). The server never knows the questions: the
-- app derives them from the room code and scores both runs itself.
ALTER TABLE results ADD COLUMN points INTEGER NOT NULL DEFAULT 0;
ALTER TABLE results ADD COLUMN answers TEXT NOT NULL DEFAULT '[]';
