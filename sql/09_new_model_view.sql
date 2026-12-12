/* 
   Confirmed there are no records in franchise_code which are empty strings or other edge cases.
   All loans have a subprogram, confirmed.
   Jobs supported was incorporated into the original query.
   Jobs supported will be checked to see if it is correlated with loan size. About 16% of records in this field are 0.
   0.85% of jobs supported are over 100. Only two are NULL. These were cut from sba.vw_loans_clean which sba.vw_loans_model is derived from.
   New additions/exclusions do not add or remove any new records. subprogram IS NOT NULL safeguard is not currently necessary.
*/

BEGIN;

DROP VIEW IF EXISTS sba.vw_new_model;

CREATE VIEW sba.vw_new_model AS

SELECT m.*,
       CASE WHEN COUNT(*) OVER (PARTITION BY subprogram) < 500 THEN 'Other'
       ELSE subprogram END AS subprogram,
       CASE WHEN r.franchise_code IS NULL THEN 0
       ELSE 1 END AS is_franchise
FROM sba.vw_loans_model AS m
JOIN sba.loans_raw AS r
USING(loan_id)
WHERE r.collateral_ind IS NOT NULL
  AND r.subprogram IS NOT NULL;

COMMIT;