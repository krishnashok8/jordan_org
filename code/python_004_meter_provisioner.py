"""Provision a new smart meter — register with HES, write to MDMS, link to premise."""
import os, uuid, logging
import httpx
import teradatasql

LOG = logging.getLogger(__name__)

def register_with_hes(serial_no: str, model: str) -> str:
    with httpx.Client(timeout=20.0) as c:
        r = c.post(f"{os.environ['HES_URL']}/v1/meters",
                   json={"serial": serial_no, "model": model,
                         "tenant": os.environ["TENANT"]},
                   headers={"X-Api-Key": os.environ["HES_KEY"]})
        r.raise_for_status()
        return r.json()["device_id"]

def provision(serial_no: str, model: str, premise_id: int) -> dict:
    device_id = register_with_hes(serial_no, model)
    meter_id  = f"M-{uuid.uuid4().hex[:10]}"
    with teradatasql.connect(host=os.environ["TD_HOST"],
                             user=os.environ["TD_USER"],
                             password=os.environ["TD_PWD"]) as cn, cn.cursor() as cur:
        cur.execute(
            "INSERT INTO meter (meter_id, serial_no, model, hes_device_id, premise_id, is_active) "
            "VALUES (?,?,?,?,?,1)",
            (meter_id, serial_no, model, device_id, premise_id))
        cur.execute("CALL outage_calc.refresh_feeder_map(?)", (premise_id,))
    LOG.info("Provisioned meter %s (HES device %s)", meter_id, device_id)
    return {"meter_id": meter_id, "device_id": device_id}
