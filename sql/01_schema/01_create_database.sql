USE master;
GO
DROP DATABASE home_credit;
GO
CREATE DATABASE home_credit
ON PRIMARY (NAME = home_credit,     FILENAME = 'D:\SQLData\home_credit.mdf')
LOG ON     (NAME = home_credit_log, FILENAME = 'D:\SQLData\home_credit_log.ldf');
GO
ALTER DATABASE home_credit SET RECOVERY SIMPLE;
GO
USE home_credit;
GO
CREATE SCHEMA raw;
GO
CREATE SCHEMA clean;
GO
CREATE SCHEMA mart;
GO
SELECT name, physical_name FROM sys.database_files;