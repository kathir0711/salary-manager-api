require 'rails_helper'

RSpec.describe "Api::V1::Employees", type: :request do
  let(:valid_attributes) do
    {
      first_name: "Jane",
      last_name: "Smith",
      email: "jane.smith@company.com",
      job_title: "Product Manager",
      department: "Product",
      country: "United States",
      salary: 120000,
      currency: "USD",
      employment_type: "full_time",
      status: "active",
      hire_date: "2024-01-15"
    }
  end

  let(:invalid_attributes) do
    {
      first_name: "",
      last_name: "",
      email: "bad-email",
      salary: -1
    }
  end

  describe "GET /api/v1/employees" do
    before do
      create_list(:employee, 25)
    end

    it "returns paginated employees" do
      get "/api/v1/employees"
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(20) # default per_page
      expect(json["meta"]).to include("page", "per_page", "total_count", "total_pages")
    end

    it "respects per_page parameter" do
      get "/api/v1/employees", params: { per_page: 10 }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(10)
    end

    it "returns second page" do
      get "/api/v1/employees", params: { page: 2, per_page: 10 }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(10)
    end

    it "includes full_name in response" do
      get "/api/v1/employees"
      json = JSON.parse(response.body)
      expect(json["data"].first).to have_key("full_name")
    end
  end

  describe "GET /api/v1/employees with filters" do
    before do
      create(:employee, country: "United States", department: "Engineering", job_title: "Software Engineer",
             employment_type: :full_time, status: :active, first_name: "Alice")
      create(:employee, country: "India", department: "Marketing", job_title: "Marketing Manager",
             employment_type: :part_time, status: :terminated, first_name: "Bob")
      create(:employee, country: "United States", department: "Engineering", job_title: "DevOps Engineer",
             employment_type: :contract, status: :active, first_name: "Charlie")
    end

    it "filters by country" do
      get "/api/v1/employees", params: { country: "United States" }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(2)
    end

    it "filters by department" do
      get "/api/v1/employees", params: { department: "Engineering" }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(2)
    end

    it "filters by job_title" do
      get "/api/v1/employees", params: { job_title: "Software Engineer" }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(1)
    end

    it "filters by employment_type" do
      get "/api/v1/employees", params: { employment_type: "contract" }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(1)
    end

    it "filters by status" do
      get "/api/v1/employees", params: { status: "active" }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(2)
    end

    it "searches by name" do
      get "/api/v1/employees", params: { search: "Alice" }
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(1)
      expect(json["data"].first["first_name"]).to eq("Alice")
    end

    it "sorts by salary ascending" do
      get "/api/v1/employees", params: { sort_by: "salary", sort_order: "asc" }
      json = JSON.parse(response.body)
      salaries = json["data"].map { |e| e["salary"].to_f }
      expect(salaries).to eq(salaries.sort)
    end
  end

  describe "GET /api/v1/employees/:id" do
    let(:employee) { create(:employee) }

    it "returns the employee" do
      get "/api/v1/employees/#{employee.id}"
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"]["id"]).to eq(employee.id)
      expect(json["data"]["full_name"]).to eq(employee.full_name)
    end

    it "returns 404 for non-existent employee" do
      get "/api/v1/employees/99999"
      expect(response).to have_http_status(:not_found)
      json = JSON.parse(response.body)
      expect(json["error"]).to be true
    end
  end

  describe "POST /api/v1/employees" do
    it "creates a new employee with valid attributes" do
      expect {
        post "/api/v1/employees", params: { employee: valid_attributes }
      }.to change(Employee, :count).by(1)

      expect(response).to have_http_status(:created)
      json = JSON.parse(response.body)
      expect(json["data"]["first_name"]).to eq("Jane")
      expect(json["data"]["full_name"]).to eq("Jane Smith")
    end

    it "returns 422 with invalid attributes" do
      post "/api/v1/employees", params: { employee: invalid_attributes }
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json["error"]).to be true
      expect(json["messages"]).to be_an(Array)
    end

    it "returns 422 for duplicate email" do
      create(:employee, email: "jane.smith@company.com")
      post "/api/v1/employees", params: { employee: valid_attributes }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /api/v1/employees/:id" do
    let(:employee) { create(:employee) }

    it "updates the employee" do
      patch "/api/v1/employees/#{employee.id}", params: { employee: { salary: 150000 } }
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"]["salary"].to_f).to eq(150000.0)
    end

    it "returns 422 with invalid attributes" do
      patch "/api/v1/employees/#{employee.id}", params: { employee: { email: "bad" } }
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "returns 404 for non-existent employee" do
      patch "/api/v1/employees/99999", params: { employee: { salary: 100000 } }
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /api/v1/employees/:id" do
    let!(:employee) { create(:employee) }

    it "deletes the employee" do
      expect {
        delete "/api/v1/employees/#{employee.id}"
      }.to change(Employee, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "returns 404 for non-existent employee" do
      delete "/api/v1/employees/99999"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /api/v1/employees/insights" do
    before do
      create(:employee, country: "United States", salary: 100_000)
      create(:employee, country: "United States", salary: 150_000)
      create(:employee, country: "India", salary: 50_000)
    end

    it "returns insights data" do
      get "/api/v1/employees/insights"
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      data = json["data"]
      expect(data).to have_key("overview")
      expect(data).to have_key("salary_by_country")
      expect(data).to have_key("salary_by_job_title")
      expect(data).to have_key("headcount_by_country")
      expect(data).to have_key("headcount_by_department")
      expect(data).to have_key("salary_distribution")
      expect(data).to have_key("top_earners")
      expect(data).to have_key("recent_hires")
      expect(data["overview"]["total_employees"]).to eq(3)
    end

    it "filters by country" do
      get "/api/v1/employees/insights", params: { country: "United States" }
      json = JSON.parse(response.body)
      expect(json["data"]["overview"]["total_employees"]).to eq(2)
    end
  end

  describe "GET /api/v1/employees/filters" do
    before do
      create(:employee, country: "United States", department: "Engineering", job_title: "Software Engineer")
      create(:employee, country: "India", department: "Marketing", job_title: "Marketing Manager")
    end

    it "returns distinct filter values" do
      get "/api/v1/employees/filters"
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      data = json["data"]
      expect(data["countries"]).to contain_exactly("India", "United States")
      expect(data["departments"]).to contain_exactly("Engineering", "Marketing")
      expect(data["job_titles"]).to contain_exactly("Marketing Manager", "Software Engineer")
      expect(data["employment_types"]).to include("full_time", "part_time")
      expect(data["statuses"]).to include("active", "inactive")
    end
  end
end
