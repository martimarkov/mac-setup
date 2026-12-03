#@ group: databases
#@ title: Databases
#@ order: 55
#@ default: off
#@ desc: PostgreSQL, Redis, SQLite and GUI clients
# Object-relational database system
brew "postgresql@18"
# Adds support for geographic objects to PostgreSQL
brew "postgis"
# Geospatial Data Abstraction Library
brew "gdal"
# Copy a Postgres database to a target Postgres server
brew "pgcopydb"
# Persistent key-value database, with built-in net interface
brew "redis", restart_service: :changed
# Administration and development platform for PostgreSQL
cask "pgadmin4"
# Browser for SQLite databases
cask "db-browser-for-sqlite"
# Displays the differences between SQLite databases
brew "sqldiff"
