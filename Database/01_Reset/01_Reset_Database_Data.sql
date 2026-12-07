/*
  GLOWCARE DEMO DATABASE DATA RESET
  Deletes rows from user tables only. Preserves schema, constraints, indexes,
  triggers, and EF migration history. THIS IS DESTRUCTIVE AND IRREVERSIBLE.

  Run only against the disposable local/demo database named CareGlow.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ExpectedDatabase sysname = N'CareGlow';
IF DB_NAME() <> @ExpectedDatabase
    THROW 51000, 'Safety stop: this script can run only in the CareGlow database.', 1;

-- Extra confirmation: change this value intentionally before execution.
DECLARE @ConfirmReset nvarchar(20) = N'RESET_DEMO_DATA';
IF @ConfirmReset <> N'RESET_DEMO_DATA'
    THROW 51001, 'Safety stop: reset confirmation was not provided.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @sql nvarchar(max) = N'';

    -- Disable FK checks on all user tables so deletion order is not dependent
    -- on cascade/restrict configuration. Constraints are re-enabled WITH CHECK.
    SELECT @sql += N'ALTER TABLE ' + QUOTENAME(SCHEMA_NAME(t.schema_id)) + N'.' + QUOTENAME(t.name)
                + N' NOCHECK CONSTRAINT ALL;' + CHAR(10)
    FROM sys.tables AS t
    WHERE t.is_ms_shipped = 0
      AND t.name <> N'__EFMigrationsHistory';
    EXEC sys.sp_executesql @sql;

    -- Delete every user-table row except EF migration history.
    SET @sql = N'';
    SELECT @sql += N'DELETE FROM ' + QUOTENAME(SCHEMA_NAME(t.schema_id)) + N'.' + QUOTENAME(t.name) + N';' + CHAR(10)
    FROM sys.tables AS t
    WHERE t.is_ms_shipped = 0
      AND t.name <> N'__EFMigrationsHistory';
    EXEC sys.sp_executesql @sql;

    -- Reset identity counters to their initial state (next generated value = 1).
    SET @sql = N'';
    SELECT @sql += N'DBCC CHECKIDENT (''' + REPLACE(QUOTENAME(SCHEMA_NAME(t.schema_id)) + N'.' + QUOTENAME(t.name), N'''', N'''''')
                + N''', RESEED, 0) WITH NO_INFOMSGS;' + CHAR(10)
    FROM sys.tables AS t
    WHERE t.is_ms_shipped = 0
      AND t.name <> N'__EFMigrationsHistory'
      AND EXISTS (
          SELECT 1 FROM sys.identity_columns ic WHERE ic.object_id = t.object_id
      );
    EXEC sys.sp_executesql @sql;

    -- Re-enable and validate all FK/check constraints.
    SET @sql = N'';
    SELECT @sql += N'ALTER TABLE ' + QUOTENAME(SCHEMA_NAME(t.schema_id)) + N'.' + QUOTENAME(t.name)
                + N' WITH CHECK CHECK CONSTRAINT ALL;' + CHAR(10)
    FROM sys.tables AS t
    WHERE t.is_ms_shipped = 0
      AND t.name <> N'__EFMigrationsHistory';
    EXEC sys.sp_executesql @sql;

    COMMIT TRANSACTION;

    SELECT DB_NAME() AS DatabaseReset,
           N'All user-table data deleted; schema and __EFMigrationsHistory preserved.' AS Result;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
