# ============================================================
# Nitika Jain - Spring 2025 Practicum
# Purpose: Connect to a cloud-hosted MySQL DB and see if values have been loaded correctly by making
#some comparisons with total in csv.
# This script is structured with functions and segmented sections for clarity.
# ============================================================
csv_url <- "https://s3.us-east-2.amazonaws.com/artificium.us/datasets/restaurant-visits-139874.csv"


df_orig <- read.csv(csv_url, stringsAsFactors = FALSE)
head(df_orig)


food_total_csv    <- sum(df_orig$FoodBill, na.rm = TRUE)
alcohol_total_csv <- sum(df_orig$AlcoholBill, na.rm = TRUE)
tips_total_csv    <- sum(df_orig$TipAmount, na.rm = TRUE)
grand_total_csv   <- food_total_csv + alcohol_total_csv + tips_total_csv

# Round the CSV totals to whole numbers
food_total_csv    <- round(food_total_csv)
alcohol_total_csv <- round(alcohol_total_csv)
tips_total_csv    <- round(tips_total_csv)
grand_total_csv   <- round(grand_total_csv)

####################################
# 2. Connect to MySQL and Retrieve Totals
####################################
library(DBI)
library(RMySQL)

con <- dbConnect(
  RMySQL::MySQL(),
  host = "mysql-25a8fae2-practicum-cs-5200.f.aivencloud.com",
  port = 10354,
  dbname = "defaultdb",
  user = "avnadmin",
  password = "###",
  sslmode = "REQUIRED"
)

# Query to sum columns from the Billing table.
# IFNULL is used so that a NULL sum returns 0.
food_total_db    <- dbGetQuery(con, "SELECT IFNULL(SUM(FoodBill),0) AS total_food FROM Billing")$total_food
alcohol_total_db <- dbGetQuery(con, "SELECT IFNULL(SUM(AlcoholBill),0) AS total_alcohol FROM Billing")$total_alcohol
tips_total_db    <- dbGetQuery(con, "SELECT IFNULL(SUM(TipAmt),0) AS total_tips FROM Billing")$total_tips
grand_total_db   <- food_total_db + alcohol_total_db + tips_total_db


food_total_db    <- round(food_total_db)
alcohol_total_db <- round(alcohol_total_db)
tips_total_db    <- round(tips_total_db)
grand_total_db   <- round(grand_total_db)

# Disconnect from the database
dbDisconnect(con)

####################################
# 3. Output and Compare the Results
####################################
results <- list(
  csv = list(
    food_total    = food_total_csv,
    alcohol_total = alcohol_total_csv,
    tips_total    = tips_total_csv,
    grand_total   = grand_total_csv
  ),
  db = list(
    food_total    = food_total_db,
    alcohol_total = alcohol_total_db,
    tips_total    = tips_total_db,
    grand_total   = grand_total_db
  ),
  comparison = list(
    food_diff       = abs(food_total_csv - food_total_db),
    alcohol_diff    = abs(alcohol_total_csv - alcohol_total_db),
    tips_diff       = abs(tips_total_csv - tips_total_db),
    grand_total_diff = abs(grand_total_csv - grand_total_db)
  )
)

print(results)
