# Salary Manager API

Rails 7.2 API backend for the Salary Management Tool. Manages 10,000 employees with CRUD operations and salary analytics.

## Tech Stack

- Ruby 3.3.5 / Rails 7.2 (API-only)
- SQLite3
- RSpec for testing

## Setup

```bash
bundle install
rails db:create db:migrate
rails db:seed          # Seeds 10,000 employees (~0.5 seconds)
rails server           # Runs on http://localhost:3000
```

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/employees` | List employees (paginated, filterable, sortable, searchable) |
| GET | `/api/v1/employees/:id` | Get single employee |
| POST | `/api/v1/employees` | Create employee |
| PATCH | `/api/v1/employees/:id` | Update employee |
| DELETE | `/api/v1/employees/:id` | Delete employee |
| GET | `/api/v1/employees/insights` | Salary analytics (optional `?country=` filter) |
| GET | `/api/v1/employees/filters` | Distinct values for filter dropdowns |

### Query Parameters (GET /employees)

`page`, `per_page`, `search`, `country`, `department`, `job_title`, `employment_type`, `status`, `sort_by`, `sort_order`

## Testing

```bash
bundle exec rspec              # Run all 66 tests
bundle exec rspec spec/models  # Model specs only
bundle exec rspec spec/requests # Request specs only
bundle exec rspec spec/services # Service specs only
```

## Architecture

- **Model**: `Employee` with enums, validations, scopes
- **Service**: `EmployeeInsightsService` - SQL aggregations for analytics
- **Controller**: `Api::V1::EmployeesController` - CRUD + insights + filters
- **Seed**: Bulk `insert_all` in batches of 2,000 for 10K records

## Deployment

Configured for Render with persistent disk for SQLite. See `render.yaml`.
