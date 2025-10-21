
# ============================================================
# Nitika Jain - Spring 2025 Practicum
# Purpose: Connect to a cloud-hosted MySQL DB and loads the data from the url into the db
#based on the schema and ERD.
# This script is structured with functions and segmented sections for clarity.
# ============================================================

library(DBI)
library(RMySQL)
library(lubridate)

# Converts R values into SQL-literals or "NULL" for use in SQL statements.
quote_or_null <- function(con, x) {
  if (inherits(x, "Date")) {
    return(dbQuoteString(con, format(x, "%Y-%m-%d")))
  } else if (is.character(x)) {
    # Treat empty string, "NA", or "0000-00-00" as NA.
    x[x %in% c("", "NA", "0000-00-00")] <- NA
    out <- ifelse(is.na(x), "NULL", dbQuoteString(con, x))
    return(out)
  } else if (is.numeric(x)) {
    out <- ifelse(is.na(x), "NULL", as.character(x))
    return(out)
  } else {
    return(ifelse(is.na(x), "NULL", dbQuoteString(con, x)))
  }
}


build_values_string <- function(df, con) {
  row_values <- apply(df, 1, function(row) {
    vals <- mapply(function(x) quote_or_null(con, x), row, USE.NAMES = FALSE)
    paste0("(", paste(vals, collapse = ", "), ")")
  })
  paste(row_values, collapse = ",\n")
}


# 2. Read CSV from URL and Clean Data

read_and_clean_data <- function(csv_url) {
  df.orig <- read.csv(csv_url, stringsAsFactors = FALSE)
  
  # Clean VisitDate: if value is "" or "0000-00-00", set to NA; otherwise convert to Date.
  df.orig$VisitDate <- as.Date(ifelse(df.orig$VisitDate %in% c("", "0000-00-00"), NA, df.orig$VisitDate),
                               format = "%Y-%m-%d")
  
  # Clean ServerBirthDate using lubridate::mdy().
  df.orig$ServerBirthDate <- ifelse(df.orig$ServerBirthDate %in% c("", "0000-00-00"), NA, df.orig$ServerBirthDate)
  df.orig$ServerBirthDate <- mdy(df.orig$ServerBirthDate)
  
  # Clean StartDateHired and EndDateHired.
  df.orig$StartDateHired <- as.Date(ifelse(df.orig$StartDateHired %in% c("", "0000-00-00"), NA, df.orig$StartDateHired),
                                    format = "%Y-%m-%d")
  df.orig$EndDateHired <- as.Date(ifelse(df.orig$EndDateHired %in% c("", "0000-00-00", "9999-99-99"), NA, df.orig$EndDateHired),
                                  format = "%Y-%m-%d")
  
  # For PartySize: convert sentinel 99 to NA.
  df.orig$PartySize <- ifelse(df.orig$PartySize == 99, NA, df.orig$PartySize)
  
  # Convert orderedAlcohol: standardize to "1" or "0"
  df.orig$orderedAlcohol <- ifelse(df.orig$orderedAlcohol %in% c("yes", "Yes", "TRUE", "True", "1"), "1",
                                   ifelse(df.orig$orderedAlcohol %in% c("no", "No", "FALSE", "False", "0"), "0", NA))
  
  return(df.orig)
}

###############################################################################
# 3. Database Connection 
###############################################################################
connect_to_db <- function() {
  con <- dbConnect(
    MySQL(),
    host = "mysql-25a8fae2-practicum-cs-5200.f.aivencloud.com",
    port = 10354,
    dbname = "defaultdb",
    user = "avnadmin",
    password = "###",
    sslmode = "REQUIRED"
  )
  return(con)
}

disconnect_db <- function(con) {
  dbDisconnect(con)
}


# 4. Functions to Insert Master Tables

insertPaymentTypes <- function(df, con) {
  payment_types <- unique(df$PaymentMethod)
  for (ptype in payment_types) {
    val <- quote_or_null(con, ptype)
    query <- sprintf("INSERT IGNORE INTO PaymentType (PaymentMethod) VALUES (%s)", val)
    dbExecute(con, query)
  }
}

insertMeals <- function(df, con) {
  meals <- unique(df$MealType)
  for (m in meals) {
    val <- quote_or_null(con, m)
    query <- sprintf("INSERT IGNORE INTO Meal (MealType) VALUES (%s)", val)
    dbExecute(con, query)
  }
}

insertRestaurants <- function(df, con) {
  # In our schema, the column name is RestaurantName.
  restaurants <- unique(df$Restaurant)
  for (r in restaurants) {
    val <- quote_or_null(con, r)
    query <- sprintf("INSERT IGNORE INTO Restaurant (RestaurantName) VALUES (%s)", val)
    dbExecute(con, query)
  }
}

insertServers <- function(df, con) {
  # Create a unique data frame of server records.
  server_cols <- c("ServerEmpID", "ServerName", "HourlyRate", "ServerBirthDate",
                   "ServerTIN", "StartDateHired", "EndDateHired", "Restaurant")
  server_data <- df[ , server_cols]
  server_data <- server_data[!duplicated(server_data), ]
  
  for (i in 1:nrow(server_data)) {
    row_i <- server_data[i, ]
    query <- sprintf("
      INSERT IGNORE INTO Server (
        ServerEmpID, ServerName, HourlyRate, ServerBirthDate, ServerTIN, 
        StartDateHired, EndDateHired, RestaurantID
      ) VALUES (
        %s, %s, %s, %s, %s, %s, %s,
        (SELECT RestaurantID FROM Restaurant WHERE RestaurantName = %s LIMIT 1)
      )
    ",
                     quote_or_null(con, row_i$ServerEmpID),
                     quote_or_null(con, row_i$ServerName),
                     quote_or_null(con, row_i$HourlyRate),
                     quote_or_null(con, row_i$ServerBirthDate),
                     quote_or_null(con, row_i$ServerTIN),
                     quote_or_null(con, row_i$StartDateHired),
                     quote_or_null(con, row_i$EndDateHired),
                     quote_or_null(con, row_i$Restaurant)
    )
    dbExecute(con, query)
  }
}

insertCustomers <- function(df, con) {
  customer_cols <- c("CustomerName", "CustomerPhone", "CustomerEmail", "LoyaltyMember")
  customer_data <- df[ , customer_cols]
  customer_data <- customer_data[!duplicated(customer_data), ]
  
  for (i in 1:nrow(customer_data)) {
    row_i <- customer_data[i, ]
    loyalty <- if (is.na(row_i$LoyaltyMember)) "NULL" else as.character(as.integer(row_i$LoyaltyMember))
    query <- sprintf("
      INSERT IGNORE INTO Customer (CustomerName, CustomerPhone, CustomerEmail, LoyaltyMember)
      VALUES (%s, %s, %s, %s)
    ",
                     quote_or_null(con, row_i$CustomerName),
                     quote_or_null(con, row_i$CustomerPhone),
                     quote_or_null(con, row_i$CustomerEmail),
                     loyalty
    )
    dbExecute(con, query)
  }
}


# 5. Function to Merge Master IDs

merge_master_ids <- function(df, con) {
  # Get master tables from DB.
  restaurant_map <- dbGetQuery(con, "SELECT RestaurantID, RestaurantName FROM Restaurant")
  customer_map   <- dbGetQuery(con, "SELECT CustomerID, CustomerName FROM Customer")
  payment_map    <- dbGetQuery(con, "SELECT PaymentID, PaymentMethod FROM PaymentType")
  
  # Merge on Restaurant (using RestaurantName)
  df <- merge(df, restaurant_map, by.x = "Restaurant", by.y = "RestaurantName", all.x = TRUE)
  # Merge on CustomerName.
  df <- merge(df, customer_map, by = "CustomerName", all.x = TRUE)
  # Merge on PaymentMethod.
  df <- merge(df, payment_map, by = "PaymentMethod", all.x = TRUE)
  
  return(df)
}


# 6. Functions for Bulk Insert Operations

bulk_insert_visit <- function(df, con, chunk_size = 1000) {
  # Select columns for Visit table.
  visit_data <- df[ , c("VisitID", "VisitDate", "VisitTime", "RestaurantID", 
                        "ServerEmpID", "CustomerID", "PartySize", "Genders", "WaitTime")]
  n_visit <- nrow(visit_data)
  
  if(n_visit > 0) {
    chunk_starts <- seq(1, n_visit, by = chunk_size)
    for (start_i in chunk_starts) {
      end_i <- min(start_i + chunk_size - 1, n_visit)
      sub_df <- visit_data[start_i:end_i, , drop = FALSE]
      values_clause <- build_values_string(sub_df, con)
      sql <- sprintf("
        INSERT INTO Visit (
          VisitID, VisitDate, VisitTime, RestaurantID, ServerEmpID, CustomerID,
          PartySize, Genders, WaitTime
        ) VALUES %s
      ", values_clause)
      dbExecute(con, sql)
      cat(sprintf("Inserted Visit rows %d to %d\n", start_i, end_i))
    }
  }
}

bulk_insert_billing <- function(df, con, chunk_size = 1000) {
  billing_data <- df[ , c("FoodBill", "TipAmount", "DiscountApplied", 
                          "orderedAlcohol", "AlcoholBill", "VisitID", "PaymentID")]
  n_bill <- nrow(billing_data)
  
  if(n_bill > 0) {
    chunk_starts <- seq(1, n_bill, by = chunk_size)
    for (start_i in chunk_starts) {
      end_i <- min(start_i + chunk_size - 1, n_bill)
      sub_df <- billing_data[start_i:end_i, , drop = FALSE]
      values_clause <- build_values_string(sub_df, con)
      sql <- sprintf("
        INSERT INTO Billing (
          FoodBill, TipAmt, Discount, orderedAlcohol, AlcoholBill,
          VisitID, PaymentID
        ) VALUES %s
      ", values_clause)
      dbExecute(con, sql)
      cat(sprintf("Inserted Billing rows %d to %d\n", start_i, end_i))
    }
  }
}

# 7. Main Execution Block

main <- function() {
  # Step 1: Read and Clean Data from URL
  csv_url <- "https://s3.us-east-2.amazonaws.com/artificium.us/datasets/restaurant-visits-139874.csv"
  df.orig <- read_and_clean_data(csv_url)
  
  # Step 2: Connect to MySQL Database
  con <- connect_to_db()
  
  # Step 3: Insert Master Tables
  insertPaymentTypes(df.orig, con)
  insertMeals(df.orig, con)
  insertRestaurants(df.orig, con)
  insertServers(df.orig, con)
  insertCustomers(df.orig, con)
  
  # Step 4: Merge Master IDs
  df.merged <- merge_master_ids(df.orig, con)
  
  # Step 5: Bulk Insert Visit Data
  bulk_insert_visit(df.merged, con)
  
  # Step 6: Bulk Insert Billing Data
  bulk_insert_billing(df.merged, con)
  
  # Optionally: Print a few rows of a master table for verification.
  restaurant_sample <- dbGetQuery(con, "SELECT * FROM Restaurant LIMIT 5")
  print(restaurant_sample)
  

  disconnect_db(con)
  
  cat("All operations completed successfully.\n")
}

main()
