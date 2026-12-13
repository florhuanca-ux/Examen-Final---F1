# dw_formula_1: Data Warehouse de Fórmula 1 en Azure

Trabajo final de Sistemas de Soporte a la Toma de Decisiones (modalidad individual).

Arquitectura medallion:

```
CSV (RAW, Storage Account) → Bronze (Azure SQL) → Silver (limpieza) → Gold (estrella) → Tableau
```

- `terraform/`: infraestructura (Resource Group, Storage, Azure SQL serverless, Data Factory).
- `sql/`: scripts de cada capa.
- `data/`: los 7 CSV usados (circuits, constructors, drivers, pit_stops, races, results, status).
- `docs/`: guía paso a paso con los puntos donde tomar capturas para el informe.

Modelo Gold (parte 1): 6 dimensiones (`dim_date`, `dim_race`, `dim_driver`,
`dim_constructor`, `dim_circuit`, `dim_status`) y 2 hechos (`fact_race_results`, `fact_pit_stops`).
