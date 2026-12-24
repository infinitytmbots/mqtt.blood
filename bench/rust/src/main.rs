//! The rumqttc side of the benchmark: the same workloads as ../blood/main.blood.
use rumqttc::v5::mqttbytes::{v5::Packet, QoS};
use rumqttc::v5::{AsyncClient, Event, EventLoop, MqttOptions};
use std::time::{Duration, Instant};
use tokio::sync::mpsc::{unbounded_channel, UnboundedReceiver};

/// What the event loop reports: a finished publish or subscribe, or a message.
enum Seen {
    Done,
    Message,
}

fn connect(id: &str) -> (AsyncClient, UnboundedReceiver<Seen>) {
    let url = std::env::var("MQTT_BENCH_URL").unwrap();
    let (host, port) = url.trim_start_matches("mqtt://").split_once(':').unwrap();
    let mut options = MqttOptions::new(id, host, port.parse().unwrap());
    options.set_keep_alive(Duration::from_secs(60));
    options.set_receive_maximum(Some(1000));
    options.set_outgoing_inflight_upper_limit(1000);
    let (client, mut events): (AsyncClient, EventLoop) = AsyncClient::new(options, 1000);
    let (seen, reader) = unbounded_channel();
    tokio::spawn(async move {
        loop {
            let what = match events.poll().await {
                Ok(Event::Incoming(Packet::PubAck(_) | Packet::PubComp(_) | Packet::SubAck(_))) => Seen::Done,
                Ok(Event::Incoming(Packet::Publish(_))) => Seen::Message,
                Ok(_) => continue,
                Err(_) => return,
            };
            if seen.send(what).is_err() {
                return;
            }
        }
    });
    (client, reader)
}

async fn wait(reader: &mut UnboundedReceiver<Seen>, count: usize) {
    for _ in 0..count {
        reader.recv().await.unwrap();
    }
}

async fn publish_all(client: &AsyncClient, reader: &mut UnboundedReceiver<Seen>, topic: &str, count: usize, qos: QoS) {
    let sender = async {
        for _ in 0..count {
            client.publish(topic, qos, false, vec![b'x'; 100]).await.unwrap();
        }
        client.publish("bench/end", QoS::AtLeastOnce, false, "x").await.unwrap();
    };
    let answers = if qos == QoS::AtMostOnce { 1 } else { count + 1 };
    tokio::join!(sender, wait(reader, answers));
}

fn report(name: &str, count: usize, took: Duration) {
    println!("{{\"client\":\"rumqttc\",\"workload\":\"{name}\",\"per_second\":{}}}", (count as f64 / took.as_secs_f64()) as u64);
}

#[tokio::main]
async fn main() {
    let (client, mut reader) = connect("bench-rust-a");
    for (name, count, qos) in [("publish QoS 0", 200_000, QoS::AtMostOnce), ("publish QoS 1", 100_000, QoS::AtLeastOnce), ("publish QoS 2", 50_000, QoS::ExactlyOnce)] {
        let started = Instant::now();
        publish_all(&client, &mut reader, "bench/none", count, qos).await;
        report(name, count, started.elapsed());
    }
    let (source, mut source_reader) = connect("bench-rust-b");
    client.subscribe("bench/in", QoS::AtLeastOnce).await.unwrap();
    wait(&mut reader, 1).await;
    let count = 100_000;
    let started = Instant::now();
    tokio::join!(publish_all(&source, &mut source_reader, "bench/in", count, QoS::AtLeastOnce), wait(&mut reader, count));
    report("receive QoS 1", count, started.elapsed());
    let mut times = Vec::new();
    for _ in 0..5_000 {
        let at = Instant::now();
        client.publish("bench/none", QoS::AtLeastOnce, false, "x").await.unwrap();
        wait(&mut reader, 1).await;
        times.push(at.elapsed().as_micros());
    }
    times.sort();
    println!("{{\"client\":\"rumqttc\",\"workload\":\"latency QoS 1\",\"p50_us\":{},\"p99_us\":{}}}", times[2_500], times[4_950]);
}
