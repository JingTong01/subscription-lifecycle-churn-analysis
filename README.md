# Subscription Lifecycle and Churn Analysis

End-to-end analysis of a paid music-streaming subscription service (KKBox, ~23M transactions, 2015–2017): SQL modelling of subscription lifecycles, survival analysis of when and why subscribers churn, and engagement signals that predict churn before it happens.

> **Status: in progress.** Data pipeline, subscription spells and cohort analysis are complete; survival analysis is next. See [Progress](#progress).

## Business questions

1. **When** do subscribers churn? Which months of a subscription are the riskiest?
2. **Who** churns? How do auto-renewal, plan type, trials and discounts relate to churn?
3. Does **engagement drop before churn**, and how many weeks before expiry is it visible?
4. Which **lifecycle states** do subscribers move through, and where do they leak?
5. What should the business **do**, and how would we test it?

## Key results

- **The first renewal is the critical moment:** typical cohorts lose 20–35 percentage points at the first renewal, then stabilise; about half are still subscribed after a year.
- **Free trials rarely convert:** only ~12% of trial starters remain after 30 days, and trial-heavy campaigns explain the largest churn spikes (up to 29% in a month).
- **Payment channel, not auto-renewal, drives retention:** auto-renewers stay longer, but the effect disappears once payment method is controlled (Cox hazard ratio 1.03), a case of confounding.
- **Churn is predictable:** a gradient-boosting model (ROC-AUC 0.92, PR-AUC 0.71) finds 68% of churners in the riskiest 10% of users, with well-calibrated probabilities.

📄 **[Business memo with recommendations](reports/memo.md)**

![Dashboard overview](reports/figures/dashboard_overview.png)

## Data

[KKBox Churn Prediction Challenge (WSDM 2018)](https://www.kaggle.com/competitions/kkbox-churn-prediction-challenge): real data from a Taiwanese music-streaming subscription service. Raw data is not included in this repo; see [How to reproduce](#how-to-reproduce).

| Table | Content | Size |
| --- | --- | --- |
| Transactions | Payments, renewals and cancellations, Jan 2015 – Mar 2017 | 22,978,755 rows, 2,426,143 users |
| Members | Demographics and registration channel | 6,769,473 users |
| User logs | Daily listening activity | ~400M rows (full) |
| Labels | Churn outcome for memberships expiring in March 2017 | 970,960 users, 9.0% churn |

## Progress

| Step | Description | Status |
| --- | --- | --- |
| 1 | Load raw data into DuckDB, convert to Parquet | ✅ Done |
| 2 | Profile the data | ✅ Done |
| 3 | Clean the data, with a documented cleaning log | ✅ Done |
| 4 | Build subscription spells (SQL gaps-and-islands) | ✅ Done |
| 5 | Monthly KPIs and cohort retention | ✅ Done |
| 6 | Survival analysis (Kaplan-Meier, Cox) | ✅ Done |
| 7 | Engagement and lifecycle analysis | ✅ Done |
| 8 | Churn prediction model  | ✅ Done |
| 9 | Dashboard | ⬜ Planned |
| 10 | Business recommendations | ⬜ Planned |



## Detailed findings

**The business is driven by monthly renewals.** 87.8% of transactions are 30-day plans and 84.8% are auto-renewals, so every subscriber faces a renewal decision roughly every month.

**Demographics are weak; behaviour is what matters.** Age is invalid for 67% of members and gender missing for 65%. The analysis therefore focuses on subscription behaviour (plan, auto-renewal, trials, engagement) and keeps "Unknown" as its own category instead of dropping users.

**Cleaning removed under 0.05% of transactions.** 3,339 duplicates and 6,462 payments with impossible dates were dropped; trials, free periods, discounts and 0-day plans were kept and flagged. A profiling check disproved the initial hypothesis that 0-day plans are cancellations (98% are not). Full log: [`reports/cleaning_log.csv`](reports/cleaning_log.csv).

**Subscription spells.** Transactions were turned into 3,030,066 continuous subscription periods for 2.4M users (a spell ends when no renewal follows within 30 days of expiry). Median spell length is 128 days; 20% of spells are reactivations; 40% are still active at the data end and treated as censored in the survival analysis.

**Cohort retention.** The first renewal is where most subscribers are lost: typical cohorts drop 20–35 points between month 1 and month 2, then stabilise, with about half still subscribed after a year. Cohorts that look much weaker (June 2015, Sept–Nov 2016) were dominated by free trials (up to 86% free starts, median spell 7–10 days), so retention should be measured separately for trial and paid starters.

![Cohort retention](reports/figures/cohort_retention.png)

**Survival analysis.** Trial and paid starters behave like two different businesses: only about 12% of trial starters are still subscribed after 30 days, compared with about 81% of paid starters after their first renewal. Among paid starters, auto-renewers keep renewing (66% remain after a year vs. 46% of manual renewers), but a Cox model shows that this effect disappears once payment method is controlled (hazard ratio 1.03): auto-renewal largely reflects the payment channel. Subscriptions that start with a 0-day plan behave like trials (about 78% lost at the first renewal).

![Survival: trial vs paid starters](reports/figures/km_starter_type.png)

**Engagement and lifecycle.** Users who churn do not listen less before leaving. In the eight weeks before expiry they are slightly more active than renewers, but their activity declines towards the expiry date while renewers' activity stays flat. Each additional week of active days in the first month is associated with 12% lower churn risk afterwards (HR 0.88). These results are provisional: the listening logs appear incomplete (median of 0 active days per subscribed month, almost no months above about 12 active days).

![Listening before expiry](reports/figures/pre_expiry_trajectories.png)

**Churn prediction model.** A gradient-boosted tree model, using only data from before March 2017 to avoid leakage, reaches ROC-AUC 0.916 and PR-AUC 0.708 (random: 0.09), ahead of logistic regression (0.852 / 0.563). The 10% riskiest users contain 68% of all churners, and predicted probabilities are well calibrated. Predictions are driven by subscription mechanics (expiry timing, recency, auto-renewal, cancellations, payment method); demographics and engagement contribute little.

![Feature importance](reports/figures/feature_importance.png)


## Dashboard

A Power BI overview (`dashboard/kkbox_churn_dashboard.pbix`, PDF in the same folder): subscriber base, monthly churn rate, and new, reactivated and churned subscriptions per month.



## Limitations and open issues

- **Label mismatch:** among users whose membership already runs beyond April 2017, 25% are labelled as churners by KKBox (vs ~0% expected); the model partly learns this quirk.
- **Incomplete listening logs:** subscribed months show a median of 0 active days and almost none above ~12, so engagement results are provisional.
- **Associations, not causes:** recommendations in the memo are framed as experiments to run, not proven effects.
- **Context:** music streaming in Taiwan, 2015–2017; patterns may differ in other markets.


## Approach

```
Raw CSV ──► Parquet + DuckDB ──► Cleaning ──► Subscription spells ──► Cohorts & survival analysis
                                                    │
                          Daily logs ──► Engagement metrics ──► Lifecycle states & early-warning signals
                                                                                   │
                                                              Dashboard + business recommendations
```

**Tools:** SQL (DuckDB), Python (pandas, lifelines, scikit-learn), Jupyter.

## Repository structure

```
├── sql/          01_load.sql, 02_clean.sql, 03_spells.sql, 04_kpis.sql
├── notebooks/    01_eda, 02_clean, 03_spells, 04_kpis_cohorts
├── reports/      cleaning_log.csv, figures (coming)
├── dashboard/    (coming)
└── requirements.txt
```