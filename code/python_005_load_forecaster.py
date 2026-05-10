"""Short-term (next 24h) load forecast per substation using Prophet."""
import os
import pandas as pd
from prophet import Prophet
import teradatasql

def load_history(substation: str) -> pd.DataFrame:
    with teradatasql.connect(host=os.environ["TD_HOST"],
                             user=os.environ["TD_USER"],
                             password=os.environ["TD_PWD"]) as cn:
        df = pd.read_sql("""
            SELECT bucket_hr AS ds, kw_hr AS y
            FROM   substation_hourly_kw
            WHERE  substation_code=?
              AND  bucket_hr >= CURRENT_TIMESTAMP - INTERVAL '90' DAY
            ORDER BY bucket_hr""", cn, params=(substation,))
    df["ds"] = pd.to_datetime(df["ds"])
    return df

def forecast(substation: str) -> pd.DataFrame:
    hist = load_history(substation)
    m = Prophet(weekly_seasonality=True, daily_seasonality=True,
                changepoint_prior_scale=0.5)
    m.add_country_holidays(country_name="US")
    m.fit(hist)
    future = m.make_future_dataframe(periods=24, freq="H", include_history=False)
    fc = m.predict(future)[["ds", "yhat", "yhat_lower", "yhat_upper"]]
    fc.insert(0, "substation_code", substation)
    return fc

def write_back(fc: pd.DataFrame):
    rows = list(fc.itertuples(index=False, name=None))
    with teradatasql.connect(host=os.environ["TD_HOST"],
                             user=os.environ["TD_USER"],
                             password=os.environ["TD_PWD"]) as cn, cn.cursor() as cur:
        cur.execute("DELETE FROM forecast_load WHERE forecast_dt = CURRENT_DATE")
        cur.executemany(
            "INSERT INTO forecast_load(substation_code, forecast_ts, kw_hat, "
            "kw_low, kw_high) VALUES (?,?,?,?,?)", rows)

if __name__ == "__main__":
    for sub in ["SS001","SS002","SS003","SS004"]:
        write_back(forecast(sub))
