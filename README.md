# Auto Claims Analysis: Where Should a Fraud Team Look First?

**Tools:** Python (pandas, scikit-learn, matplotlib), SQL (DuckDB), Jupyter

## The question

I work in personal lines insurance, and one thing I know from the inside is that a special investigations unit (SIU) can never review every claim. So the useful question is not "can a model detect fraud?" It is:

> If the fraud team can only review a slice of incoming auto claims, which ones should go to the top of the pile, and how much fraud would that catch?

## The data

A public auto insurance claims file with 1,000 claims and 39 columns: policy details, incident details, payout amounts, and whether the claim was flagged as fraud. It covers incidents from January through March 2015 in Ohio, Indiana, and Illinois.

This is a widely used teaching dataset, not a real carrier's book. I treated it like a real file anyway, which meant checking everything before believing anything.

## What was messy, and what I did about it

| Problem | What I found | Decision |
|---|---|---|
| `?` used instead of blanks | 881 cells across 3 columns | Converted to real missing values, then handled each column separately |
| Missing collision type | Blank for **every** parked car and theft claim | Not an error. No collision happened. Labeled it "No Collision" instead of filling with the most common value |
| Missing property damage and police report flags | About 35% of rows | Kept "UNKNOWN" as its own category, because not knowing is itself information an adjuster would notice |
| "None" for authorities contacted | Read as missing by pandas | Restored to "None" |
| Negative umbrella limit | One policy at negative $1,000,000 | Treated as a sign error and corrected |
| Capital loss stored as negatives | Every row | Converted to positive amounts |
| Hyphens in column names | `capital-gains`, `capital-loss` | Renamed so they work in SQL |

I also checked that injury, property, and vehicle payouts add up to the total claim amount. They do on every row, which gave me confidence in the money columns.

## What I found

**1. Damage level is the strongest signal by far.**

![Fraud rate by severity](images/fraud_by_severity.png)

Major Damage claims were flagged as fraud 60.5% of the time, compared with 10.7% for Minor Damage and 12.9% for Total Loss. That pattern makes sense from an insurance point of view: a "major" claim is big enough to be worth padding, but not so clear cut as a total loss.

**2. Collisions hold both the money and the fraud.** Single and multi vehicle collisions have a median claim around $62,000 and fraud rates near 28%. Parked car and theft claims sit around $5,500 with fraud rates under 10%. For a busy SIU, those small claims are low priority.

**3. One pattern I chose not to trust.** Claims from people whose hobby was listed as chess or cross-fit were flagged at 83% and 74%. With only 35 to 46 claims in each group, that looks like an artifact of how the dataset was built, not real behavior. Targeting claims by hobby would also be very hard to defend to a regulator. I left personal traits (hobbies, sex, education, occupation) out of the model on purpose.

**4. A simple score lets the team work smarter.**

![Capture curve](images/capture_curve.png)

I built a logistic regression using only facts about the claim itself. I picked this model because an SIU manager can see exactly why a claim scored high. On 300 claims the model never saw during training:

| If the team reviews... | ...they catch this share of fraud |
|---|---|
| Top 10% of claims | 28% |
| Top 20% of claims | 53% |
| Top 30% of claims | 70% |

Reviewing at random, the top 30% would only catch about 30%. The score more than doubles what the same team could find with the same hours.

![Model weights](images/model_weights.png)

How to read this chart: every severity level is compared against Major Damage, so the big blue bars mean "much less suspicious than Major Damage." Unknown or confirmed property damage and rear collisions push the score up.

## Recommendations

1. Route Major Damage collision claims to a quick SIU screen before payment.
2. Fast track parked car and theft claims under about $10,000. They are low risk and low dollar.
3. Treat a missing police report or unknown property damage as a reason to ask one more question, not as proof of anything.
4. Keep personal characteristics out of any fraud score. They create fairness and regulatory risk without adding defensible value.

## Limitations

* Only 1,000 claims and three months of incidents, so the test set is small (300 claims, 74 of them fraud). The numbers above would move with new data.
* "Fraud reported" is a flag, not a conviction. Some flagged claims were probably legitimate.
* This is a teaching dataset. Before trusting any of this on a real book, I would rerun it on actual carrier data and check it against SIU outcomes.

## Repo contents

```
claims_analysis.ipynb          full walkthrough with code and output
sql/claims_queries.sql         profiling queries (DuckDB, portable to other SQL)
data/insurance_claims_raw.csv  original file
data/insurance_claims_clean.csv cleaned file
images/                        charts used above
```

## How to run

```
pip install pandas numpy duckdb scikit-learn matplotlib jupyter
jupyter notebook claims_analysis.ipynb
```

## About me

I'm Kimberly Dugger, a licensed P&C and personal lines insurance professional finishing a B.S. in Information Technology (Data Analytics minor) at Southern New Hampshire University. I build projects at the intersection of insurance and data. [LinkedIn](https://www.linkedin.com/in/kimberlydugger)
