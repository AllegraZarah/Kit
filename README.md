# Which readers pay? Creator revenue and sales signals in dbt

A small dbt project that answers two questions for a creator platform:

1. **For creators:** which sign-up sources bring readers who buy, and which engaged readers haven't bought yet?
2. **For Sales:** which creators are growing fast enough to be worth a call this week, and do those leads convert better?

All data here is made up by `scripts/generate_sample_data.py`. It is shaped like a creator platform's product data and HubSpot, but nothing comes from Kit or any real creator. Some patterns are planted so the models have something to show. The numbers show what the models would surface, not findings.

## Run it

Needs Python 3.10+.

```bash
pip install dbt-duckdb
python scripts/generate_sample_data.py      # writes data/raw/*.csv (same data every run)
dbt seed
python scripts/replay_snapshots.py          # rebuilds deal history, a few minutes
dbt build
```

Everything runs in one DuckDB file under `target/`, so there is no database to set up. The SQL is plain enough to move to Redshift or Postgres with small changes.

## Models

| Model | Grain | Answers |
| --- | --- | --- |
| `dim_subscribers` | subscriber | where they joined, what they bought, what they clicked |
| `fct_purchases` | purchase | revenue, net of refunds |
| `creator_revenue_by_source` | creator, source, window | revenue per subscriber and buyer rate by source |
| `creator_network_partner_revenue` | creator, partner | which partners send readers who buy |
| `creator_followup_list` | subscriber | engaged readers who haven't bought, with a next step |
| `creator_weekly_signals` | creator, week | four expansion signals and a flag |
| `sales_call_list` | creator | flagged creators with no open deal |
| `fct_deals` | deal | current state, cycle length, flagged at creation |
| `fct_deal_stage_history` | deal, stage period | time in each stage, from the snapshot |
| `sales_pipeline_conversion` | segment, stage | stage-to-stage conversion, flagged against not flagged |
| `sales_pipeline_summary` | segment | win rate, deal size, cycle length, pipeline velocity |

## Decisions and tradeoffs

- **Revenue is net of refunds**, and credited to the source a subscriber first joined through. Some subscribers join again through another form (about one in eleven in the sample); `dim_subscribers` keeps that last source too, so the two can be compared.
- **Windows:** all time, last 30, 90 and 365 days. Revenue per subscriber in a window is revenue earned in the window divided by subscribers from that source who were on the list during it.
- **Deal history comes from a snapshot.** HubSpot overwrites a deal's stage and owner, so a daily copy only shows today. The snapshot uses the timestamp strategy on `hs_lastmodifieddate`, so each version is dated when the change happened. The cost is extra versions for edits we don't model; `int_deal_stage_periods` collapses them into stage periods.
- **History starts when the snapshot starts.** Deals created before then are marked `has_full_history = false` and left out of conversion and velocity, rather than counted with missing stages.
- **The sales flag is a placeholder.** Four signals, flagged at two or more: list growth of 20% in 90 days, product revenue up on the prior 90 days, within 10% of the next plan tier, three or more products sold. The real thresholds are for Sales and RevOps to agree. `sales_pipeline_conversion` is there to test whether the flag earns its place.
- **Metric definitions are written for AI tools as well as people** (`models/marts/_semantic.yml`), so a question like "revenue per subscriber by source" has one documented answer.

## Tests

Keys and relationships on every mart, accepted values, and custom tests written as macros: non-negative amounts, grain checks, a reconciliation of net revenue back to raw purchases and refunds, no overlapping stage periods, and the open stage in history matching the current stage in HubSpot.
