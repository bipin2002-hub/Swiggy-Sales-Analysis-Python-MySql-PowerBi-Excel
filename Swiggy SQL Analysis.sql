-- Swiggy  Data Analysis.  
create Database Swiggy_data;
use Swiggy_data;
select * from swiggy_data;

DESCRIBE swiggy_data;
-- OR
SELECT COLUMN_NAME 
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_NAME = 'swiggy_data';

                             -- Data Validation & cleaning 
ALTER TABLE swiggy_data 
ADD COLUMN temp_order_date DATE;

SET SQL_SAFE_UPDATES = 0;
UPDATE swiggy_data SET temp_order_date = STR_TO_DATE(`order date`, '%d-%m-%Y');

select temp_order_date from swiggy_data;

ALTER TABLE swiggy_data CHANGE `price (INR)` price_inr DECIMAL(10,2);

ALTER TABLE swiggy_data 
CHANGE `restaurant name` restaurant_name VARCHAR(255);

ALTER TABLE swiggy_data 
CHANGE `dish name` dish_name VARCHAR(255);

ALTER TABLE swiggy_data 
CHANGE `rating count` rating_count VARCHAR(255);


ALTER TABLE swiggy_data 
DROP COLUMN `order date`;

ALTER TABLE swiggy_data 
CHANGE temp_order_date order_date DATE;

select * from swiggy_data;


--  Null check 
SELECT
  SUM(CASE WHEN state IS NULL THEN 1 ELSE 0 END) AS null_state,
  SUM(CASE WHEN city IS NULL THEN 1 ELSE 0 END) AS null_city,
  SUM(CASE WHEN Order_date IS NULL THEN 1 ELSE 0 END) AS null_order_date,  -- Backticks for spaces; matches your dataset
  SUM(CASE WHEN restaurant_name IS NULL THEN 1 ELSE 0 END) AS null_restaurant_name,
  SUM(CASE WHEN location IS NULL THEN 1 ELSE 0 END) AS null_location,
  SUM(CASE WHEN category IS NULL THEN 1 ELSE 0 END) AS null_category,
  SUM(CASE WHEN dish_name IS NULL THEN 1 ELSE 0 END) AS null_dish_name,
  SUM(CASE WHEN price_INR IS NULL THEN 1 ELSE 0 END) AS null_price_inr,
  SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END) AS null_rating,
  SUM(CASE WHEN rating_count IS NULL THEN 1 ELSE 0 END) AS null_rating_count
FROM swiggy_data;

-- find the  blank or Empty strips
SELECT * FROM swiggy_data 
WHERE state IN ('', NULL) 
   OR city IN ('', NULL)
   OR restaurant_name IN ('', NULL)
   OR location IN ('', NULL)
   OR category IN ('', NULL)
   OR dish_name IN ('', NULL)
   OR rating IN ('', NULL)
   OR rating_count IN ('', NULL)
   OR order_date IS NULL
   OR price_inr IN ('', NULL);
  
  -- ditect the duplicate value 
   select state ,city,order_date,restaurant_name,
   category,dish_name,price_inr,
   location,rating,rating_count
   ,count(*) as cnt 
   from swiggy_data group by 
state ,city,order_date,restaurant_name,
category,dish_name,price_inr,location,
rating,rating_count
having count(*)>1;

-- Delete Duplication
 SELECT * FROM (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY state, city, order_date, restaurant_name, category, 
                     dish_name, price_inr, location, rating, rating_count 
        ORDER BY (SELECT NULL)
    ) as rn 
    FROM swiggy_data
) ranked 
WHERE rn > 1;

-- crating  schema 
-- dimension tables
-- date Table  
 
CREATE TABLE dim_date (
    date_id INT AUTO_INCREMENT PRIMARY KEY,
    full_date DATE,
    year INT,
    month INT,
    month_name VARCHAR(20),
    quarter INT,
    day INT,
    week INT
);
DESCRIBE dim_date;

select * from  dim_date;

-- dim_location 
create table dim_location( 
location_id int AUTO_INCREMENT  primary key,
state varchar(100) ,
city varchar(100),
location varchar(200));

-- dim restaurant 
create table dim_restaurant(
restaurant_id int AUTO_INCREMENT primary key,
restaurant_name varchar(200));

-- dim_category
create table dim_category(
category_id int AUTO_INCREMENT primary key,
category_name varchar(200));

-- dim_dish
create table dim_dish(
dish_id int AUTO_INCREMENT primary key,
Dish_Name varchar(200));

-- fact Table
CREATE TABLE fact_swiggy_orders_data (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    date_id INT,
    price_inr DECIMAL(10,2),
    rating DECIMAL(4,2),
    rating_count INT,
    location_id INT,
    restaurant_id INT,
    category_id INT,
    dish_id INT,
    FOREIGN KEY (date_id) REFERENCES dim_date(date_id),
    FOREIGN KEY (location_id) REFERENCES dim_location(location_id),
    FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
    FOREIGN KEY (category_id) REFERENCES dim_category(category_id),
    FOREIGN KEY (dish_id) REFERENCES dim_dish(dish_id)
);

select * from fact_swiggy_orders_data;

-- Insert Data in all  table
INSERT INTO dim_date (full_date, year, month, month_name, quarter, day, week)
SELECT DISTINCT
    order_date,
    YEAR(order_date),
    MONTH(order_date),
    MONTHNAME(order_date),
    QUARTER(order_date),
    DAY(order_date),
    WEEK(order_date)
FROM swiggy_data 
WHERE order_date IS NOT NULL;

SELECT * FROM dim_date ;

-- dim_location
insert into dim_location(state,city,location)
select distinct state,
city,location
from swiggy_data; 
select * from dim_location;

-- dim_restaurant 
insert into dim_restaurant (restaurant_name)
select distinct
restaurant_name
from swiggy_data;

select * from dim_restaurant;

-- dim_category
insert into dim_category(category_name)
select distinct category
from swiggy_data;
select * from dim_category;

-- dim_dish
insert into dim_dish(dish_name)
select distinct dish_name 
from swiggy_data;

select *from dim_dish;

-- add the data in  fact table  
INSERT INTO fact_swiggy_orders_data (
    date_id,
    price_inr,
    rating,
    rating_count,
    location_id,
    restaurant_id,
    category_id,
    dish_id
)
SELECT 
    dd.date_id,
    s.price_inr,
    s.rating,
    s.rating_count,
    dl.location_id,    -- Fixed: loction_id → location_id
    dr.restaurant_id,
    dc.category_id,
    dsh.dish_id
FROM swiggy_data s
JOIN dim_date dd ON dd.full_date = s.order_date
JOIN dim_location dl ON dl.state = s.state 
    AND dl.city = s.city 
    AND dl.location = s.location
JOIN dim_restaurant dr ON dr.restaurant_name = s.restaurant_name
JOIN dim_category dc ON dc.category_name = s.category    -- Fixed: categoty → category
JOIN dim_dish dsh ON dsh.dish_name = s.dish_name;

select * from fact_swiggy_orders_data;

select * from fact_swiggy_orders_data f
join dim_date d on f.date_id = d.date_id
join dim_location l on f.location_id=l.location_id
join dim_restaurant r on f.restaurant_id=r.restaurant_id
join dim_category c on f.category_id =c.category_id
join dim_dish di on f.dish_id =di.dish_id;

                         -- KPI --
-- Total Orders 
select count(*)  as Total_Orders from fact_swiggy_orders_data;
-- Total numbers of  orders is 197428
 
 --  Total Revenue (INR Million)
SELECT CONCAT(ROUND(SUM(price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue 
FROM fact_swiggy_orders_data;
 --  Total Revenue = 53.01 INR Million

-- Average Dish Price
SELECT CONCAT(ROUND(avg(price_inr), 2), ' INR') AS Total_Avg_Revenue 
FROM fact_swiggy_orders_data;
--  Average dish price = 268.51 INR 

-- Average Rating
select round(avg(rating),2) as Avg_Rating 
from fact_swiggy_orders_data;
-- Average Rating = 4.34

                            -- Deep Drive  Business Analysis

-- Monthly  order Trends
SELECT 
    d.year,
    d.month,
    d.month_name,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

SELECT 
    d.year,
    d.month,
    d.month_name,
    CONCAT(ROUND(SUM(price_inr) / 1000000, 2), ' INR Million')  AS Total_Revenue
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

 --  Quaterly Trend 
 
SELECT 
    d.year,
    d.quarter AS quarter_num,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.quarter
ORDER BY d.quarter;

SELECT 
    d.year,
    d.quarter AS quarter_num,
    CONCAT(ROUND(SUM(price_inr) / 1000000, 2), ' INR Million')  AS Total_Revenue
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.quarter
ORDER BY d.quarter;

--  Yearly  Trend 
SELECT 
    d.year,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year;

SELECT 
    d.year,
CONCAT(ROUND(SUM(price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue 
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year;

-- Order By  Day of week (Mon-Sun)
SELECT 
    DAYNAME(d.full_date) AS Day_Name,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY DAYNAME(d.full_date)
ORDER BY Total_Orders DESC;

SELECT 
    DAYNAME(d.full_date) AS Day_Name,
    CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue
FROM fact_swiggy_orders_data f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY WEEKDAY(d.full_date), DAYNAME(d.full_date)
ORDER BY WEEKDAY(d.full_date);

--  Top  10  cities by order Valume
  select 
l.city,
count(*) as Total_Orders from fact_swiggy_orders_data f
join dim_location l 
 on l.location_id=f.location_id
 group by l.city
 order by Total_orders desc 
 limit 10;
 
select 
l.city,
CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue from fact_swiggy_orders_data f
join dim_location l 
 on l.location_id=f.location_id
 group by l.city
 order by total_Revenue desc 
 limit 10;
 
 -- Revenue conribution by state 
 select 
l.state,
CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue from fact_swiggy_orders_data f
join dim_location l 
 on l.location_id=f.location_id
 group by l.state
 order by total_Revenue desc ;
 
--  top 10 Revenue conribution by state 
 select 
l.state,
CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue from fact_swiggy_orders_data f
join dim_location l 
 on l.location_id=f.location_id
 group by l.state
 order by total_Revenue desc 
 limit 10;
 
                               -- Food Performance
 -- Top 10  Restaurant by  orders
 SELECT 
    r.restaurant_name,
 count(*) as Total_Orders from fact_swiggy_orders_data f
JOIN dim_restaurant r ON r.restaurant_id = f.restaurant_id
GROUP BY r.restaurant_name
ORDER BY Total_Orders DESC
LIMIT 10;

  -- Top 10 Restaurans Revenue conribution 
 SELECT 
    r.restaurant_name,
    CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue
FROM fact_swiggy_orders_data f
JOIN dim_restaurant r ON r.restaurant_id = f.restaurant_id
GROUP BY r.restaurant_name
ORDER BY Total_Revenue DESC
LIMIT 10;

 --  top Categories by Order Value
SELECT 
    c.category_name,
    COUNT(*) AS total_orders
FROM fact_swiggy_orders_data f
JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.category_name
ORDER BY total_orders DESC;

-- Most Ordered Dishes 
SELECT 
    d.dish_name,
    COUNT(*) AS Order_count 
FROM fact_swiggy_orders_data f
JOIN dim_dish d ON f.dish_id = d.dish_id
GROUP BY d.dish_name 
ORDER BY Order_count DESC
limit 10;

--  cuisine Perfromance (Orders+Avg Rating)
select
 c.category_name,
 count(*) as Total_orders,
 round(avg(f.rating),2) as avg_rating
 from fact_swiggy_orders_data f
 join dim_category c on f.category_id=c.category_id
 group by c.category_name
 order by total_orders desc;

--  Best Rating  category by as Average Rate  
 select
 c.category_name,
 count(*) as Total_orders,
 round(avg(f.rating),2) as avg_rating
 from fact_swiggy_orders_data f
 join dim_category c on f.category_id=c.category_id
 group by c.category_name
 order by avg_rating desc;
 
                   --   customer spending Insights
 -- total Orders by Price 
 SELECT 
    CASE
        WHEN f.price_inr < 100 THEN 'Under 100'
        WHEN f.price_inr BETWEEN 100 AND 199 THEN '100-199'
        WHEN f.price_inr BETWEEN 200 AND 299 THEN '200-299'
        WHEN f.price_inr BETWEEN 300 AND 499 THEN '300-499'
        ELSE '500+'
    END AS price_range,
    COUNT(*) AS Total_orders
FROM fact_swiggy_orders_data f
GROUP BY CASE
    WHEN f.price_inr < 100 THEN 'Under 100'
    WHEN f.price_inr BETWEEN 100 AND 199 THEN '100-199'
    WHEN f.price_inr BETWEEN 200 AND 299 THEN '200-299'
    WHEN f.price_inr BETWEEN 300 AND 499 THEN '300-499'
    ELSE '500+'
END 
ORDER BY Total_orders DESC;

-- Rating Count Distribution (1-5)
select rating,
count(*) as rating_count
from fact_swiggy_orders_data
group by rating
order by rating desc ; 

-- distribution of dish which is  veg or non-veg.
 SELECT 
    CASE 
        WHEN LOWER(d.dish_name) LIKE '%chicken%' 
             OR LOWER(d.dish_name) LIKE '%mutton%' 
             OR LOWER(d.dish_name) LIKE '%fish%' 
             OR LOWER(d.dish_name) LIKE '%egg%'
             OR LOWER(d.dish_name) LIKE '%prawn%' 
        THEN 'Non-Veg'
        ELSE 'Veg'
    END AS food_type,
    COUNT(*) AS Total_Orders
FROM fact_swiggy_orders_data f
JOIN dim_dish d ON f.dish_id = d.dish_id
GROUP BY CASE 
    WHEN LOWER(d.dish_name) LIKE '%chicken%' 
         OR LOWER(d.dish_name) LIKE '%mutton%' 
         OR LOWER(d.dish_name) LIKE '%fish%' 
         OR LOWER(d.dish_name) LIKE '%egg%'
         OR LOWER(d.dish_name) LIKE '%prawn%' 
    THEN 'Non-Veg'
    ELSE 'Veg'
END
ORDER BY Total_Orders DESC;
--  we obeserved that total veg orders and non-veg orders are 144754 and 52674 respectvally
 
 -- Revenue distribution of dish which is  veg or non-veg.
SELECT 
    CASE 
        WHEN LOWER(d.dish_name) LIKE '%chicken%' 
             OR LOWER(d.dish_name) LIKE '%mutton%' 
             OR LOWER(d.dish_name) LIKE '%fish%' 
             OR LOWER(d.dish_name) LIKE '%egg%'
             OR LOWER(d.dish_name) LIKE '%prawn%' 
        THEN 'Non-Veg'
        ELSE 'Veg'
    END AS food_type,
    COUNT(*) AS Total_Orders,
    CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue
FROM fact_swiggy_orders_data f
JOIN dim_dish d ON f.dish_id = d.dish_id
GROUP BY CASE 
    WHEN LOWER(d.dish_name) LIKE '%chicken%' 
         OR LOWER(d.dish_name) LIKE '%mutton%' 
         OR LOWER(d.dish_name) LIKE '%fish%' 
         OR LOWER(d.dish_name) LIKE '%egg%'
         OR LOWER(d.dish_name) LIKE '%prawn%' 
    THEN 'Non-Veg'
    ELSE 'Veg'
END
ORDER BY Total_Orders DESC;
-- Veg	=	35.75 INR Million
-- Non-Veg =	17.27 INR Million 

-- average order value  for each Veg/Non-Veg category.
SELECT 
    CASE 
        WHEN LOWER(d.dish_name) LIKE '%chicken%' 
             OR LOWER(d.dish_name) LIKE '%mutton%' 
             OR LOWER(d.dish_name) LIKE '%fish%' 
             OR LOWER(d.dish_name) LIKE '%egg%'
             OR LOWER(d.dish_name) LIKE '%prawn%' 
        THEN 'Non-Veg'
        ELSE 'Veg'
    END AS food_type,
    COUNT(*) AS Total_Orders,
    CONCAT(ROUND(SUM(f.price_inr) / 1000000, 2), ' INR Million') AS Total_Revenue,
    ROUND(AVG(f.price_inr), 0) AS Avg_Order_Value_INR
FROM fact_swiggy_orders_data f
JOIN dim_dish d ON f.dish_id = d.dish_id
GROUP BY CASE 
    WHEN LOWER(d.dish_name) LIKE '%chicken%' 
         OR LOWER(d.dish_name) LIKE '%mutton%' 
         OR LOWER(d.dish_name) LIKE '%fish%' 
         OR LOWER(d.dish_name) LIKE '%egg%'
         OR LOWER(d.dish_name) LIKE '%prawn%' 
    THEN 'Non-Veg'
    ELSE 'Veg'
END
ORDER BY Total_Orders DESC;

-- Top Revenue Dish by Category
WITH dish_revenue AS (
    SELECT 
        d.dish_name,
        CASE 
            WHEN LOWER(d.dish_name) LIKE '%chicken%' 
                 OR LOWER(d.dish_name) LIKE '%mutton%' 
                 OR LOWER(d.dish_name) LIKE '%fish%' 
                 OR LOWER(d.dish_name) LIKE '%egg%'
                 OR LOWER(d.dish_name) LIKE '%prawn%' 
            THEN 'Non-Veg'
            ELSE 'Veg'
        END AS food_type,
        SUM(f.price_inr) AS total_revenue,
        COUNT(*) AS order_count,
        ROW_NUMBER() OVER (
            PARTITION BY CASE 
                WHEN LOWER(d.dish_name) LIKE '%chicken%' OR LOWER(d.dish_name) LIKE '%mutton%' 
                THEN 'Non-Veg' ELSE 'Veg' 
            END 
            ORDER BY SUM(f.price_inr) DESC
        ) AS revenue_rank
    FROM fact_swiggy_orders_data f
    JOIN dim_dish d ON f.dish_id = d.dish_id
    GROUP BY d.dish_name
)
SELECT 
    food_type,
    dish_name AS top_revenue_dish,
    CONCAT(ROUND(total_revenue / 1000000, 2), ' INR Million') AS max_revenue,
    order_count
FROM dish_revenue 
WHERE revenue_rank = 1
ORDER BY total_revenue DESC;

-- Lowest Revenue Dish by Category
 WITH dish_revenue AS (
    SELECT 
        d.dish_name,
        CASE 
            WHEN LOWER(d.dish_name) LIKE '%chicken%' 
                 OR LOWER(d.dish_name) LIKE '%mutton%' 
                 OR LOWER(d.dish_name) LIKE '%fish%' 
                 OR LOWER(d.dish_name) LIKE '%egg%'
                 OR LOWER(d.dish_name) LIKE '%prawn%' 
            THEN 'Non-Veg'
            ELSE 'Veg'
        END AS food_type,
        SUM(f.price_inr) AS total_revenue,
        COUNT(*) AS order_count,
        RANK() OVER (
            PARTITION BY CASE 
                WHEN LOWER(d.dish_name) LIKE '%chicken%' OR LOWER(d.dish_name) LIKE '%mutton%' 
                THEN 'Non-Veg' ELSE 'Veg' 
            END 
            ORDER BY SUM(f.price_inr)
        ) AS revenue_rank
    FROM fact_swiggy_orders_data f
    JOIN dim_dish d ON f.dish_id = d.dish_id
    GROUP BY d.dish_name
)
SELECT 
    food_type,
    dish_name AS lowest_revenue_dish,
    CONCAT(ROUND(total_revenue, 2), ' INR ') AS min_revenue,
    order_count
FROM dish_revenue 
WHERE revenue_rank = 1
ORDER BY total_revenue ASC;
