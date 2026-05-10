"""Route HES meter events to downstream Kafka topics by event type."""
import json
import os
from confluent_kafka import Consumer, Producer

EVENT_ROUTES = {
    "TAMPER":       "alerts.tamper",
    "LAST_GASP":    "ami.last_gasp",
    "FIRST_BREATH": "ami.first_breath",
    "OUT_OF_LIMIT": "alerts.qos",
    "DR_ACK":       "dr.ack",
}

def main():
    consumer = Consumer({
        "bootstrap.servers": os.environ["KAFKA_BOOTSTRAP"],
        "group.id":          "meter-event-router",
        "auto.offset.reset": "latest",
        "enable.auto.commit": False,
    })
    consumer.subscribe(["hes.meter_events"])
    producer = Producer({"bootstrap.servers": os.environ["KAFKA_BOOTSTRAP"]})

    while True:
        msg = consumer.poll(2.0)
        if msg is None or msg.error(): continue
        ev = json.loads(msg.value())
        topic = EVENT_ROUTES.get(ev.get("event_type"), "hes.meter_events.unrouted")
        producer.produce(topic, key=ev["meter_id"], value=msg.value())
        producer.poll(0)
        consumer.commit(msg, asynchronous=True)

if __name__ == "__main__":
    main()
