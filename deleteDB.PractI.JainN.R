# deleteDB.PractI.JainNF.R
# Author: Nitika Jain
# Semester: Spring 2025
# Description: This script connects to the MySQL database and deletes all tables to reset the schema.

library(DBI)
library(RMySQL)

#MySQL connection details:
host <- "mysql-25a8fae2-practicum-cs-5200.f.aivencloud.com"
port <- 10354
dbname <- "defaultdb"
user <- "avnadmin"
password <- "###"


con <- dbConnect(
  MySQL(),
  host = host,
  port = port,
  dbname = dbname,
  user = user,
  password = password,
  sslmode = "REQUIRED"
)

# Retrieve all table names from the database
tables <- dbListTables(con)

# Disable foreign key checks to avoid constraint issues for bulk delete
dbExecute(con, "SET FOREIGN_KEY_CHECKS = 0;")

# Drop all tables 
for (table in tables) {
  drop_query <- paste0("DROP TABLE IF EXISTS ", table, ";")
  dbExecute(con, drop_query)
  print(paste("Dropped table:", table))
}

dbExecute(con, "SET FOREIGN_KEY_CHECKS = 1;")

dbDisconnect(con)

print("All tables dropped successfully! Database reset completed.")
