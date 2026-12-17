# Subscriber churn at KKBox: findings and recommendations

*Analysis of 23 million transactions from 2.4 million subscribers, February 2015 – March 2017. Full analysis: notebooks 01–07; figures used in this memo: notebook 09.*

## Summary

Most paying subscribers are lost at their **first renewal**, and most users acquired through **free trials never convert**. Once subscribers pass their first months, about half stay for over a year. A churn model built on subscription data identifies **two-thirds of next month's churners within the riskiest 10% of users**, which makes targeted retention practical. The recommended next step is to test a first-renewal intervention and a risk-based retention campaign in controlled experiments.

## Key findings

1. **The first renewal is the critical moment.** Typical monthly cohorts lose 20–35 percentage points between month 1 and month 2. After about six months, losses slow to about one point per month, and roughly half of a cohort is still subscribed after a year.
2. **Trial users rarely convert.** Only about 12% of trial starters are still subscribed after 30 days, against about 81% of paid starters after their first renewal. Trial-heavy campaigns (June 2015, September–November 2016, up to 86% free starts) explain the largest churn spikes (up to 29% in a month).
3. **Payment channel matters more than auto-renewal itself.** Auto-renewers keep renewing (66% after a year vs 46% for manual renewers), but once payment method is controlled, auto-renewal has no independent effect (hazard ratio 1.03). Predicted churn risk ranges from 2% to 86% across payment methods.
4. **Engagement is a weaker signal than expected.** Churners do not listen less overall, but their activity declines during the final month before expiry. These results are provisional because the listening logs appear incomplete.
5. **Churn is predictable.** A gradient-boosting model using only pre-expiry data reaches ROC-AUC 0.92 and PR-AUC 0.71 (random: 0.09). The riskiest 10% of users contain 68% of all churners, and predicted probabilities match observed rates closely.

## Recommendations

**1. Protect the first renewal of new paid subscribers.**
- *Target:* paid monthly subscribers in their first month (about 47,500 new paid starters per month).
- *Action:* onboarding in the first 30 days and a reminder before the first renewal; test offering a switch to a recurring payment method.
- *Impact (assumption):* about 18% are lost at the first renewal (≈ 8,550 per month). Reducing this by a tenth would keep about 850 extra subscribers per month, worth about NT$ 127,000 in monthly revenue at the standard price of NT$ 149, growing as retained users keep renewing.
- *Test:* randomised A/B test on new paid starters; primary metric: renewal at day 30.

**2. Score subscribers monthly and target the riskiest decile.**
- *Target:* the 10% of subscribers with the highest predicted churn risk before their expiry date.
- *Action:* retention offer or personalised outreach, prioritising users who just switched off auto-renewal or pay through high-risk channels.
- *Impact (assumption):* in March 2017, the top decile (about 97,000 users) contained about 59,000 churners. If a campaign kept 5% of them, about 3,000 subscribers per month would be retained, worth about NT$ 442,000 per month at NT$ 149, before campaign costs.
- *Test:* hold out a random control group within the top decile, so the effect of the campaign is measured, not assumed from the model.

**3. Redesign trial campaigns around conversion, not sign-ups.**
- *Target:* future free-trial campaigns.
- *Action:* report trial-to-paid conversion as the main campaign metric; test shorter trials, a paid first month at a discount, or requiring a payment method at sign-up.
- *Impact (assumption):* the November 2016 campaign brought in about 118,000 free-trial users. Raising conversion by 2 percentage points would add about 2,400 paying subscribers from a single campaign.
- *Test:* compare trial designs across randomly assigned sign-up groups.

## Limitations

- The data covers music streaming in Taiwan, 2015–2017; patterns may differ in other markets and products.
- All findings are associations; only the proposed experiments can show what actually reduces churn.
- KKBox's churn labels partly disagree with the subscription-period definition used here (25% of users covered beyond April 2017 are labelled as churners), and the model partly learns this quirk.
- The listening logs appear incomplete, so the value of engagement data is probably underestimated.
- Impact estimates are rough, based on stated assumptions, and ignore campaign costs.

