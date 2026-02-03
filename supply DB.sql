use supply_db;
show tables;
select count(*) from category;
select count(*) from customer_info;
select count(*) from department;
select count(*) from ordered_items;
select count(*) from orders;
select count(*) from product_info;

/*****************************************************************************************************************/
/* 1.Get the number of orders by the Type of Transaction. Please exclude orders shipped from Sangli and Srinagar.
Also, exclude the SUSPECTED_FRAUD cases based on the Order Status. Sort the result in the descending order
based on the number of orders.identify the type with highest transactions
Algorithm:
Input: Orders table: Order_Id, Type, Order_City, Order_Status
Expected Output: Type of Transaction | Orders; Sorted in descending order of Orders
Step 1: Filter out ‘Sangli’ and ‘Srinagar’ from the city column of the data
Step 2: Filter out ‘SUSPECTED_FRAUD ’ from the order_status column of the data
Step 3: Aggregation – COUNT(order_id), group by Transaction_type
Step 4: Sort the result in descending order of Orders */

select count(order_id) as nooforders,type from orders 
where order_city not in ("sangli","srinagar")
and order_status <> "suspected_fraud"
group by type
order by  nooforders desc;
/*****************************************************************************************************************/


/*****************************************************************************************************************/
/* 2. Get the list of the Top 3 customers based on the completed orders along with the following details:
​Customer Id​ ,Customer First Name, ​Customer City,Customer State​,Number of completed orders​,Total Sales​ */

select * from orders;
select * from ordered_items;

with c1 as(
select o.order_id,o.customer_id,o.order_status ,sum(oi.sales) as tot_ord_sales
from orders as o join ordered_items as oi
using(order_id)
where order_status="complete"
group by o.order_id,o.customer_id,o.order_status
) select c.id as customer_id,c.first_name,c.city,c.state,
count(c1.order_id) as completed_orders,sum(tot_ord_sales) as total_sales
from customer_info as c join c1
on c.id=c1.customer_id
group by customer_id,c.first_name,c.city,c.state
order by completed_orders desc,total_sales desc;
/******************************************************************************************************************/


/******************************************************************************************************************/
/* Get the order count by the Shipping Mode and the Department Name. */
select * from orders;
select * from department;

select count( distinct o.order_id) as cntorders,o.shipping_mode,d.name as departmentname
from orders as o join ordered_items as oi using(order_id)
join product_info as p on oi.item_id=p.product_id
join department as d on p.department_id=d.id
group by shipping_mode, departmentname;
/*********************************************************************************************************************/


/***********************************************************************************************************************/
/* 3. Get the order count by the Shipping Mode and the Department Name. Consider departments with at least 40 closed/completed orders.
Algorithm:
Input: orders: order_id, Shipping_Mode and Order_Status; ordered_items; product_info; department: name;
Expected Output: Shipping Mode | Department Name | Orders; Retain departments with only 40 closed/completed order
Step 1: Join order, ordered_items, product_info and department to get all the departments an order is associated with
Step 2: Filter for ‘COMPLETE’ and ‘CLOSED’ from order_status column of the orders table
Step 3: Aggregation – COUNT(distinct order_id), group by department name; 
Step 4: In the above table filter for COUNT(distinct order_id)>40
Step 5: From Step 1 perform aggregation – COUNT(distinct order_id), group by Shipping mode and department name;
 retain only those department names that were left over after the filter applied in Step 4 */

with all_data as(
select o.order_id ,o.order_status,o.shipping_mode,d.name 
from orders o join ordered_items as oi using(order_id)
join product_info p on oi.item_id=p.product_id
join department as d on p.department_id=d.id
), dep_40 as 
(select count(distinct order_id) as orders,name
from all_data where order_status in ("complete","closed")
group by name
having orders>=40
)
select count(distinct order_id) as cntoforders,shipping_mode,name as departmentname
from all_data
where name in (select name from dep_40)
group by shipping_mode, name;
/***************************************************************************************************************************/


/***************************************************************************************************************************/
/* 4. Create a new field as shipment compliance based on Real_Shipping_Days and Scheduled_Shipping_Days.
 It should have the following values:​Cancelled shipment
 - If the Order Status is SUSPECTED_FRAUD or CANCELED​Within schedule 
 - If shipped within the scheduled number of days ​On time 
 - If shipped exactly as per schedule​Upto 2 days of delay 
 - If shipped beyond schedule but delay upto 2 days​Beyond 2 days of delay 
 - If shipped beyond schedule with delay beyond 2 days​Which shipping mode was observed to have the greatest number of delayed orders?  
 Algorithm:
Input: orders: order_id, Real_Shipping_Days, Scheduled_Shipping_Days and Shipping_Mode
Expected Output: 1) order_id | shipment_compliance; 2) shipping_mode | Number of delayed orders
Step 1: Create a shipment compliance column based on the criteria 
Step 2: Test and confirm if all the cases are taken care of. Check for null values too
Step 3: Filter for delayed orders only
Step 4: Aggregation – COUNT(order_id), group by shipping mode; sort in descending order of order count; Retain the top most row */

 use supply_db;
 select * from orders;
 
 with c1 as(
 select *, case when order_status="susupected_fraud" or order_status="cancelled" then "cancelled_shipment"
				when real_shipping_days < scheduled_shipping_days then "within_schedule"
                when real_shipping_days = scheduled_shipping_days then "on_time"
                when real_shipping_days < scheduled_shipping_days + 2 then "upto_2_days_of_delay"
                else "beyond_2_days_of_delay"
                end as shipment_compliance from orders
)select shipping_mode,count(order_id) as nooforders from c1 where shipment_compliance in ("upto_2_days_of_delay","beyond_2_days_of_delay")
group by shipping_mode order by nooforders desc;
/*************************************************************************************************************************************/


/***********************************************************************************************************************************/
/* 5.An order is cancelled when the status of the order is either cancelled or SUSPECTED_FRAUD.
 Obtain the list of states by the order cancellation % and sort them in the descending order of the cancellation % ​Definition: 
 Cancellation % = Cancelled order / Total Orders​  
 Algorithm:
Input: Orders: Order_Id, Order_State and Order_Status
Expected Output: Order State | Cancellation Percentage;  Sort in descending order of cancellation %
Step 1: Filter for ‘CANCELED’ and ‘SUSPECTED_FRAUD’ from order_status column of the orders table
Step 2: From result of Step 1, perform aggregation – COUNT(order_id), group by Order_State; 
Step 3: Create separate aggregation of orders table - COUNT(order_id), group by Order_State; to get total orders
Step 4: Join results of Step 2 and Step 3 on Order_State
Step 5: Create new column with calculation Cancellation Percentage =Cancelled Orders / Total Orders
Step 6: Sort the final table in descending order of Cancellation Percentage */

 with can_od as(
 select order_state,count(order_id) as cancelled_orders from orders where order_status in ("suspected_fraud","canceled")
 group by order_state 
 ), tot_od as 
 ( select order_state,count(order_id) as total_orders from orders 
 group by order_state
 ) select t.order_state,c.cancelled_orders,t.total_orders,round((c.cancelled_orders/t.total_orders)*100,2) as percentation_cancellation from tot_od as t join can_od as c
 using(order_state)
 order by percentation_cancellation desc;
 /*****************************************************************************************************************************************/
 
 



