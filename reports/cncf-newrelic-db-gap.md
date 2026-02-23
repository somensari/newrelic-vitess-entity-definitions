# CNCF Database Landscape vs New Relic Entity Definitions — Gap Analysis

**Generated:** 2026-02-23  
**Source data:**
- CNCF Landscape: `https://raw.githubusercontent.com/cncf/landscape/master/landscape.yml`  
- New Relic Entity Definitions: `https://github.com/newrelic/entity-definitions` (tree as of 2026-02-23)
- New Relic Quickstarts: `https://github.com/newrelic/newrelic-quickstarts`

---

## Summary

| Category | Count |
|---|---|
| Total CNCF Database projects | **81** |
| Covered by dedicated NR entity definition | **12** |
| Partially covered (quickstart/integration, no entity synthesis) | **9** |
| Missing (no NR entity definition or quickstart) | **60** |

> **Scope:** This analysis focuses on the `App Definition and Development > Database` subcategory of the CNCF Landscape. Streaming/Messaging, Cloud Native Storage, and Vector DB (CNAI) items are noted separately where relevant.

---

## 1. Full List of CNCF Database Projects

All items from `App Definition and Development > Database` in the CNCF Landscape:

| # | Name | CNCF Maturity | Category |
|---|------|--------------|----------|
| 1 | Apache CarbonData | – | Database |
| 2 | Apache Hadoop | – | Database |
| 3 | Apache Ignite | – | Database |
| 4 | ArangoDB | – | Database |
| 5 | BigchainDB | – | Database |
| 6 | Cassandra | – | Database |
| 7 | ClickHouse | – | Database |
| 8 | CloudNativePG | Sandbox | Database |
| 9 | CockroachDB | – | Database |
| 10 | Couchbase | – | Database |
| 11 | Crate.io (CrateDB) | – | Database |
| 12 | Crunchy Postgres Operator | – | Database |
| 13 | XTDB | – | Database |
| 14 | Databend | – | Database |
| 15 | Dgraph | – | Database |
| 16 | Doris (Apache Doris) | – | Database |
| 17 | DragonflyDB | – | Database |
| 18 | Druid (Apache Druid) | – | Database |
| 19 | EDB (EnterpriseDB) | – | Database |
| 20 | Epsilla | – | Database |
| 21 | FoundationDB | – | Database |
| 22 | GraphScope | – | Database |
| 23 | GreptimeDB | – | Database |
| 24 | Hazelcast IMDG | – | Database |
| 25 | IBM Db2 | – | Database |
| 26 | iguazio | – | Database |
| 27 | Infinispan | – | Database |
| 28 | InterSystems IRIS Data Platform | – | Database |
| 29 | KubeBlocks by ApeCloud | – | Database |
| 30 | KubeDB by AppsCode | – | Database |
| 31 | MariaDB | – | Database |
| 32 | Microsoft SQL Server | – | Database |
| 33 | MogDB | – | Database |
| 34 | MongoDB | – | Database |
| 35 | MySQL | – | Database |
| 36 | NebulaGraph | – | Database |
| 37 | Neo4j | – | Database |
| 38 | NuoDB | – | Database |
| 39 | OceanBase | – | Database |
| 40 | OpenEverest | – | Database |
| 41 | openGauss | – | Database |
| 42 | openGemini | Sandbox | Database |
| 43 | Oracle Database | – | Database |
| 44 | OrientDB | – | Database |
| 45 | PanWeiDB | – | Database |
| 46 | Percona Server for MySQL | – | Database |
| 47 | PostgreSQL | – | Database |
| 48 | Presto | – | Database |
| 49 | Qdrant | – | Database |
| 50 | Qubole | – | Database |
| 51 | Redis | – | Database |
| 52 | RethinkDB | – | Database |
| 53 | SAP HANA | – | Database |
| 54 | ScalarDB | – | Database |
| 55 | SchemaHero | Sandbox | Database |
| 56 | Scylla | – | Database |
| 57 | Seata | – | Database |
| 58 | ShardingSphere | – | Database |
| 59 | SingleStore | – | Database |
| 60 | Snowflake | – | Database |
| 61 | Software AG | – | Database |
| 62 | SpiceDB | – | Database |
| 63 | StarRocks | – | Database |
| 64 | Stolon | – | Database |
| 65 | Supabase | – | Database |
| 66 | Tarantool | – | Database |
| 67 | TDengine | – | Database |
| 68 | TiDB | – | Database |
| 69 | TiKV | **Graduated** | Database |
| 70 | Timescale (TimescaleDB) | – | Database |
| 71 | Uqbar | – | Database |
| 72 | Vald | – | Database |
| 73 | Valkey | – | Database |
| 74 | Vertica | – | Database |
| 75 | Vitess | **Graduated** | Database |
| 76 | VoltDB | – | Database |
| 77 | Weaviate | – | Database |
| 78 | YDB | – | Database |
| 79 | Yellowbrick | – | Database |
| 80 | YugabyteDB | – | Database |
| 81 | PolarDB | – | Database |

---

## 2. Already Covered by New Relic — Dedicated Entity Synthesis Definitions

These 12 databases have one or more dedicated entity types in the [newrelic/entity-definitions](https://github.com/newrelic/entity-definitions) repo, meaning they get full entity synthesis (appear as first-class entities in the NR platform UI).

| CNCF DB | NR Entity Type(s) | Link(s) | Notes |
|---------|------------------|---------|-------|
| **Cassandra** | `infra-cassandranode`, `ext-pixie_cassandra`, `infra-awskeyspaces` | [cassandranode](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-cassandranode) · [pixie_cassandra](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-pixie_cassandra) | On-host OHI + Pixie auto-telemetry + AWS Keyspaces |
| **Couchbase** | `infra-couchbasecluster`, `infra-couchbasenode`, `infra-couchbasebucket`, `infra-couchbasequeryengine` | [couchbasecluster](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-couchbasecluster) | Comprehensive on-host integration |
| **Druid (Apache Druid)** | `ext-apache_druid` | [apache_druid](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-apache_druid) | Dedicated entity via OTel/Prometheus |
| **IBM Db2** | `ext-db2` | [db2](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-db2) | Dedicated Db2 entity type |
| **Microsoft SQL Server** | `infra-mssqlinstance`, `ext-sap_mssql` | [mssqlinstance](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-mssqlinstance) | On-host OHI; also SAP-context entity |
| **MongoDB** | `infra-mongodb_instance`, `infra-mongodb_database`, `infra-mongodb_collection` | [mongodb_instance](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-mongodb_instance) | Full on-host integration |
| **MySQL** | `infra-mysqlnode`, `ext-pixie_mysql` | [mysqlnode](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-mysqlnode) · [pixie_mysql](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-pixie_mysql) | On-host OHI + Pixie; also covered via AWS RDS |
| **Oracle Database** | `infra-oracledbinstance`, `ext-aix_oracle`, `ext-sap_oracle` | [oracledbinstance](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-oracledbinstance) | On-host OHI + AIX and SAP variants |
| **PostgreSQL** | `infra-postgresqlinstance`, `ext-pixie_postgres`, `infra-azurepostgresqlserver`, `infra-azurepostgresqlflexibleserver`, `infra-gcpcloudsql`, `infra-ocipostgresqldatabase` | [postgresqlinstance](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-postgresqlinstance) · [pixie_postgres](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-pixie_postgres) | On-host OHI + Pixie + all major cloud variants |
| **Redis** | `infra-redisinstance`, `ext-redis`, `ext-pixie_redis`, `infra-awselasticacherediscluster`, `infra-gcpredisinstance`, `infra-azurerediscache` | [redisinstance](https://github.com/newrelic/entity-definitions/tree/main/entity-types/infra-redisinstance) · [ext-redis](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-redis) | Most comprehensive coverage across all cloud providers |
| **SAP HANA** | `ext-sap_hana`, `ext-sap_maxdb` | [sap_hana](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-sap_hana) | Via NR SAP integration |
| **Snowflake** | `ext-snowflake` | [snowflake](https://github.com/newrelic/entity-definitions/tree/main/entity-types/ext-snowflake) | Dedicated entity via telemetry events |

---

## 3. Missing / Gaps — No New Relic Entity Definition

These **60 databases** have **NO dedicated entity synthesis definition** in the `newrelic/entity-definitions` repo AND no known NR quickstart/integration:

| # | Name | CNCF Maturity | Gap Severity |
|---|------|--------------|-------------|
| 1 | Apache CarbonData | – | Low (niche; Hadoop ecosystem) |
| 2 | Apache Hadoop | – | Medium (widely-used big data platform) |
| 3 | Apache Ignite | – | Medium (in-memory compute platform) |
| 4 | ArangoDB | – | Medium (multi-model graph/document DB) |
| 5 | BigchainDB | – | Low (blockchain DB, niche) |
| 6 | CloudNativePG | Sandbox | High (Postgres operator gaining fast adoption) |
| 7 | Crate.io (CrateDB) | – | Medium (IoT/time-series SQL DB) |
| 8 | Crunchy Postgres Operator | – | Medium (production Postgres operator) |
| 9 | XTDB | – | Low (bitemporal DB, niche) |
| 10 | Databend | – | Medium (cloud-native data warehouse) |
| 11 | Dgraph | – | Medium (distributed graph DB) |
| 12 | Doris (Apache Doris) | – | Medium (MPP analytical DB) |
| 13 | DragonflyDB | – | High (Redis-compatible, growing fast) |
| 14 | EDB (EnterpriseDB) | – | Medium (enterprise PostgreSQL) |
| 15 | Epsilla | – | Low (early-stage vector DB) |
| 16 | FoundationDB | – | Medium (distributed KV store, Apple-backed) |
| 17 | GraphScope | – | Low (graph computing framework) |
| 18 | GreptimeDB | – | Medium (cloud-native time-series DB) |
| 19 | Hazelcast IMDG | – | **High** (widely-used in-memory data grid) |
| 20 | iguazio | – | Low (ML data platform) |
| 21 | Infinispan | – | Medium (distributed cache/data store) |
| 22 | InterSystems IRIS | – | Medium (multi-model DB) |
| 23 | KubeBlocks by ApeCloud | – | Medium (K8s database operator) |
| 24 | KubeDB by AppsCode | – | Medium (K8s database operator) |
| 25 | MogDB | – | Low (China-specific Postgres fork) |
| 26 | NebulaGraph | – | Medium (distributed graph DB) |
| 27 | Neo4j | – | **High** (most popular graph database) |
| 28 | NuoDB | – | Low (distributed SQL DB) |
| 29 | OceanBase | – | Medium (distributed relational DB) |
| 30 | OpenEverest | – | Low (new/niche) |
| 31 | openGauss | – | Low (Huawei Postgres fork) |
| 32 | openGemini | Sandbox | Low (distributed time-series DB) |
| 33 | OrientDB | – | Low (multi-model graph DB, declining) |
| 34 | PanWeiDB | – | Low (niche) |
| 35 | PolarDB | – | Medium (Alibaba Cloud DB) |
| 36 | Presto | – | **High** (widely-used distributed SQL query engine) |
| 37 | Qubole | – | Low (cloud data platform) |
| 38 | RethinkDB | – | Low (document DB, declining) |
| 39 | ScalarDB | – | Low (universal transaction manager) |
| 40 | SchemaHero | Sandbox | Low (DB schema migrations operator) |
| 41 | Seata | – | Low (distributed transaction framework) |
| 42 | ShardingSphere | – | Medium (DB proxy/shard middleware) |
| 43 | SingleStore | – | **High** (high-performance HTAP DB) |
| 44 | Software AG (webMethods) | – | Low (integration/DB platform) |
| 45 | SpiceDB | – | Low (permission/authorization DB) |
| 46 | StarRocks | – | Medium (MPP analytical DB) |
| 47 | Stolon | – | Low (Postgres cloud-native HA) |
| 48 | Supabase | – | **High** (popular open-source Firebase alt, Postgres-based) |
| 49 | Tarantool | – | Medium (in-memory DB + app platform) |
| 50 | TDengine | – | Medium (time-series IoT DB) |
| 51 | TiKV | **Graduated** | **High** (CNCF graduated distributed KV; TiDB storage engine) |
| 52 | Timescale (TimescaleDB) | – | **High** (popular time-series extension for PostgreSQL) |
| 53 | Uqbar | – | Low (niche) |
| 54 | Vald | – | Low (cloud-native vector search engine) |
| 55 | Vertica | – | Medium (columnar analytical DB) |
| 56 | Vitess | **Graduated** | **High** (CNCF graduated MySQL sharding at scale, used at YouTube) |
| 57 | VoltDB | – | Low (in-memory DB) |
| 58 | YDB | – | Medium (Yandex distributed DB) |
| 59 | Yellowbrick | – | Low (cloud-native data warehouse) |
| 60 | YugabyteDB | – | **High** (open-source distributed SQL, PostgreSQL-compatible) |

### ⚠️ Notable High-Priority Gaps

These are well-established or CNCF-graduated databases with significant adoption that have no NR entity coverage:
- **Vitess** (CNCF Graduated) — horizontal MySQL scaling, used at YouTube/Slack/GitHub
- **TiKV** (CNCF Graduated) — transactional KV store, TiDB's storage engine
- **Neo4j** — dominant graph database
- **Presto** — leading distributed SQL query engine (Facebook, Netflix scale)
- **TimescaleDB** — most popular PostgreSQL time-series extension
- **YugabyteDB** — distributed PostgreSQL-compatible DB with growing enterprise adoption
- **SingleStore** — enterprise HTAP database
- **Hazelcast IMDG** — widely-used in-memory data grid
- **DragonflyDB** — Redis-compatible, rapidly gaining traction
- **Supabase** — popular open-source Firebase alternative (millions of developers)
- **CloudNativePG** — fast-growing Kubernetes-native PostgreSQL operator (CNCF Sandbox)

---

## 4. Partially Covered — Monitored via Integration / Quickstart but No Dedicated Entity Synthesis

These **9 databases** have some New Relic monitoring support (quickstart, OHI integration, or cloud-specific entity) but **no standalone entity synthesis definition** for general-purpose deployment monitoring:

| CNCF DB | Coverage Type | NR Resource | Notes |
|---------|--------------|-------------|-------|
| **ClickHouse** | Quickstart + Flex integration | [quickstarts/clickhouse](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/clickhouse) | No entity synthesis; dashboards via Prometheus/Flex |
| **CockroachDB** | Quickstart | [quickstarts/cockroach-db](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/cockroach-db) | No entity type; monitored via Prometheus metrics |
| **MariaDB** | Azure entity + Quickstart | `infra-azuremariadbserver` · [quickstarts/mariadb](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/mariadb) | Azure-managed MariaDB has entity; on-host has only quickstart |
| **Percona Server for MySQL** | Via MySQL integration | `infra-mysqlnode` | Drop-in MySQL replacement; fully tracked as MySQL entity |
| **Qdrant** | Quickstart | [quickstarts/qdrant](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/qdrant) | Vector DB; quickstart only, no entity synthesis |
| **Scylla** | Prometheus exporter (unofficial) | No dedicated NR quickstart | ScyllaDB Cassandra-compatible; can use Prometheus scrape |
| **TiDB** | TiDB Cloud quickstart | [quickstarts/tidbcloud](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/tidbcloud) | Cloud-only quickstart; no entity for self-hosted TiDB |
| **Valkey** | AWS ElastiCache entities only | `infra-awselasticachevalkeynode`, `infra-awselasticachevalkeycluster` | Only AWS managed Valkey; no on-host/general Valkey entity |
| **Weaviate** | Quickstart | [quickstarts/weaviate](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/weaviate) | Vector DB; quickstart only, no entity synthesis |

---

## Appendix A: CNCF Streaming & Messaging (Additional Context)

The following CNCF Streaming & Messaging projects also have New Relic entity coverage (informational):

| Project | NR Entity Types | Notes |
|---------|----------------|-------|
| Kafka | `infra-kafkabroker`, `infra-kafkacluster`, `infra-kafkatopic`, `infra-confluentcloudcluster`, `infra-awsmskcluster` | Full coverage |
| RabbitMQ | `infra-rabbitmqcluster`, `infra-rabbitmqexchange`, `infra-rabbitmqnode`, `infra-rabbitmqqueue` | Full on-host coverage |
| NATS (CNCF Incubating) | No dedicated entity definition | Quickstart exists |
| Strimzi (CNCF Incubating) | No dedicated entity (uses Kafka entities) | Manages Kafka on K8s |

---

## Appendix B: CNCF Vector Databases (CNAI Category)

| Project | NR Coverage |
|---------|-------------|
| Milvus | Quickstart only ([quickstarts/milvus](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/milvus)) |
| Weaviate | Quickstart only (also listed in Database subcategory) |
| Chroma | Quickstart only ([quickstarts/chromadb](https://github.com/newrelic/newrelic-quickstarts/tree/main/quickstarts/chromadb)) |
| Qdrant | Quickstart only (also listed in Database subcategory) |

---

## Methodology Notes

1. **Entity Definitions source**: Enumerated all directories under `entity-types/` in [newrelic/entity-definitions](https://github.com/newrelic/entity-definitions) via GitHub API (`git/trees/main?recursive=1`), then pattern-matched against CNCF database names.

2. **Quickstarts source**: Enumerated [newrelic/newrelic-quickstarts](https://github.com/newrelic/newrelic-quickstarts) quickstarts directory via GitHub API.

3. **Coverage classification**:
   - **Covered** = has a dedicated entity type folder in `entity-definitions` → full entity synthesis (entities appear in NR Explorer, get entity GUIDs, golden metrics, dashboards)
   - **Partial** = has a quickstart or cloud-specific entity or works via compatible integration, but no general standalone entity synthesis definition
   - **Missing** = no known NR entity definition or quickstart for this database

4. **CNCF maturity**: Sourced from `landscape.yml` `project` field — `graduated`, `incubating`, `sandbox`, or blank (`none` = not an official CNCF project, just listed in the landscape).
