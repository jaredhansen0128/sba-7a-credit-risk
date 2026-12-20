# SBA 7(a) Credit Risk Analysis
*Vintage loss curves, exploratory data analysis, and default models.*

## Summary
- **Data**: The vintage curves use all 480k disbursed loans across FY2010-2019. EDA and the logit models used only terminal-status loans (paid in full or charged off), 348k in total, from FY2010-2017. 2018 and 2019 were not used for these datasets due to censoring.

- **Lender-share gross losses average 1.8% (1.58%-2.03%) six years in for FY2011-2019.** With the SBA guarantee removed from the calculation, the percentage of cumulative gross charge-off dollars over all disbursed loans for the FY2011-2019 vintages is near 2%. FY2010's rate is higher at 2.8%.

- **About 60% of a vintage's 10-year charge-offs arrive in the first 5 years.** This is according to the FY2010-2015 cohort. Further analysis suggested the FY2018-2019 vintages may be missing 16–26% of their eventual charge-offs, which supports my choice to exclude them from EDA and the model.

- **Priors**: Five priors were recorded before analysis and graded afterward: one confirmed (Retail's elevated risk), one disconfirmed (larger loans default more), two partially supported, and one inconclusive.

- **Model**: Term was identified as a leakage (term modulo 12 encodes [defaults]), found in a paper published in October 2026 (https://arxiv.org/pdf/2610.03259). I confirmed in my EDA dataset. The final model (Model C) includes five features and an AUC of 0.61, dropped from the 0.75 score of the leaky model (Model v1). SBA data does not include borrower-level features such as credit scores and financial ratios, which limits its ability to predict default.

- **Components**: The main pieces of the project are vintage curves (vc_graphs.ipynb & vc_vintage_curves.sql), the final (06_new_logit.ipynb) and leaky model (03_logistic_regression_model.ipynb), and EDA (02_exploratory_data_analysis.ipynb).

## About
I am a B2B Credit Analyst at a security services company, where I assess the creditworthiness of its business customers. I built this project to apply my credit background to real loan data using Python, SQL, and statistical modeling.

## Goal
The goal for EDA is to determine which industries have higher default rates than the portfolio average and which loan sizes (split into deciles) show higher probabilities of default through EDA. For the logit model, the goal is finding the predictive weight of each feature and comparing odds ratios/findings across features and cross-referencing with EDA.

## Data
SBA FOIA 7(a) loan-level CSV files from https://data.sba.gov/dataset/7-a-504-foia.

File: FY2010-FY2019, as-of date 2025-12-31. 545,751 total loans.
- FY2018-FY2019 records are loaded but excluded from EDA and logit models.

- SBA updates this data quarterly, so you may see some slight variation in your data compared to mine if you download the most recent dataset.

The Small Business Jobs Act increased the max loan size from $2MM to $5MM on Sep 27th, 2010, three days before FY2010 ended. Only 3% of loans during FY2011-2017 in the EDA dataset were over $2MM, indicating this likely has a limited effect on loan size findings. The model's dataset only has three fewer records than EDA's (due to having NULL collateral_ind), so this applies to the model as well, although the model has not been refitted without 2010 to confirm.

## Scope
The time window for **EDA and the logit model is FY2010-2017**, changed from FY2000-FY2019 for two reasons: 
1) The Small Business Jobs Act of 2010 permanently raised the 7(a) maximum loan size from $2M to $5M, so combining FY2000-2009 with FY2010-2019 would confound any analysis based on loan size. 
2) A significant amount of loans in FY2018 and FY2019 have not had enough time to mature, as evidenced by EXEMPT loan statuses being over 20% each year. FY2020-CurrentFY is excluded for the same reason.

The 2010-2017 period is under consistent regulation and contains both a post-crisis recovery period and an expansionary period.

The **vintage curves cover FY2010-2019**.

## Vintage Curves
Vintage curves were created for all 480k disbursed loans in the FY2010-2019 cohort at a quarterly granularity. When referenced below, "age" refers to quarters, so "age 10" means "10 quarters since the loan was approved." Loan ages start at 0.

The cumulative charge-off rate by loan count for each vintage curve at age 24 (the last age where all vintages are reported) shows 2010 having the highest charge-off rate followed by the years 2018, 2017, and 2019. FY2010 had the highest rate of charge-offs out of all vintages by age 6, which is consistent with the post-recession economy.

Lender-share gross losses average 1.8% (1.58%-2.03%) at age 24 from FY2011-2019. FY2010 is higher at 2.8%. Lender-share gross losses exclude the SBA guarantee from their formula and do not include recoveries.

FY2010-2015 had 60.4% (59.4%-61.4%) of their age 40 charge-offs reported by quarter 20. FY2018 and FY2019 are observed through quarters 28 and 24. At those ages, FY2010-2015 had not yet reported 16% and 26% of their age-40 charge-offs, so FY2018-2019 may be missing a similar share. This supports the right-censoring concern I had which led to me removing FY2018 and FY2019 from EDA and the model. 

![Vintage curves](docs/images/vintage_curves.png)

## Model Performance

| Model | Features | Test AUC |
|---|---|---|
| **v1** (notebook 03) | size, term, NAICS sector, revolver, collateral | 0.75 (leaky) |
| **v2** (notebook 05) | v1 without term | 0.58 |
| **Model A** | v2 + subprogram + franchise | 0.61 |
| **Model B** | v2 + franchise (no subprogram) | 0.59 |
| **Model C, final** | Model A without revolver | 0.61 |

- The term leakage: Term_in_months likely changes after the origination date. The data dictionary's definition for this field, "Length of loan term," is ambiguous. 80% of loans have terms divisible by 12, and this subset has a 0.84% default rate. The other 20% of loans have a 35.58% default rate and account for 91% of the total defaults in Model v1's dataset.

- Model v1's AUC score of 0.75 was heavily influenced by the leakage. Removing it in Model v2 reduced the AUC to 0.58. The AUC for the final model, Model C, only reached 0.61.

- Due to the lack of borrower-level information such as financials and credit scores, the data is limited in its ability to discriminate between defaults and non-defaults. If I were to enhance the model, I would try extracting the spread from the interest rate and using county or state-level unemployment as features.

- **Model C:**
    - Model C excludes revolver_status because 95% of revolving loans in the model's dataset were under the FA$TRK subprogram, causing revolver's effect to be absorbed by subprogram when both were used in the model.

    - Subprogram is responsible for most of the additional signal in Model C as opposed to Model v2. Subprogram is somewhat representative of which vintages a loan was active in, however, since some subprograms started later or ended early in the FY2010-2017 period.

    - Franchise loans showed ~29% higher odds of default in Model C, but the effect is concentrated in recent vintages, which may reflect censoring rather than franchise risk.

    - Cross-validation showed AUCs ranged between 0.60 and 0.62 across five folds, indicating the AUC score of 0.61 is stable. An AUC of 0.61 indicates that the model assigns a higher predicted probability of default to a randomly chosen defaulted loan than a randomly chosen non-defaulted loan about 61% of the time.

    - Calibration Curve: Bins 1-5 are well calibrated while bins 6-7 overpredict and bins 8-9 underpredict.

    - Variance Inflation Factor (VIF) measures how much each feature overlaps with the others. High overlap widens the uncertainty around individual coefficients in the model. No VIF exceeded about 2.4 against a threshold of 5, so overlap is not distorting the estimates.

    - Model v1 vs Model C:

        ![Model v1](docs/images/model_v1.png)

        ![Model C](docs/images/model_c.png)

## Priors
### Original Priors
Overall, my expectation is that larger loan sizes will display higher default rates. I also believe that retail will carry high risk amongst the industries and experience high impact from loan size due to thin margins, high overhead, and fluctuating demand. Construction is in a gray area; although they are likely to pay slow due to the nature of their work, I have not witnessed many defaults or bankruptcies from companies in this sector. Construction companies also likely correlate loan size with project payout size, so I expect both this industry's impact from loan size and overall default rate to be average*.

*I worded this incorrectly; rather than 'average', I was expecting default rates for Construction to remain stable across loan sizes rather than mirroring the average industry's sensitivity to loan size.

### Prior Evaluation
- *Loan Size*
    - Do Large Loans Have Higher Default Rates?: **No.** Disconfirmed in both the EDA data and Model C.

- *Retail*
    - Higher than Average Risk?: **Yes.** Confirmed in both EDA and the model. Retail had one of the top 5 highest odds ratios in Model C out of the nineteen NAICS sectors.

    - Sensitive to Loan Size?: **Yes, but not in the direction I expected.** The association holds, but default risk falls as loan size rises, which is the opposite of the thin-margin mechanism I predicted.

- *Construction*
    - An Average Risk Industry?: **Not quite.** Roughly average in the EDA data, but higher risk than most sectors conditionally. Only seven of nineteen sectors have a higher odds ratio than Construction, which is the model's reference category.

    - Not Sensitive to Loan Size?: **Inconclusive.** Chi-square test of independence showed loan sizes in Construction are associated with default unless the $100K–$150K decile is removed.

## Key Findings: EDA vs Model C
**Gross Approval**
- In EDA, the risk of default decreased as loan size increased.

- The leaky model (Model v1) indicated odds of default increased by 11% for every doubling in loan size, contradicting EDA findings. Model C meanwhile fell in line with EDA's finding, with the odds of default decreasing by about 10% with every doubling.

**NAICS Sector**
- *Retail*
    - Retail's default rate of 8.81% fell above the 75th percentile of the default rate distribution between NAICS sectors. Chi-square test of independence indicated that the association between Retail's default rate and loan size is statistically significant.

    - Retail showed a 7% higher odds of default than Construction in Model C.

    - Retail showed high sensitivity to loan size, with the risk of default decreasing by over half between the lowest and highest loan size decile.

![NAICS Sector Default Rate Distribution](docs/images/naics_distribution.png)

- *Construction*
    - Construction's default rate was within the IQR of the default rate distribution between NAICS sectors. I narrowly failed to reject the hypothesis that Construction is not associated with default rate.

    - Construction's default rates ranged from 6.1%-10.1% between deciles. The 10.1% default rate is in the $100K-$150K decile, which contained outliers amongst many sectors. With that decile removed, I failed to reject the null hypothesis that the risk of default for Construction is not significantly associated with loan size.

    - In Model C, only seven other industries showed higher odds of default than Construction, suggesting that Construction displays above-average risk when all other features are held constant.

![Default Rates by Loan Size and Industry](docs/images/size_naics_rates.png)

**Collateral**
- 71% of loans have collateral reported in the EDA dataset.

- Unsecured loans showed a default rate of about 10% while secured loans had a default rate of around 7% in the EDA dataset.

- Secured loans have about 27% lower odds of default than unsecured loans.

## Limitations
- No borrower financials or credit information are available in the data.

- The macroeconomic conditions are not factored in the model; the vintages span years FY2010-2017, beginning from the recovery from the 2008 crisis and the following expansionary period.

- No loans originated during a recessionary period, although many were active during the COVID recession. The model may understate risk in stressed conditions.

- Only terminal loans, which were either Paid In Full or Charge-Offs, were included in the data. This inherently inflates default rates and can skew towards loans which were paid off early.

- The model used a single pooled size slope for loan size across all NAICS sectors, so it could not test whether some industries are more sensitive to loan size than others.

- Out-of-time tests (training on earlier vintages and testing on later ones) were not used for any of the models.

## AI Use and Resources

Claude Chat is regularly used for organization/planning, review, and learning more advanced/project-specific concepts. Perplexity and Google AI Mode were occasionally used for syntax help. The code, final analytical decisions (decisions.md), and final project ideas are my own. All suggestions from AI that were used in the project were evaluated/researched before implementing. The core of my learning came from DataCamp, which I earned two certifications from ("Associate Data Analyst" for PostgreSQL and "Python Data Associate").

Other sources used include Stack Overflow, official Python package documentation, government sources (e.g. SBA, FDIC), and other miscellaneous resources such as W3Schools and published research papers.

## Setup

<details>
<summary>Steps to Reproduce</summary>

Part 1: EDA and Logit Analysis
1. Run sql/01_create_database.sql, sql/02_create_schema.sql, and sql/03_create_table.sql against a local PostgreSQL instance in that order.
2. Run pip install -r requirements.txt in the terminal.
3. Create a .env file with DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD.
4. Run scripts/test_connection.py to verify the connection.
5. Place FY2010-FY2019 CSV in data/raw/.
6. Run scripts/load_CSVs.py.
7. Run notebooks/01_data_validation.ipynb.
8. Run sql/04_create_naics_sector_descriptions.sql followed by sql/05_create_view.sql.
9. Run notebooks/02_exploratory_data_analysis.ipynb.
10. Run sql/06_create_model_view.sql.
11. Run notebooks/03_logistic_regression_model.ipynb.

Part 2: Vintage Curves
12. Run sql/vc_population_vw.sql.
13. Run sql/vc_spine.sql.
14. Run sql/vc_vintage_curves.sql.
15. Run notebooks/vc_graphs.ipynb.

Part 3: Refit & New Models
16. Run notebooks/05_logit_refit_term.ipynb
17. Run sql/09_new_model_view.sql.
18. Run notebooks/06_new_logit.ipynb.

07_subprograms.sql, 08_size_x_term.sql, and 04_size_term_bubble.ipynb. are not included because they involved deeper analysis into term's effect on other fields before term was exposed as a leakage.
</details>