--use DataWarehouse
CREATE or alter procedure silver.load_silver as
begin
        declare @start_time datetime, @end_time datetime, @batch_start_time datetime, @batch_end_time datetime;
        begin try 
            set @batch_start_time = GETDATE();

            set @start_time =GETDATE();
            print'truncating table : crm_cust_info ';
            truncate table silver.crm_cust_info;
            print 'inserting data into : crm_cust_info';
            INSERT INTO silver.crm_cust_info (cst_id,cst_key,cst_firstname,cst_lastname,cst_marital_status,cst_gndr,cst_create_date)
            SELECT cst_id,
                   cst_key,
                   trim(cst_firstname) AS cst_firstname,
                   trim(cst_lastname) AS cst_lastname,
                   case when upper(trim(cst_material_status)) = 'S' then 'Single'
                        when upper(trim(cst_material_status)) = 'M' then 'Married'
                        else 'unknown'
                   end cst_material_status,
                   case when upper(trim(cst_gndr)) = 'F' then 'Female'
                        when upper(trim(cst_gndr)) = 'M' then 'Male'
                        else 'unknown'
                   end cst_gndr,
                   cst_create_date
            FROM   (SELECT *,
                           ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
                    FROM   bronze.crm_cust_info
                    WHERE  cst_id IS NOT NULL) AS t
            WHERE  flag_last = 1; -- this grante to choose uniqur PK
            set @end_time= GETDATE();
            print' >> load duration '+ cast(datediff(second,@start_time,@end_time) as nvarchar)+' seconds';
            print'==============================';
            -- go

            -------table 2------------
            set @start_time=GETDATE();
            print'truncating table : crm_prd_info ';
            truncate table silver.crm_prd_info;
            print 'inserting data into : crm_prd_info';

            --alter table bronze.crm_prd_info
            --alter column prd_start_dt datetime;
            insert into silver.crm_prd_info(prd_id,cat_id,prd_key,prd_nm,prd_cost,prd_line,prd_start_dt,prd_end_dt)
            select prd_id,
                   replace(SUBSTRING(prd_key,1,5),'-','_') as cat_id, -- 'substring' this for seprate string from combination of strings : we specifie the column then start postioin then num of char
                   SUBSTRING(prd_key,7,len(prd_key)) as prd_key,
                   prd_nm,
                   isnull(prd_cost,0) as prd_cost, -- its mean if the value of cost is null then replace it with zero
                   case when upper(trim(prd_line)) ='M' then 'Mountain'
                        when upper(trim(prd_line)) ='R' then 'Road'
                        when upper(trim(prd_line)) ='S' then 'other Sales'
                        when upper(trim(prd_line)) ='T' then 'Touring'
                        else 'unknown'
                   end as   prd_line,
                   cast(prd_start_dt as date),
                   cast(lead(prd_start_dt) over(partition by prd_key order by prd_start_dt)-1 as date) as prd_end_dt
            from bronze.crm_prd_info
            -- where SUBSTRING(prd_key,7,len(prd_key)) in (select sls_prd_key from bronze.crm_sales_details) --products dont have any orders
            -- where replace(SUBSTRING(prd_key,1,5),'-','_') not in (select distinct id from bronze.erp_px_cat_g1v2)
            set @end_time=GETDATE();
            print'load duration : '+ cast(datediff(second,@start_time,@end_time) as nvarchar)+' seconds';
            print'====================================================';
            --go
            --------table3----------

            set @start_time = GETDATE();
            print'truncating table : crm_sales_details ';
            truncate table silver.crm_sales_details;
            print 'inserting data into : crm_sales_details';

            insert into silver.crm_sales_details( 
                sls_ord_num ,
                sls_prd_key ,
                sls_cust_id     ,
                sls_order_dt    ,
                sls_ship_dt     ,
                sls_due_dt      ,
                sls_sales       ,
                sls_quantity    ,
                sls_price   )
            select 
                 sls_order_num,
                 sls_prd_key,
                 sls_cust_id,
                 case
                     when sls_order_dt=0 or len(sls_order_dt) !=8 then null
                     else cast(cast(sls_order_dt as varchar) as date)
                 end as sls_order_dt,
                 case
                     when sls_ship_dt=0 or len(sls_ship_dt) !=8 then null
                     else cast(cast(sls_ship_dt as varchar)as date)
                 end as sls_ship_dt,
                 case
                     when sls_due_dt=0 or len(sls_due_dt) !=8 then null
                     else cast(cast(sls_due_dt as varchar)as date) 
                 end as sls_due_dt,

                 case 
                     when sls_sales is null  or  sls_sales <=0  or sls_sales != sls_quantity * abs(sls_price)  then sls_quantity * abs(sls_price)
                     else sls_sales
                 end as sls_sales,     
     
                 sls_quantity,

                 case
                     when sls_price is null or sls_price<=0 then sls_sales / nullif(sls_quantity,0)
                     else sls_price
                 end as sls_price
            from bronze.crm_sales_details

            set @end_time=GETDATE();
            print'load duration : '+cast(datediff(second,@start_time,@end_time)as nvarchar)+' seconds';
            print'===============================================';


            --go


            -----table4-------------
            set @start_time=GETDATE();
            print'truncating table : erp_cust_az12 ';
            truncate table silver.erp_cust_az12;
            print 'inserting data into : erp_cust_az12';


            insert into silver.erp_cust_az12(cid,bdate,gen)
            select 
                case
                    when cid like 'NAS%' then SUBSTRING(cid,4,len(cid))
                    else cid 
                end as cid,

                case 
                    when bdate > GETDATE() then null
                    else bdate
                end as bdate,

                case
                    when upper(trim(gen)) in ('M', 'Male') then 'Male'
                    when upper(trim(gen)) in ('F','Female') then 'Female'
                    else 'unkonwn'
                end as gen
            from bronze.erp_cust_az12
            --where case
              --      when cid like 'NAS%' then SUBSTRING(cid,4,len(cid))
               --     else cid 
                --end not in (select cst_key from silver.crm_cust_info)


            --go

            set @end_time=GETDATE();
            print'load duration : '+cast(datediff(second,@start_time,@end_time)as nvarchar)+' seconds';
            print'===============================================';

            -----------table5----------
            set @start_time =GETDATE();
            print'truncating table : erp_loc_a101 ';
            truncate table silver.erp_loc_a101;
            print 'inserting data into : erp_loc_a101';


            insert into silver.erp_loc_a101 (cid,cntry)
            select 
                  replace(cid,'-','') as cid,
                  case
                      when trim(cntry)='' or cntry is null then 'unknown'
                      when trim(cntry) in ('US','USA') THEN 'United States'
                      when trim(cntry)='DE' then 'Germany'
                      else cntry
                  end as cntry
                  from bronze.erp_loc_a101
                  --where replace(cid,'-','') not in (select cst_key from silver.crm_cust_info)

            set @end_time=GETDATE();
            print'load duration : '+cast(datediff(second,@start_time,@end_time)as nvarchar)+' seconds';
            print'===============================================';

            --go
            ---------table6--------
            set @start_time=GETDATE();
            print'truncating table : erp_px_cat_g1v2 ';
            truncate table silver.erp_px_cat_g1v2;
            print 'inserting data into : erp_px_cat_g1v2';


            insert into silver.erp_px_cat_g1v2(id,cat,subcat,maintenance)
            select 
                  id,
                  cat,
                  subcat,
                  maintenance
            from bronze.erp_px_cat_g1v2

            set @end_time=GETDATE();
            print'load duration : '+cast(datediff(second,@start_time,@end_time)as nvarchar)+' seconds';
            print'===============================================';

            set @batch_end_time =GETDATE();
            print'silver loading duration : ' + cast(datediff(second,@batch_start_time,@batch_end_time) as nvarchar) + ' seconds';
            print'===========================================';
   end try
   begin catch
        print'===========================================';
        print'error occured during loading sliver layer';
        print'error message : ' + error_message();
        print'error number : ' + cast(error_number() as nvarchar);
        print'error state : ' + cast(error_state() as nvarchar);
        print'===========================================';
   end catch
end

go
exec silver.load_silver
