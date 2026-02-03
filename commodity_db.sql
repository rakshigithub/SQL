use commodity_db;

/************************************************************************************************
Question 1: Get the common commodities between the Top 10 costliest commodities of 2019 and 2020.*/
with p_19 as (
select commodity_id,max(retail_price) as price_2019 from price_details where year(date)=2019
group by commodity_id
order by price_2019 desc limit 10
),p_20 as (
select commodity_id,max(retail_price) as price_2020 from price_details where year(date)=2020
group by commodity_id
order by price_2020 desc limit 10
) select commodity_id,price_2019,price_2020,commodity 
from p_19 join p_20 using(commodity_id)
join commodities_info as ci 
on p_19.commodity_id= ci.id;
/*************************************************************************************************/


/************************************************************************************************
Question 2: What is the maximum difference between the prices of a commodity at one place vs the other 
for the month of Jun 2020? Which commodity was it for?

Algorithm:
Input: price_details: Id, Region_Id, Commodity_Id, Date and Retail_Price; commodities_info: Id and Commodity
Expected Output: Commodity | price difference;  Retain the info for highest difference
Step 1: Filter Jun 2020 in Date column of price_details
Step 2: Aggregation – MIN(retail_price), MAX(retail_price) group by commodity
Step 3: Compute the difference between the Max and Min retail price
Step 4: Sort in descending order of price difference; Retain the top most row */
with cte as (
select *, max_price-min_price as price_diff from
(select commodity_id ,min(retail_price) as min_price ,max(retail_price) as max_price from price_details where date_format(date,"%Y-%M") ="2020-June"
group by commodity_id
) as sq
order by price_diff desc
limit 1
) 
select cte.*,ci.commodity from cte
join commodities_info as ci
on cte.commodity_id=ci.id;
/*************************************************************************************************/


/************************************************************************************************
Question 3: Arrange the commodities in order based on the number of varieties in which they are available, 
with the highest one shown at the top. Which is the 3rd commodity in the list? 

Algorithm:
Input: commodities_info: Commodity and Variety
Expected Output: Commodity | Variety count;  Sort in descending order of Variety count
Step 1: Aggregation – COUNT(DISTINCT variety), group by Commodity
Step 2: Sort the final table in descending order of Variety count */
select commodity,count( distinct variety) as varieties
from commodities_info
group by commodity
order by varieties desc,commodity asc;
/*************************************************************************************************/


/************************************************************************************************
Question 4: In the state with the least number of data points available. 
Which commodity has the highest number of data points available?

Algorithm:
Input: price_details: Id, region_id, commodity_id region_info: Id and State commodities_info: Id and Commodity
Expected Output: commodity;  Expecting only one value as output
Step 1: Join region info and price details using the Region_Id from price_details with Id from region_info
Step 2: From result of Step 1, perform aggregation – COUNT(Id), group by State; 
Step 3: Sort the result based on the record count computed in Step 2 in ascending order; 
		Filter for the top State
Step 4: Filter for the state identified from Step 3 from the price_details table
Step 5: Aggregation – COUNT(Id), group by commodity_id; Sort in descending order of count 
Step 6: Filter for top 1 value and join with commodities_info to get the commodity name */
with rid as(
select id from region_info
where state =
(
select r.state from price_details as pd
join region_info as r
on pd.region_id=r.id
group by r.state
order by count(pd.id) asc
limit 1
)) ,commid as
( 
select count(id) as cnt, commodity_id from price_details where region_id in(select id from rid)
group by commodity_id
order by cnt desc
) select commid.*,ci.commodity from commid join commodities_info as ci
on commid.commodity_id=ci.id;
/*************************************************************************************************/


/*******************************************************************************************************
Question 5: What is the price variation of commodities for each city from Jan 2019 to Dec 2020. 
			Which commodity has seen the highest price variation and in which city?
Algorithm:
Input: price_details: Id, region_id, commodity_id, date, retail_price 
	   region_info: Id and City 
	   commodities_info: Id and Commodity
Expected Output: Commodity | city | Start Price | End Price | Variation absolute | Variation Percentage;  
Sort in descending order of variation %

Step 1: Filter for Jan 2019 from Date column of the price_details table
Step 2: Filter for Dec 2020 from Date column of the price_details table
Step 3: Do an inner join between the results from Step 1 and Step 2 on region_id and commodity id
Step 4: Name the price from Step 1 result as Start Price and Step 2 result as End Price
Step 5: Calculate Variations in absolute and percentage; 
		Sort the final table in descending order of Variation Percentage
Step 6: Filter for 1st record and join with region_info, commodities_info to get city and commodity name */
with j19 as
(
select * from price_details where date_format(date,"%Y-%b")="2019-Jan"
),d20 as 
(
select * from price_details where date_format(date,"%Y-%b")="2020-Dec"
),all_data as
(
select j.region_id,j.commodity_id,j.date as start_date,j.retail_price as start_price,
d.date as end_date,d.retail_price as end_price
from j19 as j inner join d20 as d
on j.region_id = d.region_id
and j.commodity_id=d.commodity_id
),pd as
(
select region_id,commodity_id,start_price,end_price,
(end_price-start_price) as price_diff,
((end_price-start_price)/start_price)*100 as perc_price_diff
from all_data
)select pd.*,c.commodity,c.variety,r.centre,r.state
from pd join commodities_info as c
on pd.commodity_id=c.id
join region_info as r
on pd.region_id=r.id;
/*********************************************************************************************************/
