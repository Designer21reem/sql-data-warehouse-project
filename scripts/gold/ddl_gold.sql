if object_id(' gold.dim_customers','V') is not null
   drop view  gold.dim_customers;
go
  
create view gold.dim_customers as 
 select 
            ROW_NUMBER() over (order by cst_id) as customer_key,--surrogate key 
            ci.cst_id as customer_id,
            ci.cst_key as customer_number,
            ci.cst_firstname as first_name,
            ci.cst_lastname as last_name,
            cl.cntry as country,
            ci.cst_marital_status as marital_status,
             case 
                when ci.cst_gndr != 'unknown' then ci.cst_gndr
                else coalesce(ca.gen,'unknown')
            end as gender,
            ca.bdate as birthdate,
            ci.cst_create_date as create_date
    from silver.crm_cust_info ci
    left join silver.erp_cust_az12 ca
    on  ci.cst_key=ca.cid
    left join silver.erp_loc_a101 cl
    on ci.cst_key=cl.cid

go
----------------------------------------------------------------------------
if object_id(' gold.dim_product','V') is not null
   drop view  gold.dim_products;
go
create view gold.dim_product as
    select 
          row_number() over(order by pn.prd_start_dt ,pn.prd_id) as product_key,-- surrogate key
          pn.prd_id as product_id,
          pn.prd_key as product_number,
          pn.prd_nm as product_name,
          pn.cat_id as category_id,
          coalesce(pc.cat,'unknown') as category,
          coalesce(pc.subcat,'unknown') as sub_categories,
          coalesce(pc.maintenance,'unknown') as maintenance,

          pn.prd_cost as cost,
          pn.prd_line as product_line,
          pn.prd_start_dt as start_time
         
          --pn.prd_end_dt
    from silver.crm_prd_info pn
    left join silver.erp_px_cat_g1v2 pc
    on pn.prd_key = pc.id
    where prd_end_dt is null  --filter out all historical data


go
-------------------------------------------------------------------------------------
if object_id('gold.fact_sales','V') is not null
   drop view gold.fact_sales;
go
create view gold.fact_sales as
select 
      sd.sls_ord_num as order_number,
      pr.product_key, -- this surrogate key of product , instead of sd.sls_prd_ke
      cu.customer_key, -- this surrogate key of customer , instead of sd.sls_cust_id
      sd.sls_order_dt as order_date,
      sd.sls_ship_dt as shipping_date,
      sd.sls_due_dt as due_date,
      sd.sls_sales as sales_amount,
      sd.sls_quantity as quanity,
      sd.sls_price as price

from silver.crm_sales_details sd
left join gold.dim_product pr
on sd.sls_prd_key=pr.product_number
left join gold.dim_customers cu
on sd.sls_cust_id= cu.customer_id

---for check forign key integrity (dim)
select * 
from gold.fact_sales f
left join gold.dim_customers c
on c.customer_key=f.customer_key
left join gold.dim_product p
on p.product_key=f.product_key
where p.product_key is null
