# jordan_org — Utility / Energy Metering Modernization Bundle

JarvisX test artifact bundle (mix complexity, 27 files).

Stack:
- Database: Teradata 17
- Code: Python 3.10
- Workflows: IBM DataStage 11.7 (.xml ParallelJob)
- DDL: Teradata schema with PPI + multiset

Domain: smart-meter / utility — meters, customers, premises, AMI reads,
billing, outages, demand response, settlement.

Layout:
- sql/        Teradata SQL queries (10) — easy / medium / complex incl. schema-driven
- code/       Python services (7)
- workflows/  DataStage parallel jobs (7)
- ddl/        Teradata CREATE TABLE / partition definitions (2)
