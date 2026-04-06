class EmployeeInsightsService
  def initialize(scope = Employee.all)
    @scope = scope
  end

  def call
    {
      overview: overview,
      salary_by_country: salary_by_country,
      salary_by_job_title: salary_by_job_title,
      headcount_by_country: headcount_by_country,
      headcount_by_department: headcount_by_department,
      employment_type_distribution: employment_type_distribution,
      salary_distribution: salary_distribution,
      top_earners: top_earners,
      recent_hires: recent_hires
    }
  end

  private

  def overview
    {
      total_employees: @scope.count,
      active_employees: @scope.where(status: :active).count,
      total_payroll: @scope.sum(:salary).round(2),
      average_salary: (@scope.average(:salary)&.round(2) || 0),
      min_salary: @scope.minimum(:salary) || 0,
      max_salary: @scope.maximum(:salary) || 0
    }
  end

  def salary_by_country
    Employee.group(:country)
            .select(
              "country",
              "COUNT(*) as employee_count",
              "MIN(salary) as min_salary",
              "MAX(salary) as max_salary",
              "ROUND(AVG(salary), 2) as avg_salary",
              "ROUND(SUM(salary), 2) as total_payroll"
            )
            .order("avg_salary DESC")
            .map do |row|
              {
                country: row.country,
                employee_count: row.employee_count,
                min_salary: row.min_salary,
                max_salary: row.max_salary,
                avg_salary: row.avg_salary,
                total_payroll: row.total_payroll
              }
            end
  end

  def salary_by_job_title
    @scope.group(:job_title)
          .select(
            "job_title",
            "COUNT(*) as employee_count",
            "ROUND(AVG(salary), 2) as avg_salary",
            "MIN(salary) as min_salary",
            "MAX(salary) as max_salary"
          )
          .order("avg_salary DESC")
          .map do |row|
            {
              job_title: row.job_title,
              employee_count: row.employee_count,
              avg_salary: row.avg_salary,
              min_salary: row.min_salary,
              max_salary: row.max_salary
            }
          end
  end

  def headcount_by_country
    Employee.group(:country).count.map { |k, v| { country: k, count: v } }
            .sort_by { |h| -h[:count] }
  end

  def headcount_by_department
    @scope.group(:department).count.map { |k, v| { department: k, count: v } }
          .sort_by { |h| -h[:count] }
  end

  def employment_type_distribution
    @scope.group(:employment_type).count.map { |k, v| { type: k, count: v } }
  end

  def salary_distribution
    buckets = [
      { label: "0-30K", min: 0, max: 30_000 },
      { label: "30K-50K", min: 30_000, max: 50_000 },
      { label: "50K-70K", min: 50_000, max: 70_000 },
      { label: "70K-90K", min: 70_000, max: 90_000 },
      { label: "90K-120K", min: 90_000, max: 120_000 },
      { label: "120K-150K", min: 120_000, max: 150_000 },
      { label: "150K-200K", min: 150_000, max: 200_000 },
      { label: "200K+", min: 200_000, max: Float::INFINITY }
    ]

    buckets.map do |bucket|
      count = if bucket[:max] == Float::INFINITY
                @scope.where("salary >= ?", bucket[:min]).count
              else
                @scope.where(salary: bucket[:min]...bucket[:max]).count
              end
      { range: bucket[:label], count: count }
    end
  end

  def top_earners(limit = 5)
    @scope.order(salary: :desc).limit(limit)
          .map do |e|
            {
              id: e.id,
              full_name: e.full_name,
              job_title: e.job_title,
              department: e.department,
              country: e.country,
              salary: e.salary
            }
          end
  end

  def recent_hires(limit = 10)
    @scope.where("hire_date >= ?", 90.days.ago.to_date)
          .order(hire_date: :desc)
          .limit(limit)
          .map do |e|
            {
              id: e.id,
              full_name: e.full_name,
              job_title: e.job_title,
              department: e.department,
              hire_date: e.hire_date
            }
          end
  end
end
