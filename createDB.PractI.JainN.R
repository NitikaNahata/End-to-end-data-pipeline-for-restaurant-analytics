# ============================================================
# Nitika Jain - Spring 2025 Practicum
# Purpose: Connect to a cloud-hosted MySQL DB and implement the 3NF normalized ERD.
# This script is structured with functions and segmented sections for clarity.
# ============================================================


library(DBI)
library(RMySQL)


# Function: Connect to the MySQL database
connect_to_db <- function() {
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
  return(con)
}

# Function: Execute a SQL query for creating a table
create_table <- function(con, query) {
  dbExecute(con, query)
}

# Function: List all tables from the database
list_all_tables <- function(con) {
  tables <- dbListTables(con)
  print(tables)
}

# Function: Disconnect from the database
disconnect_db <- function(con) {
  dbDisconnect(con)
}


# Establish connection
con <- connect_to_db()

# 1. Create PaymentType table
payment_type_query <- "
CREATE TABLE IF NOT EXISTS PaymentType (
    PaymentID INT PRIMARY KEY AUTO_INCREMENT,
    PaymentMethod VARCHAR(50)
);
"
create_table(con, payment_type_query)

# 2. Create Meal table
meal_query <- "
CREATE TABLE IF NOT EXISTS Meal (
    MealID INT PRIMARY KEY AUTO_INCREMENT,
    MealType VARCHAR(50)
);
"
create_table(con, meal_query)

# 3. Create Restaurant table
restaurant_query <- "
CREATE TABLE IF NOT EXISTS Restaurant (
    RestaurantID INT PRIMARY KEY AUTO_INCREMENT,
    RestaurantName VARCHAR(100)
);
"
create_table(con, restaurant_query)

# 4. Create RestaurantMeal table (bridge table)
restaurant_meal_query <- "
CREATE TABLE IF NOT EXISTS RestaurantMeal (
    RestaurantID INT,
    MealID INT,
    PRIMARY KEY (RestaurantID, MealID),
    FOREIGN KEY (RestaurantID) REFERENCES Restaurant(RestaurantID),
    FOREIGN KEY (MealID) REFERENCES Meal(MealID)
);
"
create_table(con, restaurant_meal_query)

# 5. Create Server table
server_query <- "
CREATE TABLE IF NOT EXISTS Server (
    ServerEmpID INT PRIMARY KEY,
    ServerName VARCHAR(100),
    HourlyRate DECIMAL(10,2),
    ServerBirthDate DATE,
    ServerTIN VARCHAR(20),
    StartDateHired DATE,
    EndDateHired DATE,
    RestaurantID INT,
    FOREIGN KEY (RestaurantID) REFERENCES Restaurant(RestaurantID)
);
"
create_table(con, server_query)

# 6. Create Customer table
customer_query <- "
CREATE TABLE IF NOT EXISTS Customer (
    CustomerID INT PRIMARY KEY AUTO_INCREMENT,
    CustomerName VARCHAR(100),
    CustomerPhone VARCHAR(20),
    CustomerEmail VARCHAR(100),
    LoyaltyMember BOOLEAN
);
"
create_table(con, customer_query)

# 7. Create Visit table
visit_query <- "
CREATE TABLE IF NOT EXISTS Visit (
    VisitID INT PRIMARY KEY,
    VisitDate DATE,
    VisitTime TIME,
    RestaurantID INT,
    ServerEmpID INT,
    CustomerID INT,
    PartySize INT,
    Genders VARCHAR(20),
    WaitTime INT,
    FOREIGN KEY (RestaurantID) REFERENCES Restaurant(RestaurantID),
    FOREIGN KEY (ServerEmpID) REFERENCES Server(ServerEmpID),
    FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID)
);
"
create_table(con, visit_query)

# 8. Create Billing table
billing_query <- "
CREATE TABLE IF NOT EXISTS Billing (
    BillID INT PRIMARY KEY AUTO_INCREMENT,
    FoodBill DECIMAL(10,2),
    TipAmt DECIMAL(10,2),
    Discount DECIMAL(10,2),
    orderedAlcohol BOOLEAN,
    AlcoholBill DECIMAL(10,4),
    VisitID INT,
    PaymentID INT,
    FOREIGN KEY (VisitID) REFERENCES Visit(VisitID),
    FOREIGN KEY (PaymentID) REFERENCES PaymentType(PaymentID)
);
"
create_table(con, billing_query)

list_all_tables(con)

disconnect_db(con)
