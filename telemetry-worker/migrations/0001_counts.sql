-- One row per coarse bucket. n is how many reports landed in that bucket.
-- lesson 0 and source '' mean the event does not use that dimension.
CREATE TABLE IF NOT EXISTS counts (
  name TEXT NOT NULL,
  version TEXT NOT NULL,
  region TEXT NOT NULL,
  lang TEXT NOT NULL,
  env TEXT NOT NULL,
  day TEXT NOT NULL,
  lesson INTEGER NOT NULL DEFAULT 0,
  source TEXT NOT NULL DEFAULT '',
  n INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (name, version, region, lang, env, day, lesson, source)
);
