# Decisions
## Scope Decisions
FY2010-2017. Original time window for the project was FY2000-FY2019. This has been changed to FY2010-2017 for two reasons: 
1) The Small Business Jobs Act of 2010 permanently raised the 7(a) maximum loan size from $2M to $5M, so combining FY2000-2009 with FY2010-2019 would confound any analysis based on loan size. 
    *Note: The act was passed on September 27th, 2010, the tail end of FY2010. FY2010's loan cap was limited to $2MM, and it was determined that only about 3% of loans in the EDA dataset were over $2MM, meaning the effect of this act was minimal on the FY2010-2017 cohort.
2) A significant amount of loans in FY2018 and FY2019 have not had enough time to mature, as evidenced by EXEMPT loan statuses being over 20% each year. FY2020-CurrentFY is excluded for the same reason.

## Cleaning Decisions
- The analysis and model will focus on loans that have terminated. As such, all loans with statuses of EXEMPT, COMMIT, and CANCLD will be removed. Only loans with statuses of PIF or CHGOFF will be used in the analysis and model.
- All loans with terms_in_months over 324 months (25 year maximum limit + 2 years extension for construction), will be removed. Terms reported as 0 will be assumed as null and removed.
- Loans with reported jobs_supported exceeding 100, the 99th percentile, will be removed.
- Rows without NAICS will be removed (2 total loans).
- Rows without jobs_supported will be removed (2 total loans).
- Geography fields are being excluded since they will not be referred to in the analysis or by the model.
- gross_approval, approval_fiscal_year, two-digit naics sector, term_in_months, and revolver_status will be used as features in the model.
- No duplicates are being removed, as some of them may be parallel loans. Only 0.7% of the included data is affected by potential duplicates. Many duplicates are in the Transportation and Warehousing sector.

## Priors Decisions
- Grocery vs specialty store prior (which would have been updated to inelastic goods vs elastic goods retailers) is removed from the project to reduce complexity.
- All remaining priors will be tested for accuracy.

## Model Decisions (First Logit, Model v1) (03_logistic_regression_model.ipynb)
- Logistic Regression is being used instead of XGBoost so that the coefficients can be evaluated.
- naics_sector will be used in the model.
- gross_approval will be a feature, but transformed to log2 due to the data being right-skewed.
- approval_fiscal_year will not be used in the model since the view contains only loans that have terminated, artificially increasing the default rate as the vintage year becomes more recent since less loans have had enough time to be paid in full.
- term_in_months will be included and binned because it clusters at specific maturities and shows a sharp level of defaults at 60 months that a continuous slope can't capture. Bins are anchored to SBA maturity caps, such as 300 representing the max for real estate and 84 representing the max for revolving accounts.
- The SQL view used for the model will be layered on the original view with the addition of collateral_ind.
- VIF of 5 or higher will be used to determine whether there is notable overlap between features.
- Class-weighting and SMOTE are not used since it would shift predicted probabilities away from the portfolio mean. The calibration curve confirms the unweighted model produces well-calibrated probabilities.
- The model is unpenalized since penalization would bias the coefficients toward zero, understating their effects and invalidating the standard errors.
- The 241-324mo term_in_months bin was created from the 241-300 and 301-324 bins due to quasi-separation in the sparse 300-324mo bucket, which caused the model to fail to converge.
- Reference categories:- Features and References:
    - Log2-transformed gross_approval.
        - No reference
    - term_in_months split into 6 bins. 
        - Ref: 61-84mo
    - revolver_status. 
        - Ref: non-revolver (0)
    - collateral_ind. 
        - Ref: unsecured (0)
    - naics_sector_description.
        - Ref: Construction
- Confusion matrix is no longer in play since any threshold choice requires assumptions about the relative cost of false positives and false negatives, which the data doesn't support. AUC summarizes discrimination across all thresholds.

### Refit (Second Logit, Model v2) (05_logit_refit_term.ipynb)
- A paper identified that 'term modulo 12 encodes the label [is_default]' in an SBA dataset from Kaggle, and I confirmed the same phenomenon in my dataset.
- Term is confirmed to be a leak; term was removed from the model. The removal of the leakage from the refitted logit resulted in the AUC dropping from 0.75 to 0.58.

### Models A-C (06_new_logit.ipynb)
Model names used: v2 = refit without term (nb 05); Model A = v2 + subprogram + is_franchise; Model B = v2 + is_franchise; Model C = Model A without revolver_status (final).

- Candidate features: 
    - subprogram (ref: FA$TRK (Small Loan Express)) 
    - is_franchise (also referred to as franchise flag) (0/1 flag built from franchise code; ref: non-franchise) No franchise codes appeared to be representing nulls/blanks.
    - jobs_supported
- Single-feature AUC screen: each candidate and existing feature was fit alone as a leakage screen, an idea used in the paper that identified the term leak. No feature exceeded 0.56, so none showed signs of leakage.
- jobs_supported is excluded. Its single-feature AUC is about 0.50, which is in line with random chance. The field is right-skewed with about 16% zeros, so it was transformed to log2(jobs + 1). A binned default-rate check showed a non-monotonic M-shaped pattern that a single linear term cannot capture. Binning was not pursued given the weak signal.
- subprogram is kept. Programs have loan size caps, so subprogram overlaps with loan size. The loan size odds ratio is stable with and without subprogram (about 0.93 in Model B vs. 0.90 in Model A), so the overlap does not distort it. Caveat: four programs ended partway through FY2010-2017 and two began in FY2011, so subprogram odds ratios partly reflect the vintages each program was active in.
- is_franchise is kept with a caveat. Odds ratio is 1.29 (CI 1.23-1.36) in Model A. The franchise default gap widens mostly in recent vintages, which are the most affected by censoring, so the odds ratio is likely inflated by vintage.
- revolver_status is dropped from the final model. 95% of revolving loans fall under FA$TRK, so revolver status mainly signals whether a loan is in FA$TRK. With subprogram added, revolver's odds ratio moved from about 0.70 to about 1.0 (indicating that revolver adds no additional information once subprogram is involved), and removing it left AUC unchanged.
- XGBoost challenger is not being pursued. Instead, I plan to build a separate model on Freddie Mac data, which includes borrower-level features that the SBA data lacks.

## Vintage Curves
- Population: All disbursed loans approved from FY2010-2019 (loan status is PIF, CHGOFF, or EXEMPT) instead of only terminal loans. CANCLD loans and COMMIT (undisbursed) loans are excluded.
- Vintages: FY2010-2019. Fiscal years run from October through September.
- Age: All completed quarters for each loan starting from approval date. Age starts at 0 and includes the wait before first disbursement (~58 days on average).
- Data as-of date: 2025-12-31. All ages will end at this date.
- Approval date will indicate which vintage a loan resides in.
- CHGOFF loans with NULL charge off dates will be excluded (9 total).
- Measures (cumulative gross charge-off rates; the data has no recoveries): 
    - Count: Cumulative CHGOFF loans by age divided by all loans in the vintage (PIF + CHGOFF + EXEMPT).
    - Lender-share dollars: Cumulative sum of (gross_charge_off_amount * lender share) divided by sum of (gross_approval * lender share) across all loans in the vintage. Lender share is 1 − (sba_guaranteed_approval / gross_approval), calculated for each loan.
- Figure: Two side-by-side Seaborn line graphs (count, dollars), one line per vintage. Y = measures, X = Ages.
- Priors:
    1. FY2010's cumulative count rate at age 6 quarters is higher than at least 7 of the other 9 vintages.
    2. For vintages with at least 40 quarters in age, at least 50% of the age-40 count rate is reached by age 20 as a result of the short-term loan effect on charge-off risk.