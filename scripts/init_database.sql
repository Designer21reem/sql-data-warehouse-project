/* 
===========
create db and schemas 
===========

script purpose:
this script creates a new db named 'DataWarehouse' after checking if it already exists.
if the db exists, it is dropped and recreated. Additionally , the script sets 3 schemas within the db : 'bronze', 'silver','gold'.

warning::
running this script will drop the entire 'DataWarehouse' db if it exists. All data in db will be permenently deleted.
proceed with caution and ensure you have proper backups before runing this script. 

*/

USE master;
go


-- drop and recreate the 'DataWarehouse' db
if exists(select 1 from sys.databases where name ='DataWarehouse')
begin
    alter database DataWarehouse set SIGNAL_USER WITH ROLLBACK IMMEDIATE;
    DROP database DataWarehouse;
end;
go

-- create 'DataWarehouse' db 
use master;

create database DataWarehouse;

use DataWarehouse;

create schema bronze;
go --معناها من نحدد ذن لاوامر كلها سوا ونضغط execute
  --فا ينفذ لاول بعدين ينزل ينفذ الي بعده
create schema silver;
go
create schema gold;
