# 🍽️ CS5200 Practicum I — Restaurant Visits Database  

**Author:** Nitika Jain  
**Course:** CS5200 — Database Management Systems  
**Semester:** Fall 2025  

---

## 📘 Overview  
This practicum simulates a real-world data engineering pipeline for restaurant analytics.  
The goal was to design, normalize, and implement a **cloud-hosted MySQL database** to analyze restaurant visits, revenue, and transactions using a synthetic dataset (`restaurant-visits-139874.csv`).  

Key objectives:  
- Design a **3NF-normalized** relational schema.  
- Build the schema and load data into a **MySQL cloud database** (Aiven).  
- Use **R scripts** to create, populate, and validate the database.  
- Perform SQL-based **revenue and trend analysis** using R Notebooks.  
- Implement **stored procedures** to insert and manage restaurant visits.

---

## 🧱 Project Structure  

| File | Description |
|------|--------------|
| `designDBSchema.PractI.JainN.Rmd` | Database design document — functional dependencies, normalization (3NF), and ERD. |
| `createDB.PractI.JainN.R` | Creates tables, constraints, and relationships in MySQL. |
| `loadDB.PractI.JainN.R` | Loads and cleans CSV data, inserting into MySQL tables. |
| `deleteDB.PractI.JainN.R` | Drops all tables to reset database. |
| `testDBLoading.PractI.JainN.R` | Tests and validates loaded data (counts, sums, unique records). |
| `RevenueReport.PractI.JainN.Rmd` | R Notebook — analysis by restaurant, by year, and revenue trends (with charts). |
| `configBusinessLogic.PractI.JainN.R` | Defines and demonstrates stored procedures (`storeVisit`, `storeNewVisit`). |
| `ERD.png` | Entity-Relationship Diagram (Crow’s Foot notation). |
| `restaurant-visits-139874.csv` | Synthetic dataset (loaded via URL in final version). |

---

## 🧮 Database Schema Summary  

**Entities:**  
- **Restaurant** (`restaurant_id`, `name`, `city`, `state`, …)  
- **Customer** (`customer_id`, `name`, `loyalty_member`, …)  
- **Server** (`server_id`, `name`, `hire_date`, …)  
- **Visit** (`visit_id`, `restaurant_id`, `customer_id`, `server_id`, `visit_date`, `party_size`, `food_total`, `alcohol_total`, `tip_total`, …)  
- *(Optional)* **MenuItem** (`item_id`, `category`, `price`, …)

**Relationships:**  
- One restaurant → many visits and servers  
- One customer → many visits  
- One server → serves many visits  
- Visit belongs to exactly one restaurant, customer, and server  

All tables are normalized to **Third Normal Form (3NF)** for data consistency and integrity.

---

## ☁️ Cloud Configuration  

- **Database:** MySQL 8.x  
- **Host:** Aiven Cloud  
- **Port:** 3306  
- **Connection:** `DBI::dbConnect(RMySQL::MySQL(), ...)`  
- **Note:** For Aiven, all text fields use single quotes `' '` instead of double quotes.

---

## 📊 Analytical Outputs (from RevenueReport.Rmd)

### Analysis by Restaurant  
Shows total visits, unique customers, loyalty members, and total spend on food and alcohol.

### Analysis by Year  
Calculates total annual revenue, average spend per party, and average party size.

### Trend by Year  
Displays a **line chart** showing revenue trends across years using base R `plot()`.

---

## ⚙️ Stored Procedures  

**1️⃣ storeVisit()**  
Inserts a new visit assuming restaurant, customer, and server already exist.  

**2️⃣ storeNewVisit()**  
Inserts a new visit and adds any missing restaurant, customer, or server records.  

**Example:**  
```sql
CALL storeVisit(1, 12, '2025-01-15', 4, 125.50, 45.00, 20.00);
