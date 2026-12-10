\set ON_ERROR_STOP on
CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.appearances;
CREATE TABLE raw.appearances (
  "appearance_id" TEXT,
  "game_id" TEXT,
  "player_id" TEXT,
  "player_club_id" TEXT,
  "player_current_club_id" TEXT,
  "date" TEXT,
  "player_name" TEXT,
  "competition_id" TEXT,
  "yellow_cards" TEXT,
  "red_cards" TEXT,
  "goals" TEXT,
  "assists" TEXT,
  "minutes_played" TEXT
);

DROP TABLE IF EXISTS raw.club_games;
CREATE TABLE raw.club_games (
  "game_id" TEXT,
  "club_id" TEXT,
  "own_goals" TEXT,
  "own_position" TEXT,
  "own_manager_name" TEXT,
  "opponent_id" TEXT,
  "opponent_goals" TEXT,
  "opponent_position" TEXT,
  "opponent_manager_name" TEXT,
  "hosting" TEXT,
  "is_win" TEXT
);

DROP TABLE IF EXISTS raw.clubs;
CREATE TABLE raw.clubs (
  "club_id" TEXT,
  "club_code" TEXT,
  "name" TEXT,
  "domestic_competition_id" TEXT,
  "total_market_value" TEXT,
  "squad_size" TEXT,
  "average_age" TEXT,
  "foreigners_number" TEXT,
  "foreigners_percentage" TEXT,
  "national_team_players" TEXT,
  "stadium_name" TEXT,
  "stadium_seats" TEXT,
  "net_transfer_record" TEXT,
  "coach_name" TEXT,
  "last_season" TEXT,
  "filename" TEXT,
  "url" TEXT
);

DROP TABLE IF EXISTS raw.competitions;
CREATE TABLE raw.competitions (
  "competition_id" TEXT,
  "competition_code" TEXT,
  "name" TEXT,
  "sub_type" TEXT,
  "type" TEXT,
  "country_id" TEXT,
  "country_name" TEXT,
  "domestic_league_code" TEXT,
  "confederation" TEXT,
  "total_clubs" TEXT,
  "url" TEXT
);

DROP TABLE IF EXISTS raw.countries;
CREATE TABLE raw.countries (
  "country_id" TEXT,
  "country_name" TEXT,
  "country_code" TEXT,
  "confederation" TEXT,
  "total_clubs" TEXT,
  "total_players" TEXT,
  "average_age" TEXT,
  "url" TEXT
);

DROP TABLE IF EXISTS raw.game_events;
CREATE TABLE raw.game_events (
  "game_event_id" TEXT,
  "date" TEXT,
  "game_id" TEXT,
  "minute" TEXT,
  "type" TEXT,
  "club_id" TEXT,
  "club_name" TEXT,
  "player_id" TEXT,
  "description" TEXT,
  "player_in_id" TEXT,
  "player_assist_id" TEXT
);

DROP TABLE IF EXISTS raw.game_lineups;
CREATE TABLE raw.game_lineups (
  "game_lineups_id" TEXT,
  "date" TEXT,
  "game_id" TEXT,
  "player_id" TEXT,
  "club_id" TEXT,
  "player_name" TEXT,
  "type" TEXT,
  "position" TEXT,
  "number" TEXT,
  "team_captain" TEXT
);

DROP TABLE IF EXISTS raw.games;
CREATE TABLE raw.games (
  "game_id" TEXT,
  "competition_id" TEXT,
  "season" TEXT,
  "round" TEXT,
  "date" TEXT,
  "home_club_id" TEXT,
  "away_club_id" TEXT,
  "home_club_goals" TEXT,
  "away_club_goals" TEXT,
  "home_club_position" TEXT,
  "away_club_position" TEXT,
  "home_club_manager_name" TEXT,
  "away_club_manager_name" TEXT,
  "stadium" TEXT,
  "attendance" TEXT,
  "referee" TEXT,
  "url" TEXT,
  "home_club_formation" TEXT,
  "away_club_formation" TEXT,
  "home_club_name" TEXT,
  "away_club_name" TEXT,
  "aggregate" TEXT,
  "competition_type" TEXT
);

DROP TABLE IF EXISTS raw.national_teams;
CREATE TABLE raw.national_teams (
  "national_team_id" TEXT,
  "name" TEXT,
  "team_code" TEXT,
  "country_id" TEXT,
  "country_name" TEXT,
  "country_code" TEXT,
  "confederation" TEXT,
  "team_image_url" TEXT,
  "squad_size" TEXT,
  "average_age" TEXT,
  "foreigners_number" TEXT,
  "foreigners_percentage" TEXT,
  "total_market_value" TEXT,
  "coach_name" TEXT,
  "fifa_ranking" TEXT,
  "last_season" TEXT,
  "url" TEXT
);

DROP TABLE IF EXISTS raw.player_valuations;
CREATE TABLE raw.player_valuations (
  "player_id" TEXT,
  "date" TEXT,
  "market_value_in_eur" TEXT,
  "current_club_name" TEXT,
  "current_club_id" TEXT,
  "player_club_domestic_competition_id" TEXT
);

DROP TABLE IF EXISTS raw.players;
CREATE TABLE raw.players (
  "player_id" TEXT,
  "first_name" TEXT,
  "last_name" TEXT,
  "name" TEXT,
  "last_season" TEXT,
  "current_club_id" TEXT,
  "player_code" TEXT,
  "country_of_birth" TEXT,
  "city_of_birth" TEXT,
  "country_of_citizenship" TEXT,
  "date_of_birth" TEXT,
  "sub_position" TEXT,
  "position" TEXT,
  "foot" TEXT,
  "height_in_cm" TEXT,
  "contract_expiration_date" TEXT,
  "agent_name" TEXT,
  "image_url" TEXT,
  "international_caps" TEXT,
  "international_goals" TEXT,
  "current_national_team_id" TEXT,
  "url" TEXT,
  "current_club_domestic_competition_id" TEXT,
  "current_club_name" TEXT,
  "market_value_in_eur" TEXT,
  "highest_market_value_in_eur" TEXT
);

DROP TABLE IF EXISTS raw.transfers;
CREATE TABLE raw.transfers (
  "player_id" TEXT,
  "transfer_date" TEXT,
  "transfer_season" TEXT,
  "from_club_id" TEXT,
  "to_club_id" TEXT,
  "from_club_name" TEXT,
  "to_club_name" TEXT,
  "transfer_fee" TEXT,
  "market_value_in_eur" TEXT,
  "player_name" TEXT
);
