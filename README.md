# Real-time Monitoring System for Rideau Canal Skateway

Justin · CST8916 · Remote Data and Real-time Applications

[Watch the project demonstration](https://youtu.be/J2ByLXnb094)

## Objective

Compare simulated ice conditions at Dow's Lake, Fifth Avenue and the National Arts Centre (NAC) in Ottawa. A dashboard displays recent conditions for each location and an archive preserves historical aggregates. All readings are synthetic.

## Architecture

```mermaid
flowchart LR
  A[Three Python sensor clients] -->|JSON every 10 seconds| B[Azure IoT Hub]
  B --> C[Azure Stream Analytics]
  C -->|Five-minute aggregates| D[Cosmos DB]
  C -->|JSON archive| E[Blob Storage]
  D --> F[Express API on App Service]
  F -->|Refresh every 30 seconds| G[Browser dashboard]
```

The simulator sends UTC timestamps, ice thickness and snow accumulation in centimetres, and surface and external temperatures in °C. IoT Hub receives messages from three registered devices. Stream Analytics groups readings by location in five-minute tumbling windows. Each aggregate includes mean, minimum and maximum ice thickness and surface temperature, maximum snow accumulation, mean external temperature and reading count.

| Status | Classification rule for the simulated data |
|---|---|
| Safe | Ice thickness ≥ 30 cm and surface temperature ≤ −2 °C |
| Caution | If Safe does not apply, ice thickness ≥ 25 cm and surface temperature ≤ 0 °C |
| Unsafe | All remaining cases |

Cosmos DB stores the aggregates in `RideauCanalDB/SensorAggregations`, partitioned by `/location`. Blob Storage archives JSON under `historical-data/aggregations/{date}/{time}`. The Express API reads Cosmos DB with the Azure SDK and DefaultAzureCredential. The browser displays three station cards, an overall status and one hour of ice thickness and temperature trends.

## Running the system

1. Register a device per station in IoT Hub. Follow the [simulator setup](https://github.com/Justin-algonquin/rideau-canal-sensor-simulation) to configure the device clients and start sending readings.
2. Configure the Stream Analytics job with IoT Hub as input and the Cosmos container and Blob archive as outputs. Start the job and allow a full window to close.
3. Check IoT Hub telemetry totals, then inspect a Cosmos document and its corresponding archive window. Compare location, window end and reading count.
4. Follow the [dashboard setup](https://github.com/Justin-algonquin/rideau-canal-dashboard) to run Express locally or on App Service. Open the dashboard and check both API routes.

## Interpreting the results

The simulator centres Dow's Lake around 34 cm and −5 °C, Fifth Avenue around 27 cm and −1 °C, and NAC around 22 cm and +1 °C. These input ranges exercise Safe, Caution and Unsafe respectively. At one reading per station every ten seconds, a full five-minute window is expected to contain about 30 readings per station. A partial first window can have fewer. This is an expected count calculated from the code.

The dashboard refreshes more often than the aggregation window closes, so successive refreshes can show the same window end. To distinguish old data from current conditions, the dashboard marks a station Unknown when the latest window is older than 12 minutes. An API failure displays Unavailable.

## Project links

- [Main documentation](https://github.com/Justin-algonquin/rideau-canal-monitoring)
- [Python sensor simulator](https://github.com/Justin-algonquin/rideau-canal-sensor-simulation)
- [Node.js dashboard](https://github.com/Justin-algonquin/rideau-canal-dashboard)
- [Dashboard on Azure](https://rideau-dashboard-justin-8916.azurewebsites.net)
- [Video demonstration on YouTube](https://youtu.be/J2ByLXnb094)

## References and AI disclosure

- [Course assignment](https://github.com/ramymohamed10/26F_CST8916_Final_Project_Assignment)
- The simulator uses the Azure IoT Device SDK for Python. The dashboard uses Express, the Azure Cosmos DB and Identity SDKs, and Chart.js.
- ChatGPT drafted this documentation from the project source and the student's project notes. Justin ran the dashboard, collected the screenshots and provided the video demonstration.
