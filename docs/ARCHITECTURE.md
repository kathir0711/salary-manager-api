# Architecture & Design Decisions

## Overview

This is a salary management tool for an HR Manager to manage 10,000 employees with CRUD operations and salary analytics. It consists of two separate applications:

- **Backend**: Rails 7.2 API-only + SQLite (`salary-manager-api`)
- **Frontend**: React 18 + Vite + Ant Design (`salary-manager-ui`)

## Architecture Diagram

```
┌─────────────────────────────────────────────┐
│              Frontend (React)                │
│  ┌─────────┐ ┌──────────┐ ┌──────────────┐  │
│  │Dashboard│ │Employee  │ │Employee      │  │
│  │  Page   │ │List Page │ │Form/Detail   │  │
│  └────┬────┘ └────┬─────┘ └──────┬───────┘  │
│       │           │              │           │
│  ┌────▼───────────▼──────────────▼────────┐  │
│  │       TanStack React Query             │  │
│  │    (caching, mutations, refetch)       │  │
│  └────────────────┬───────────────────────┘  │
│                   │                          │
│  ┌────────────────▼───────────────────────┐  │
│  │         Axios API Client               │  │
│  │     (baseURL, interceptors)            │  │
│  └────────────────┬───────────────────────┘  │
└───────────────────┼──────────────────────────┘
                    │ HTTP (JSON)
┌───────────────────┼──────────────────────────┐
│              Backend (Rails API)             │
│  ┌────────────────▼───────────────────────┐  │
│  │   Api::V1::EmployeesController         │  │
│  │   (index, show, create, update,        │  │
│  │    destroy, insights, filters)         │  │
│  └───────┬────────────────┬───────────────┘  │
│          │                │                  │
│  ┌───────▼──────┐ ┌──────▼───────────────┐  │
│  │  Employee    │ │EmployeeInsights      │  │
│  │  Model       │ │Service               │  │
│  │  (scopes,   │ │(SQL aggregations,    │  │
│  │  validations)│ │ analytics)           │  │
│  └───────┬──────┘ └──────────────────────┘  │
│          │                                   │
│  ┌───────▼──────────────────────────────┐    │
│  │           SQLite Database             │    │
│  │  employees table (16 columns,         │    │
│  │  10 indexes including composites)     │    │
│  └───────────────────────────────────────┘    │
└──────────────────────────────────────────────┘
```

## Key Design Decisions & Trade-offs

### 1. SQLite over PostgreSQL

**Decision**: Use SQLite as the production database.

**Why**: The tool serves a single HR Manager user with 10,000 records. SQLite eliminates the need for a separate database server, simplifies deployment, and is perfectly adequate for this read-heavy workload with minimal concurrent writes.

**Trade-off**: If this tool needed multi-user concurrent access or horizontal scaling, we'd migrate to PostgreSQL. For this scope, SQLite is the simpler, faster choice.

### 2. Manual Pagination over Pagy gem

**Decision**: Implement offset-based pagination manually instead of using the Pagy gem.

**Why**: Pagy v43 introduced breaking API changes (removed `Pagy::Backend` module). Rather than fight version compatibility, a simple 5-line offset/limit pagination is more transparent and has zero dependencies.

**Trade-off**: We lose Pagy's built-in helpers and cursor-based pagination option. For 10K records, offset pagination performs well.

### 3. Service Object for Analytics

**Decision**: Extract all SQL aggregation logic into `EmployeeInsightsService`.

**Why**: The insights endpoint performs 8+ distinct aggregation queries. Keeping this in the controller would bloat it. A service object is independently testable, reusable, and keeps the controller thin.

### 4. Denormalized Schema (No Joins)

**Decision**: Store `country`, `department`, `job_title` as strings directly on the employees table instead of separate lookup tables with foreign keys.

**Why**: With 10K records and ~10 countries, ~10 departments, ~50 job titles, the cardinality doesn't justify the join overhead. `GROUP BY` on indexed string columns is fast. This simplifies the API, seed script, and eliminates N+1 concerns entirely.

**Trade-off**: No referential integrity on these fields. Acceptable for a single-user tool where data is seeded consistently.

### 5. React Query over Redux

**Decision**: Use TanStack React Query for state management instead of Redux/Redux-Saga.

**Why**: This app is primarily a CRUD + analytics viewer. All state is server-derived. React Query handles caching, background refetching, optimistic updates, and loading/error states out of the box — eliminating the boilerplate of Redux actions, reducers, and sagas.

### 6. Ant Design as Component Library

**Decision**: Use Ant Design over alternatives (Material UI, Shadcn/ui).

**Why**: Ant Design provides a complete set of enterprise-ready components: Table with built-in sorting/filtering/pagination, Form with validation, Layout with sidebar, Descriptions, Statistic cards. This significantly reduced development time for an admin/HR tool. @ant-design/charts integrates seamlessly for data visualization.

### 7. Composite Database Indexes

**Decision**: Add composite indexes `[country, job_title]`, `[country, department]`, `[status, country]`.

**Why**: The key analytics query is "average salary by job title per country" — a `GROUP BY country, job_title` that directly benefits from the composite index. Similarly, filtering active employees by country uses `[status, country]`. These indexes add minimal write overhead for 10K records but meaningfully accelerate the most common read patterns.

## Performance Considerations

### Seed Script
- **Strategy**: Build all 10K records in memory, then `insert_all` in batches of 2,000
- **Result**: 5 DB round-trips instead of 10,000 individual INSERTs
- **Performance**: 10,000 records in ~0.42 seconds
- **Email uniqueness**: Set-based tracking (O(1) lookup) instead of DB queries

### API Pagination
- Default 20 records per page, max 100
- COUNT query runs once per request for total
- Sort columns are whitelisted to prevent SQL injection

### Frontend
- React Query caches responses for 30 seconds (staleTime)
- Search input debounced at 300ms to avoid excessive API calls
- `placeholderData` keeps previous page visible while fetching next page
- Charts limited to top 15 job titles to avoid visual clutter

## Testing Strategy

### Backend (RSpec) — 66 tests
- **Model specs (30)**: Validations, enums, scopes, callbacks, computed methods
- **Request specs (24)**: All 7 endpoints with success/error/edge cases
- **Service specs (12)**: Each aggregation method with deterministic test data

### Frontend (Vitest + React Testing Library) — 51 tests
- **Utility tests (25)**: formatCurrency, formatDate, formatNumber, humanize
- **Hook tests (6)**: useDebounce with fake timers
- **Page tests (20)**: EmployeeListPage, EmployeeFormPage, DashboardPage rendering and interactions

## AI Tool Usage

This project was built using Claude Code (Anthropic's CLI tool). The AI was used for:
- Architecture planning and trade-off analysis
- Code generation with iterative refinement
- Test writing with full coverage strategy
- Debugging (e.g., Pagy v43 breaking changes)
- Incremental commit strategy planning

All generated code was reviewed for correctness, security (no SQL injection, proper input validation), and maintainability.
