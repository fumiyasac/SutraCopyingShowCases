-- Kanazawa Walk schema. Charset and collation are pinned (spec §06) so LIKE
-- is case- and accent-insensitive and strings compare unicode-correctly.
-- Dates are stored in UTC via DATETIME(3); the caller is expected to have
-- converted to UTC before insert.

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS photos (
  id         VARCHAR(64)  NOT NULL PRIMARY KEY,
  asset_key  VARCHAR(128) NOT NULL,
  alt        VARCHAR(512) NOT NULL,
  caption    VARCHAR(512) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS places (
  id         VARCHAR(64)  NOT NULL PRIMARY KEY,
  category   ENUM('FOOD','SHOPPING','SIGHTS','STAYS','EVENTS') NOT NULL,
  title      VARCHAR(256) NOT NULL,
  area       VARCHAR(128) NOT NULL,
  summary    TEXT NOT NULL,
  notes      TEXT NULL,
  is_sample  TINYINT(1)   NOT NULL DEFAULT 0,
  -- Events only. NULL for non-event rows. Stored UTC.
  starts_at  DATETIME(3)  NULL,
  ends_at    DATETIME(3)  NULL,
  INDEX idx_places_category (category),
  INDEX idx_places_events_ends (category, ends_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Ordered join: the first photo (position 0) is the cover.
CREATE TABLE IF NOT EXISTS place_photos (
  place_id  VARCHAR(64) NOT NULL,
  position  INT         NOT NULL,
  photo_id  VARCHAR(64) NOT NULL,
  PRIMARY KEY (place_id, position),
  UNIQUE KEY uq_place_photo (place_id, photo_id),
  CONSTRAINT fk_pp_place FOREIGN KEY (place_id) REFERENCES places(id) ON DELETE CASCADE,
  CONSTRAINT fk_pp_photo FOREIGN KEY (photo_id) REFERENCES photos(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS stories (
  id             VARCHAR(64)  NOT NULL PRIMARY KEY,
  title          VARCHAR(256) NOT NULL,
  summary        TEXT NOT NULL,
  -- Stored UTC. The seeder converts from the fixture's +09:00 before write.
  published_at   DATETIME(3)  NOT NULL,
  minutes        INT          NOT NULL,
  cover_photo_id VARCHAR(64)  NOT NULL,
  INDEX idx_stories_pub (published_at, id),
  CONSTRAINT fk_stories_cover FOREIGN KEY (cover_photo_id) REFERENCES photos(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS story_paragraphs (
  story_id   VARCHAR(64) NOT NULL,
  position   INT         NOT NULL,
  body_text  TEXT        NOT NULL,
  photo_id   VARCHAR(64) NULL,
  PRIMARY KEY (story_id, position),
  CONSTRAINT fk_sp_story FOREIGN KEY (story_id) REFERENCES stories(id) ON DELETE CASCADE,
  CONSTRAINT fk_sp_photo FOREIGN KEY (photo_id) REFERENCES photos(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS story_tags (
  story_id VARCHAR(64) NOT NULL,
  position INT         NOT NULL,
  tag      VARCHAR(64) NOT NULL,
  PRIMARY KEY (story_id, position),
  INDEX idx_story_tags_tag (tag),
  CONSTRAINT fk_st_story FOREIGN KEY (story_id) REFERENCES stories(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS story_places (
  story_id VARCHAR(64) NOT NULL,
  place_id VARCHAR(64) NOT NULL,
  position INT         NOT NULL,
  PRIMARY KEY (story_id, place_id),
  UNIQUE KEY uq_story_place_pos (story_id, position),
  CONSTRAINT fk_spl_story FOREIGN KEY (story_id) REFERENCES stories(id) ON DELETE CASCADE,
  CONSTRAINT fk_spl_place FOREIGN KEY (place_id) REFERENCES places(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS itineraries (
  id             VARCHAR(64)  NOT NULL PRIMARY KEY,
  title          VARCHAR(256) NOT NULL,
  summary        TEXT NOT NULL,
  cover_photo_id VARCHAR(64)  NOT NULL,
  CONSTRAINT fk_it_cover FOREIGN KEY (cover_photo_id) REFERENCES photos(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS itinerary_stops (
  itinerary_id  VARCHAR(64) NOT NULL,
  position      INT         NOT NULL,
  place_id      VARCHAR(64) NOT NULL,
  stay_minutes  INT         NOT NULL,
  next_minutes  INT         NOT NULL,
  next_mode     ENUM('WALK','BUS') NULL,
  PRIMARY KEY (itinerary_id, position),
  CONSTRAINT fk_is_it    FOREIGN KEY (itinerary_id) REFERENCES itineraries(id) ON DELETE CASCADE,
  CONSTRAINT fk_is_place FOREIGN KEY (place_id)     REFERENCES places(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- The home "slots" are fixed: hero, picks, stories, itineraries. Instead of
-- four tables we use one with a slot name and an ordered position. The
-- resolver reads it by slot and joins to the right aggregate.
CREATE TABLE IF NOT EXISTS home_slots (
  slot      ENUM('HERO','PICK','STORY','ITINERARY') NOT NULL,
  position  INT NOT NULL,
  ref_id    VARCHAR(64) NOT NULL,
  PRIMARY KEY (slot, position)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
