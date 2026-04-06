module Api
  module V1
    class EmployeesController < ApplicationController
      before_action :set_employee, only: [ :show, :update, :destroy ]

      # GET /api/v1/employees
      def index
        employees = Employee.all
        employees = employees.search(params[:search])
        employees = employees.by_country(params[:country])
        employees = employees.by_department(params[:department])
        employees = employees.by_job_title(params[:job_title])
        employees = employees.by_employment_type(params[:employment_type])
        employees = employees.by_status(params[:status])

        sort_column = allowed_sort_columns.include?(params[:sort_by]) ? params[:sort_by] : "created_at"
        sort_order = %w[asc desc].include?(params[:sort_order]) ? params[:sort_order] : "desc"
        employees = employees.order(Arel.sql("#{sort_column} #{sort_order}"))

        total_count = employees.count
        per_page = (params[:per_page] || 20).to_i.clamp(1, 100)
        page = (params[:page] || 1).to_i
        total_pages = (total_count / per_page.to_f).ceil
        offset = (page - 1) * per_page

        records = employees.offset(offset).limit(per_page)

        render json: {
          data: records.as_json(methods: :full_name),
          meta: {
            page: page,
            per_page: per_page,
            total_count: total_count,
            total_pages: total_pages
          }
        }
      end

      # GET /api/v1/employees/:id
      def show
        render json: { data: @employee.as_json(methods: :full_name) }
      end

      # POST /api/v1/employees
      def create
        employee = Employee.new(employee_params)
        if employee.save
          render json: { data: employee.as_json(methods: :full_name) }, status: :created
        else
          render json: { error: true, messages: employee.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # PATCH/PUT /api/v1/employees/:id
      def update
        if @employee.update(employee_params)
          render json: { data: @employee.as_json(methods: :full_name) }
        else
          render json: { error: true, messages: @employee.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/employees/:id
      def destroy
        @employee.destroy
        head :no_content
      end

      # GET /api/v1/employees/insights
      def insights
        scope = Employee.all
        scope = scope.by_country(params[:country]) if params[:country].present?

        service = EmployeeInsightsService.new(scope)
        render json: { data: service.call }
      end

      # GET /api/v1/employees/filters
      def filters
        render json: {
          data: {
            countries: Employee.distinct.pluck(:country).compact.sort,
            departments: Employee.distinct.pluck(:department).compact.sort,
            job_titles: Employee.distinct.pluck(:job_title).compact.sort,
            employment_types: Employee.employment_types.keys,
            statuses: Employee.statuses.keys
          }
        }
      end

      private

      def set_employee
        @employee = Employee.find(params[:id])
      end

      def employee_params
        params.require(:employee).permit(
          :first_name, :last_name, :email, :phone, :date_of_birth,
          :job_title, :department, :country, :city,
          :salary, :currency, :employment_type, :status,
          :hire_date, :manager_name
        )
      end

      def allowed_sort_columns
        %w[first_name last_name salary hire_date country department job_title created_at]
      end
    end
  end
end
