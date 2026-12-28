-- check for nulls or duplicates in primary key
-- expectation :no result

select cst_id , count(*) 
from bronze.crm_cust_info
group by cst_id 
having count(*)>1 or cst_id is null;



-- check for unwanted spaces (check all string values in table)
select cst_key  
from bronze.crm_cust_info
where cst_key != trim(cst_key); -- if the original value is not equil to same value after trimming it means there are spaces


-- data standardization and consistency
select distinct cst_gndr, count(*)
from bronze.crm_cust_info
group by cst_gndr


select distinct cst_material_status, count(*)
from bronze.crm_cust_info
group by cst_material_status

--use DataWarehouse;
--check primary key for nulls or duplicate

select prd_id,
count(*) 
from bronze.crm_prd_info
group by prd_id
having count(*)>1 or prd_id is null


--check for unwanted spaces 
select prd_nm
from bronze.crm_prd_info
where prd_nm != trim(prd_nm)

-- check for nulls or negative numbers

select prd_cost
from bronze.crm_prd_info
where prd_cost is null or prd_cost <0

-- data standraization and consistency 
select distinct prd_line
from bronze.crm_prd_info


-- check for invalid date orders
select * from bronze.crm_prd_info
where prd_end_dt < prd_start_dt

-- check for invalid date
-- check if we have negative time or zero 
-- check if it is not 8 like: 20220101 , if not 8 then its bad data
-- check of boundaries of the date range
select 
nullif(sls_order_dt,0) as sls_order_dt
from bronze.crm_sales_details
where sls_order_dt <=0 
or len(sls_order_dt) !=8 
or sls_order_dt>20600101 
or sls_order_dt<19000101



-- check data consistency : between sales , quantity, and price
-- dales = quantity * price
-- values must not be null , zero, or negative
select distinct
  sls_sales,
  sls_quantity,
  sls_price
from bronze.crm_sales_details
where sls_sales != sls_quantity * sls_price
or sls_sales is null
or sls_quantity is null 
or sls_price is null
or sls_sales <= 0
or sls_quantity <= 0 
or sls_price <= 0
order by sls_sales,
  sls_quantity,
  sls_price
-- if sales is negative , zero or null , drive it using quantity and price 
-- if price is zero or null, calc it using sales and quantity
-- if price is negative , convert it to a postitive 


-- check birthday if there is someone older than 100 years or his birthday in future
select distinct bdate from bronze.erp_cust_az12
where bdate < '1925-01-01' or bdate > GETDATE()


