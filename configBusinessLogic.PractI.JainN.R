# deleteDB.PractI.JainNF.R
# Author: Nitika Jain
# Semester: Spring 2025
# Description: This script connects to the MySQL database and created the Stored 
#Procedure based on business logic

library(DBI)
library(RMySQL)

# Establish and return a MySQL connection.
create_connection <- function() {
  con <- dbConnect(
    MySQL(),
    host = "mysql-25a8fae2-practicum-cs-5200.f.aivencloud.com",
    port = 10354,
    dbname = "defaultdb",
    user = "avnadmin",
    password = "YOUR_PWD",
    sslmode = "REQUIRED"
  )
  return(con)
}


# Cleanly disconnect from the database.
disconnect_connection <- function(con) {
  dbDisconnect(con)
}

# Create and Test Stored Procedure 'storeVisit'
# Creates the stored procedure 'storeVisit' that assumes the Restaurant, Server,
# and Customer already exist.
create_storeVisit_procedure <- function(con) {
  # Drop the procedure if it already exists
  dbExecute(con, "DROP PROCEDURE IF EXISTS storeVisit")
  
  # SQL code to create the stored procedure 'storeVisit'
  sql_storeVisit <- "
  CREATE PROCEDURE storeVisit(
      IN p_VisitID INT,
      IN p_VisitDate DATE,
      IN p_VisitTime TIME,
      IN p_RestaurantID INT,
      IN p_ServerEmpID INT,
      IN p_CustomerID INT,
      IN p_PartySize INT,
      IN p_Genders VARCHAR(20),
      IN p_WaitTime INT,
      IN p_FoodBill DECIMAL(10,2),
      IN p_TipAmt DECIMAL(10,2),
      IN p_Discount DECIMAL(10,2),
      IN p_orderedAlcohol BOOLEAN,
      IN p_AlcoholBill DECIMAL(10,2),
      IN p_PaymentID INT
  )
  BEGIN
      -- Insert the Visit record using the supplied VisitID.
      INSERT INTO Visit(
          VisitID, 
          VisitDate, 
          VisitTime, 
          RestaurantID, 
          ServerEmpID, 
          CustomerID, 
          PartySize, 
          Genders, 
          WaitTime
      )
      VALUES(
          p_VisitID, 
          p_VisitDate, 
          p_VisitTime, 
          p_RestaurantID, 
          p_ServerEmpID, 
          p_CustomerID, 
          p_PartySize, 
          p_Genders, 
          p_WaitTime
      );
      
      -- Insert the corresponding Billing record using the same VisitID.
      INSERT INTO Billing(
          FoodBill, 
          TipAmt, 
          Discount, 
          orderedAlcohol, 
          AlcoholBill, 
          VisitID, 
          PaymentID
      )
      VALUES(
          p_FoodBill, 
          p_TipAmt, 
          p_Discount, 
          p_orderedAlcohol, 
          p_AlcoholBill, 
          p_VisitID, 
          p_PaymentID
      );
  END
  "
  
  # Create the stored procedure
  dbExecute(con, sql_storeVisit)
  cat("Stored procedure 'storeVisit' has been created.\n")
}

# Executes the 'storeVisit' procedure using sample data.
test_storeVisit_procedure <- function(con) {
  test_call <- "
  CALL storeVisit(
      200011,                   -- p_VisitID (from CSV)
      '2025-03-15',             -- p_VisitDate
      '19:30:00',               -- p_VisitTime
      1,                        -- p_RestaurantID (existing)
      1843,                     -- p_ServerEmpID (existing)
      1,                        -- p_CustomerID (existing)
      4,                        -- p_PartySize
      'mmff',                   -- p_Genders
      10,                       -- p_WaitTime (minutes)
      100.00,                   -- p_FoodBill
      20.00,                    -- p_TipAmt
      0.00,                     -- p_Discount
      1,                        -- p_orderedAlcohol (TRUE)
      50.00,                    -- p_AlcoholBill
      1                         -- p_PaymentID (existing)
  );
  "
  dbExecute(con, test_call)
  cat("Test call for 'storeVisit' executed.\n")
}

#Create and Test Stored Procedure 'storeNewVisit'
# Creates the stored procedure 'storeNewVisit'. This procedure first checks
# if the Restaurant, Customer, or Server exists; if not, it inserts new records.
# Then it inserts a new Visit record and its corresponding Billing record.
create_storeNewVisit_procedure <- function(con) {
  # Drop the procedure if it already exists
  dbExecute(con, "DROP PROCEDURE IF EXISTS storeNewVisit")
  
  # SQL code to create the stored procedure 'storeNewVisit'
  sql_storeNewVisit <- "
  CREATE PROCEDURE storeNewVisit(
      IN p_VisitID INT,
      IN p_VisitDate DATE,
      IN p_VisitTime TIME,
      IN p_RestaurantName VARCHAR(100),
      IN p_ServerEmpID INT,
      IN p_ServerName VARCHAR(100),
      IN p_HourlyRate DECIMAL(10,2),
      IN p_ServerBirthDate DATE,
      IN p_ServerTIN VARCHAR(20),
      IN p_StartDateHired DATE,
      IN p_EndDateHired DATE,
      IN p_CustomerName VARCHAR(100),
      IN p_CustomerPhone VARCHAR(20),
      IN p_CustomerEmail VARCHAR(100),
      IN p_LoyaltyMember BOOLEAN,
      IN p_PartySize INT,
      IN p_Genders VARCHAR(20),
      IN p_WaitTime INT,
      IN p_FoodBill DECIMAL(10,2),
      IN p_TipAmt DECIMAL(10,2),
      IN p_Discount DECIMAL(10,2),
      IN p_orderedAlcohol BOOLEAN,
      IN p_AlcoholBill DECIMAL(10,2),
      IN p_PaymentID INT
  )
  BEGIN
      DECLARE v_RestaurantID INT;
      DECLARE v_CustomerID INT;
      DECLARE v_ServerCount INT DEFAULT 0;
      
      -- Check if Restaurant exists; if not, insert it.
      SELECT RestaurantID INTO v_RestaurantID
        FROM Restaurant
       WHERE RestaurantName = p_RestaurantName
       LIMIT 1;
      IF v_RestaurantID IS NULL THEN
         INSERT INTO Restaurant(RestaurantName) VALUES (p_RestaurantName);
         SET v_RestaurantID = LAST_INSERT_ID();
      END IF;
      
      -- Check if Customer exists; if not, insert it.
      SELECT CustomerID INTO v_CustomerID
        FROM Customer
       WHERE CustomerName = p_CustomerName
       LIMIT 1;
      IF v_CustomerID IS NULL THEN
         INSERT INTO Customer(CustomerName, CustomerPhone, CustomerEmail, LoyaltyMember)
         VALUES(p_CustomerName, p_CustomerPhone, p_CustomerEmail, p_LoyaltyMember);
         SET v_CustomerID = LAST_INSERT_ID();
      END IF;
      
      -- Check if Server exists; if not, insert it.
      SELECT COUNT(*) INTO v_ServerCount
        FROM Server
       WHERE ServerEmpID = p_ServerEmpID;
      IF v_ServerCount = 0 THEN
         INSERT INTO Server(ServerEmpID, ServerName, HourlyRate, ServerBirthDate, ServerTIN, StartDateHired, EndDateHired, RestaurantID)
         VALUES(p_ServerEmpID, p_ServerName, p_HourlyRate, p_ServerBirthDate, p_ServerTIN, p_StartDateHired, p_EndDateHired, v_RestaurantID);
      END IF;
      
      -- Insert the Visit record using the provided VisitID.
      INSERT INTO Visit(VisitID, VisitDate, VisitTime, RestaurantID, ServerEmpID, CustomerID, PartySize, Genders, WaitTime)
      VALUES(p_VisitID, p_VisitDate, p_VisitTime, v_RestaurantID, p_ServerEmpID, v_CustomerID, p_PartySize, p_Genders, p_WaitTime);
      
      -- Insert the Billing record using the provided VisitID.
      INSERT INTO Billing(FoodBill, TipAmt, Discount, orderedAlcohol, AlcoholBill, VisitID, PaymentID)
      VALUES(p_FoodBill, p_TipAmt, p_Discount, p_orderedAlcohol, p_AlcoholBill, p_VisitID, p_PaymentID);
  END
  "
  
  # Create the stored procedure in the database
  dbExecute(con, sql_storeNewVisit)
  cat("Stored procedure 'storeNewVisit' has been created.\n")
}

# Executes the 'storeNewVisit' procedure using sample data.
test_storeNewVisit_procedure <- function(con) {
  test_call <- "
  CALL storeNewVisit(
      2000094,                   -- p_VisitID (from CSV)
      '2025-04-02',              -- p_VisitDate
      '20:15:00',                -- p_VisitTime
      'Cozy Cafe',               -- p_RestaurantName
      5999,                      -- p_ServerEmpID
      'Charlie Green',           -- p_ServerName
      18.50,                     -- p_HourlyRate
      '1975-07-07',              -- p_ServerBirthDate
      '987-65-4321',             -- p_ServerTIN
      '2023-09-01',              -- p_StartDateHired
      NULL,                      -- p_EndDateHired
      'Dana White',              -- p_CustomerName
      '555-6789',                -- p_CustomerPhone
      'dana.white@example.com',  -- p_CustomerEmail
      0,                         -- p_LoyaltyMember (FALSE)
      2,                         -- p_PartySize
      'Female',                  -- p_Genders
      8,                         -- p_WaitTime (minutes)
      60.00,                     -- p_FoodBill
      10.00,                     -- p_TipAmt
      5.00,                      -- p_Discount
      0,                         -- p_orderedAlcohol (FALSE)
      0.00,                      -- p_AlcoholBill
      1                          -- p_PaymentID (existing)
  );
  "
  dbExecute(con, test_call)
  cat("Test call for 'storeNewVisit' executed.\n")
}

#Insertion Results for Visit and Billing 
# Retrieves and prints only one row from the Visit and Billing tables
# for the given VisitID.

verify_results <- function(con, visitID) {
  visit_check <- dbGetQuery(con, paste0("SELECT * FROM Visit WHERE VisitID = ", visitID, ";"))
  billing_check <- dbGetQuery(con, paste0("SELECT * FROM Billing WHERE VisitID = ", visitID, ";"))
  
  cat("One row from Visit table for VisitID", visitID, ":\n")
  print(head(visit_check, n = 1))
  cat("\nOne row from Billing table for VisitID", visitID, ":\n")
  print(head(billing_check, n = 1))
}


main <- function() {
  
  con <- create_connection()
  
  
  create_storeVisit_procedure(con)
  test_storeVisit_procedure(con)
  verify_results(con, 200011)
  create_storeNewVisit_procedure(con)
  test_storeNewVisit_procedure(con)
  verify_results(con, 2000094)
  disconnect_connection(con)
  cat("\nDisconnected from the database. Process complete.\n")
}


main()
