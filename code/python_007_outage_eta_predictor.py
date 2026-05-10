"""Predict ETA for an open outage ticket from historical resolution times."""
import os
import joblib
import numpy as np
import pandas as pd
import teradatasql

MODEL_PATH = os.environ.get("MODEL_PATH", "/models/outage_eta.pkl")

def load_features(ticket_id: int) -> pd.DataFrame:
    with teradatasql.connect(host=os.environ["TD_HOST"],
                             user=os.environ["TD_USER"],
                             password=os.environ["TD_PWD"]) as cn:
        return pd.read_sql("""
            SELECT  o.feeder_code,
                    o.meter_count,
                    o.weather_severity,
                    EXTRACT(HOUR FROM o.opened_ts) AS hr,
                    f.is_urban,
                    f.feeder_age_yrs,
                    f.last_inspect_yrs
            FROM    outage_ticket o
            JOIN    feeder f ON f.feeder_code = o.feeder_code
            WHERE   o.ticket_id = ?""", cn, params=(ticket_id,))

def predict_eta(ticket_id: int) -> float:
    feats = load_features(ticket_id)
    if feats.empty: raise ValueError("ticket not found")
    model = joblib.load(MODEL_PATH)
    return float(model.predict(feats.drop(columns=["feeder_code"]))[0])

def main(ticket_id: int):
    eta_min = predict_eta(ticket_id)
    print(f"Ticket {ticket_id} predicted ETA: {eta_min:.0f} min")

if __name__ == "__main__":
    import sys; main(int(sys.argv[1]))
