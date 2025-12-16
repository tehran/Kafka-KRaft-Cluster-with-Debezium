# Kafka KRaft Cluster with Debezium

This setup provides a 3-broker Kafka cluster running in KRaft mode (no Zookeeper) with Kafka Connect and Debezium connectors.

## Architecture

- **3 Kafka Brokers** in KRaft mode (ports: 19092, 19093, 19094)
- **Kafka Connect** with Debezium connectors (port: 8083)
- **Kafka UI** for cluster management (port: 8080)

## Deployed Components

### Kafka Brokers
- `kafka-1`: External port 19092
- `kafka-2`: External port 19093
- `kafka-3`: External port 19094

### Kafka Connect
- REST API: http://172.16.20.250:8083
- Pre-installed Debezium connectors:
  - MySQL
  - PostgreSQL
  - MongoDB
  - SQL Server

### Kafka UI
- Web Interface: http://172.16.20.250:8080

## Deployment

### Prerequisites
- Local machine needs `sshpass` installed:
  ```bash
  # macOS
  brew install hudochenkov/sshpass/sshpass

  # Ubuntu/Debian
  sudo apt-get install sshpass
  ```

### Deploy to VM
```bash
chmod +x deploy-kafka.sh
./deploy-kafka.sh
```

## Management Commands

### On the VM

```bash
# SSH into the VM
ssh root@172.16.20.250

# Navigate to cluster directory
cd /opt/kafka-cluster

# View all container status
docker-compose ps

# View logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f kafka-1
docker-compose logs -f kafka-connect

# Stop the cluster
docker-compose stop

# Start the cluster
docker-compose start

# Restart the cluster
docker-compose restart

# Remove the cluster
docker-compose down

# Remove cluster with volumes (data will be lost)
docker-compose down -v
```

### Kafka Operations

```bash
# Enter kafka-1 container
docker exec -it kafka-1 bash

# List topics
kafka-topics --bootstrap-server localhost:9092 --list

# Create a topic
kafka-topics --bootstrap-server localhost:9092 --create --topic test-topic --partitions 3 --replication-factor 3

# Describe a topic
kafka-topics --bootstrap-server localhost:9092 --describe --topic test-topic

# Produce messages
kafka-console-producer --bootstrap-server localhost:9092 --topic test-topic

# Consume messages
kafka-console-consumer --bootstrap-server localhost:9092 --topic test-topic --from-beginning

# List consumer groups
kafka-consumer-groups --bootstrap-server localhost:9092 --list

# Describe cluster
kafka-metadata --bootstrap-server localhost:9092 --describe
```

## Kafka Connect & Debezium

### Check Kafka Connect Status
```bash
curl http://172.16.20.250:8083/
curl http://172.16.20.250:8083/connector-plugins
```

### List Installed Connectors
```bash
curl http://172.16.20.250:8083/connector-plugins | jq
```

### Example: Create MySQL Debezium Connector
```bash
curl -X POST http://172.16.20.250:8083/connectors \
  -H "Content-Type: application/json" \
  -d '{
    "name": "mysql-connector",
    "config": {
      "connector.class": "io.debezium.connector.mysql.MySqlConnector",
      "tasks.max": "1",
      "database.hostname": "mysql-host",
      "database.port": "3306",
      "database.user": "debezium",
      "database.password": "dbz",
      "database.server.id": "184054",
      "topic.prefix": "mysql",
      "database.include.list": "inventory",
      "schema.history.internal.kafka.bootstrap.servers": "kafka-1:29092,kafka-2:29092,kafka-3:29092",
      "schema.history.internal.kafka.topic": "schema-changes.inventory"
    }
  }'
```

### List Active Connectors
```bash
curl http://172.16.20.250:8083/connectors
```

### Check Connector Status
```bash
curl http://172.16.20.250:8083/connectors/mysql-connector/status
```

### Delete a Connector
```bash
curl -X DELETE http://172.16.20.250:8083/connectors/mysql-connector
```

## Connection Details

### From External Applications
```properties
bootstrap.servers=172.16.20.250:19092,172.16.20.250:19093,172.16.20.250:19094
```

### From Docker Containers on Same Network
```properties
bootstrap.servers=kafka-1:29092,kafka-2:29092,kafka-3:29092
```

## Monitoring

### Kafka UI
Access the web interface at: http://172.16.20.250:8080

Features:
- View brokers, topics, and consumer groups
- Monitor cluster health
- Manage Kafka Connect connectors
- View messages

## Troubleshooting

### Check if all containers are running
```bash
docker-compose ps
```

### View container logs
```bash
docker-compose logs kafka-1
docker-compose logs kafka-connect
```

### Restart a specific service
```bash
docker-compose restart kafka-1
docker-compose restart kafka-connect
```

### Check Kafka broker connectivity
```bash
docker exec kafka-1 kafka-broker-api-versions --bootstrap-server localhost:9092
```

### Test external connectivity
From your local machine:
```bash
# Install kafkacat/kcat
brew install kcat  # macOS
# or
apt-get install kafkacat  # Ubuntu/Debian

# List metadata
kcat -b 172.16.20.250:19092 -L
```

## Security Notes

- This setup uses PLAINTEXT protocol (no encryption)
- No authentication is configured
- Suitable for development/testing environments
- For production, enable SSL/TLS and SASL authentication

## Data Persistence

Data is persisted in Docker volumes:
- `kafka-1-data`
- `kafka-2-data`
- `kafka-3-data`
- `kafka-connect-data`

To backup data, backup these volumes or the data from the VM.
