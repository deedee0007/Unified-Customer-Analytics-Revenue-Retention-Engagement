select * from customers;

UPDATE customers
SET SignupDate = STR_TO_DATE(SignupDate, '%Y-%m-%d')
WHERE SignupDate IS NOT NULL;

UPDATE Customers
SET ChurnDate = STR_TO_DATE(ChurnDate, '%Y-%m-%d')
WHERE ChurnDate IS NOT NULL AND ChurnDate <> '';

UPDATE Customers
SET LastActiveDate = STR_TO_DATE(LastActiveDate, '%Y-%m-%d')
WHERE LastActiveDate IS NOT NULL;

ALTER TABLE Customers
MODIFY SignupDate DATE;

UPDATE Customers
SET ChurnDate = NULL
WHERE ChurnDate = '';

ALTER TABLE Customers
MODIFY ChurnDate DATE;

ALTER TABLE Customers
MODIFY LastActiveDate DATE;


select * from transactions;

UPDATE transactions
SET TransactionDate = STR_TO_DATE(TransactionDate, '%Y-%m-%d')
WHERE TransactionDate IS NOT NULL;

ALTER TABLE transactions
MODIFY TransactionDate DATE;


select * from engagements;

UPDATE engagements
SET Date = STR_TO_DATE(Date, '%Y-%m-%d')
WHERE Date IS NOT NULL;

ALTER TABLE engagements
MODIFY Date DATE;


select * from support;

UPDATE support
SET CreatedDate = STR_TO_DATE(CreatedDate, '%Y-%m-%d')
WHERE CreatedDate IS NOT NULL;

ALTER TABLE support
MODIFY CreatedDate DATE;

UPDATE support
SET ResolvedDate = STR_TO_DATE(ResolvedDate, '%Y-%m-%d')
WHERE ResolvedDate IS NOT NULL;

ALTER TABLE support
MODIFY ResolvedDate DATE;


-- KPI's

/* 1. Total Customers */

select count(*) as Total_Customers
from customers;


/* 2. New Customers Latest month */

SELECT 
    COUNT(*) AS New_Customers_Latest_Month
FROM customers
WHERE YEAR(SignupDate) = (
        SELECT YEAR(MAX(SignupDate)) FROM customers
    )
  AND MONTH(SignupDate) = (
        SELECT MONTH(MAX(SignupDate)) FROM customers
    );


-- 3 Active vs Inactive Customers

SELECT 
  SUM(CASE WHEN Status = 'Active' THEN 1 ELSE 0 END) AS Active_Customers,
  SUM(CASE WHEN Status != 'Active' THEN 1 ELSE 0 END) AS Inactive_Customers
FROM customers;


-- 4 Customer Retention Rate

SELECT 
  ROUND(100 * SUM(CASE WHEN Status = 'Active' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Retention_Rate
FROM customers;


-- 5 Customer Churn Rate

SELECT 
  ROUND(100 * SUM(CASE WHEN Status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Churn_Rate
FROM customers;


-- 7 Average Customer Lifespan (in days)

SELECT 
  ROUND(AVG(DATEDIFF(
      COALESCE(ChurnDate, LastActiveDate, 
               (SELECT MAX(COALESCE(ChurnDate, LastActiveDate, SignupDate)) FROM customers)),
      SignupDate
  )), 1) AS Avg_Lifespan_Days
FROM customers;


-- 8. Customer Lifetime Value (LTV)

SELECT 
  ROUND(AVG(Customer_Total), 2) AS Avg_LTV
FROM (
    SELECT c.CustomerID, 
		SUM(t.Amount) AS Customer_Total
    FROM customers c
    LEFT JOIN transactions t 
    ON c.CustomerID = t.CustomerID
    GROUP BY c.CustomerID
) AS temp;


-- Repeat Purchase Rate

SELECT 
  ROUND(100 * SUM(CASE WHEN IsRepeatCustomer = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 2) AS Repeat_Purchase_Rate
FROM customers;


-- Customer Satisfaction Score

SELECT 
  ROUND(AVG(SatisfactionScore), 2) AS Avg_Satisfaction_Score
FROM support;


-- Support Ticket Volume per Customer

SELECT 
  CEIL(COUNT(*) / COUNT(DISTINCT CustomerID)) AS Tickets_Per_Customer
FROM support;


--  Average Resolution Time

SELECT 
  ROUND(AVG(ResolutionTimeHours), 2) AS Avg_Resolution_Time_Hours
FROM support;


/* CHART's */

-- Top Performing Customer Segments (by revenue)

SELECT 
  c.CustomerSegment,
  ROUND(SUM(t.Amount), 2) AS Total_Revenue,
  ROUND(SUM(t.Amount) * 100 /(select sum(Amount) from transactions),2) as per_of_revenue
FROM transactions t
JOIN customers c ON t.CustomerID = c.CustomerID
GROUP BY c.CustomerSegment
ORDER BY Total_Revenue DESC;


-- Customer Growth Over Time

SELECT 
  DATE_FORMAT(SignupDate, '%Y-%m') AS Month,
  COUNT(*) AS New_Customers
FROM customers
GROUP BY Month
ORDER BY Month;


-- Churn vs Retention Trend

SELECT 
  DATE_FORMAT(SignupDate, '%Y-%m') AS Month,
  SUM(CASE WHEN Status = 'Churned' THEN 1 ELSE 0 END) AS Churned,
  SUM(CASE WHEN Status = 'Active' THEN 1 ELSE 0 END) AS Retained
FROM customers
GROUP BY Month
ORDER BY Month; 


-- Top Regions by Customer Count

SELECT Location, COUNT(*) AS Total_Customers
FROM customers
GROUP BY Location
ORDER BY Total_Customers DESC
LIMIT 10;


-- Engagement by Channel

SELECT Channel, COUNT(*) AS Engagement_Count
FROM engagements
GROUP BY Channel
ORDER BY Engagement_Count DESC;


-- Monthly Revenue by Customer Segment

SELECT 
  DATE_FORMAT(t.TransactionDate, '%Y-%m') AS Month,
  c.CustomerSegment,
  ROUND(SUM(t.Amount),2) AS Total_Revenue
FROM transactions t
JOIN customers c ON t.CustomerID = c.CustomerID
GROUP BY Month, c.CustomerSegment
ORDER BY Month;


-- Repeat vs One-Time Customers

SELECT 
  IsRepeatCustomer,
  COUNT(*) AS Customer_Count
FROM customers
GROUP BY IsRepeatCustomer;


-- Support Volume by Issue Type

SELECT IssueType, COUNT(*) AS Total_Tickets
FROM support
GROUP BY IssueType
ORDER BY Total_Tickets DESC;

select count(IssueType) from support;


-- Customer Acquisition by Source

SELECT AcquisitionChannel, COUNT(*) AS Customer_Count
FROM customers
GROUP BY AcquisitionChannel
ORDER BY Customer_Count DESC;


-- Age Group Distribution 

SELECT 
  CASE 
    WHEN Age < 20 THEN 'Under 20'
    WHEN Age BETWEEN 20 AND 29 THEN '20-29'
    WHEN Age BETWEEN 30 AND 39 THEN '30-39'
    WHEN Age BETWEEN 40 AND 49 THEN '40-49'
    ELSE '50+'
  END AS Age_Group,
  COUNT(*) AS Customer_Count
FROM customers
GROUP BY Age_Group
ORDER BY Customer_Count DESC;


-- Gender Distribution

SELECT Gender, COUNT(*) AS Customer_Count
FROM customers
GROUP BY Gender;


-- Compare average spend of customers who used discounts vs not:

SELECT 
  DiscountUsed,
  ROUND(AVG(Amount),2) AS Avg_Spend
FROM transactions
GROUP BY DiscountUsed;


-- Payment Method Preference

SELECT PaymentMethod, COUNT(*) AS Payment_Count
FROM transactions
GROUP BY PaymentMethod
ORDER BY Payment_Count DESC;


-- Churn by Customer Segment

SELECT 
  CustomerSegment,
  ROUND(100 * SUM(CASE WHEN Status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),2) AS Churn_Rate
FROM customers
GROUP BY CustomerSegment
ORDER BY Churn_Rate DESC;


-- Churn by Acquisition Channel

SELECT 
  AcquisitionChannel,
  ROUND(100 * SUM(CASE WHEN Status = 'Churned' THEN 1 ELSE 0 END) / COUNT(*),2) AS Churn_Rate
FROM customers
GROUP BY AcquisitionChannel
ORDER BY Churn_Rate DESC;


-- Average Engagement Duration by Channel

SELECT 
  Channel,
  ROUND(AVG(DurationMinutes),2) AS Avg_Duration_Minutes
FROM engagements
GROUP BY Channel
ORDER BY Avg_Duration_Minutes DESC;


-- Engagement Trend Over Time

SELECT 
  DATE_FORMAT(Date, '%Y-%m') AS Month,
  COUNT(*) AS Engagements
FROM engagements
GROUP BY Month
ORDER BY Month;


-- Support Resolution Performance by Segment

SELECT 
  c.CustomerSegment,
  ROUND(AVG(s.ResolutionTimeHours),2) AS Avg_Resolution_Time
FROM support s
JOIN customers c ON s.CustomerID = c.CustomerID
GROUP BY c.CustomerSegment
ORDER BY Avg_Resolution_Time;






























































































































