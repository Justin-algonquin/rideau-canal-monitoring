# Rideau Canal Skateway — Real-time Monitoring System

Justin Aroga · CST8916  
**Student ID:** 041-290-562  
**CST8916 – Remote Data and Real-time Applications | Fall 2026**

## Project overview and scenario
The National Capital Commission scenario calls for continuous observation of ice conditions at three Ottawa locations. This educational prototype simulates sensors at Dow's Lake, Fifth Avenue and NAC, processes telemetry in Azure and displays results through a web application. It is not an official skating safety service. Objectives: ingest JSON every ten seconds, aggregate by location every five minutes, preserve historical results, and deliver a dashboard with current safety indicators and trends.

## Repository links
- [Main documentation](https://github.com/Justin-algonquin/rideau-canal-monitoring)
- [Python simulator](https://github.com/Justin-algonquin/rideau-canal-sensor-simulation)
- [Web dashboard](https://github.com/Justin-algonquin/rideau-canal-dashboard)
- [Live Azure dashboard](https://rideau-dashboard-justin-8916.azurewebsites.net)
- [Repository links and video](LINKS.md)

## Architecture and data flow
![Architecture diagram](architecture/architecture-diagram.png)

The Python simulator sends timestamped JSON to IoT Hub. Stream Analytics uses event timestamps to group readings into five-minute tumbling windows per location. The same aggregated record goes to Cosmos DB for serving and Blob Storage for archival. The Node.js API reads Cosmos DB; the browser requests the API every 30 seconds and displays current cards and last-hour charts. Blob Storage is not queried by the dashboard.

## Implementation
| Component | Actual configuration | Role |
|---|---|---|
| Resource group | CST8916-Final-RG | Organizes project resources |
| IoT Hub | rideau-iot-justin-8916, Norway East, F1, 2 partitions | Ingests telemetry from dows-lake, fifth-avenue, nac |
| Stream Analytics | rideau-analytics-8916, Norway East, compatibility 1.2 | Event-time aggregation, safety classification, two outputs |
| Cosmos DB | rideau-cosmos-be-8916, Belgium Central, serverless | Serving database RideauCanalDB, container SensorAggregations, partition /location |
| Storage | rideaustorejustin8916, Belgium Central, Standard LRS | Private historical-data container, aggregations/{date}/{time}, JSON lines |
| App Service | rideau-dashboard-justin-8916, Belgium Central, Linux F1, Node.js 22 | Express REST API and static frontend |

### Sensor simulation
Three individual device connections use environment variables, never committed secrets. Each iteration produces ice thickness, surface temperature, snow accumulation and external temperature with random variation around location-specific baselines. See [simulator instructions](https://github.com/Justin-algonquin/rideau-canal-sensor-simulation).

### IoT Hub and Stream Analytics
The input alias is `sensor-input`, using the IoT Hub service policy and default consumer group. The [SQL query](stream-analytics/query.sql) uses `TIMESTAMP BY [timestamp]`, `TumblingWindow(minute, 5)` and `GROUP BY location`. It computes average/minimum/maximum ice and surface temperature, maximum snow, average external temperature and reading count. The output document ID combines location and window end.

| Status | Rule (applied to window averages) |
|---|---|
| Safe | Ice ≥ 30 cm AND surface temperature ≤ −2 °C |
| Caution | Ice ≥ 25 cm AND surface temperature ≤ 0 °C, unless Safe |
| Unsafe | All other conditions |

Both outputs receive the same result: `cosmos-output` (document ID `id`) and `blob-output` (JSON line-separated, YYYY/MM/DD and HH in UTC). System-assigned managed identity grants data write permissions to the destinations. App Service uses a separate managed identity with Cosmos DB Built-in Data Reader. IoT Hub uses SAS authentication for this implementation; local authentication was enabled for the Stream Analytics input. No keys are included in Git.

### Dashboard and deployment
The dashboard uses Node.js, Express, Azure Cosmos SDK, Azure Identity, HTML/CSS/JavaScript and Chart.js. `/api/latest` returns one latest record per location; `/api/history` returns records from the previous hour. Cards include minimum, maximum and average values, count and time. Overall status uses the worst known condition; missing or stale data is marked Unknown (unless an Unsafe condition is known). Data older than 12 minutes is treated as stale. The app was deployed as a Git-tracked ZIP using Azure CLI and build-on-deployment. See [deployment guide](https://github.com/Justin-algonquin/rideau-canal-dashboard).

## Setup instructions
Prerequisites: Azure subscription, Azure CLI, permission to create resources and assign data roles, Git, Python 3 with virtual environment support, Node.js 22 and npm. Create the three IoT devices, Cosmos database/container and storage container. Configure Stream Analytics input and two outputs using the aliases above, set compatibility 1.2, paste the SQL and start the job. Configure the simulator environment, start it and keep it running for at least 30 minutes. Set up the dashboard locally with `az login` and the data reader role. Deploy the dashboard to App Service with its managed identity and environment settings. Detailed commands are in the two component repositories.

## Results and analysis
The system produced complete 30-reading windows for each sensor (300 seconds ÷ 10 seconds per reading). At 14:20 Ottawa time on December 12, 2026, the hosted dashboard showed:

| Location | Avg ice (cm) | Avg surface (°C) | Readings | Status |
|---|---:|---:|---:|---|
| Dow's Lake | 33.88 | -5.03 | 30 | Safe |
| Fifth Avenue | 27.19 | -0.96 | 30 | Caution |
| NAC | 22.04 | 1.01 | 30 | Unsafe |

The overall status was Unsafe because NAC was Unsafe. The historical charts show stable but distinct simulated baselines. The API history test returned 15 records across five windows, representing 450 readings. The dashboard later showed 11 consecutive windows (13:30–14:20), demonstrating sustained processing over more than 30 minutes. The expected input rate is 18 messages/minute across three sensors; output is three documents per complete five-minute window. A 30-second UI refresh does not create new aggregates; those appear on five-minute boundaries plus processing delay. No formal latency, load, cost or availability benchmark was conducted. The measurements are simulated and cannot establish real ice safety.

### Evidence
The eight required screenshots are annotated copies of student-captured evidence. Numbered outlines identify relevant interface elements, and the legend is placed below the screenshot. No measurements or service states have been changed. Account and subscription details are masked in the published copies. Each figure is followed by an explanatory caption.

![IoT Hub registered devices](screenshots/01-iot-hub-devices.png)

**01 — Three IoT devices registered and enabled**

![IoT Hub telemetry metrics](screenshots/02-iot-hub-metrics.png)

**02 — IoT Hub telemetry metrics: 331 messages during the displayed interval; the gap reflects an interruption in the simulator.**

![Query editor and incoming sample events](screenshots/03-stream-analytics-query.png)

**03 — Query editor and incoming sample events**

![Stream Analytics job in Running state](screenshots/04-stream-analytics-running.png)

**04 — Stream Analytics job in Running state**

![Cosmos DB: three locations and a 30-reading aggregation](screenshots/05-cosmos-db-data.png)

**05 — Cosmos DB: three locations and a 30-reading aggregation**

![Historical JSON lines archived by date and hour](screenshots/06-blob-storage-files.png)

**06 — Historical JSON lines archived by date and hour**

![Local dashboard: three statuses and historical charts](screenshots/07-dashboard-local.png)

**07 — Local dashboard: three statuses and historical charts**

![Azure-hosted dashboard: live data and overall status](screenshots/08-dashboard-azure.png)

**08 — Azure-hosted dashboard: live data and overall status**

![Azure-hosted dashboard: historical charts and location metrics](screenshots/08-dashboard-azure-charts.png)

**08 — Azure-hosted dashboard: historical charts and location metrics**

![Local dashboard: detailed historical charts](screenshots/07-dashboard-local-charts.png)

**07 — Local dashboard: detailed historical charts**

![Local dashboard cards](screenshots/07-dashboard-local-cards.png)

**07 — Local dashboard: detailed location cards**

The observed IoT Hub metrics checkpoint reported 331 messages; this is a checkpoint, not a final total.

## Challenges and solutions
- Regional availability: the student subscription restricted deployment regions, and the initial Cosmos DB deployment in Norway East failed. Cosmos DB and storage were created in Belgium Central while ingestion and processing remained in Norway East.
- IoT Hub authorization: management access required registry/data roles; Stream Analytics input validation required enabling local authentication for the configured shared policy.
- Stream Analytics compatibility: Cosmos DB managed identity output required compatibility 1.2. Changing it in the portal resolved the start issue after the CLI update failed under policy.
- Dashboard authentication: the local Azure CLI user and App Service identity received Cosmos DB data reader access. The local and hosted dashboard then returned data successfully.
- GitHub publication: connector writes failed, so the dashboard was created, committed and pushed from Ubuntu. Virtual machine interruptions required restarting the simulator when needed.

## Reflection
This project demonstrates the difference between telemetry ingestion, windowed processing, serving storage and archival storage. Managed identities reduce the need for application secrets. A production version would require real validated sensors, monitoring and alerts, stronger ingestion authentication design, resilience tests and safety rules reviewed by qualified experts.

## Video demonstration
[Video demonstration on YouTube](https://youtu.be/J2ByLXnb094)

## AI tools disclosure
**Tool:** ChatGPT. **Purpose:** architecture guidance, code generation, troubleshooting, SQL, CLI commands, documentation, diagram and screenshot organization. **Extent:** ChatGPT drafted the simulator, SQL, dashboard code and documentation; Justin executed Azure and Ubuntu commands, configured resources and permissions, tested the pipeline, captured evidence and deployed the application. The student must review, adapt and understand the generated material before submission, and independently explain the implementation. No actual sensor measurements were used.

## References
- [Course assignment](https://github.com/ramymohamed10/26F_CST8916_Final_Project_Assignment)
- [Azure IoT Hub documentation](https://learn.microsoft.com/azure/iot-hub/)
- [Azure Stream Analytics documentation](https://learn.microsoft.com/azure/stream-analytics/)
- [Azure Cosmos DB documentation](https://learn.microsoft.com/azure/cosmos-db/)
- [Azure Blob Storage documentation](https://learn.microsoft.com/azure/storage/blobs/)
- [Azure App Service documentation](https://learn.microsoft.com/azure/app-service/)
- [Azure SDK for Python IoT](https://github.com/Azure/azure-iot-sdk-python), [Express](https://expressjs.com/), [Chart.js](https://www.chartjs.org/), [Azure SDK for JavaScript](https://github.com/Azure/azure-sdk-for-js)
