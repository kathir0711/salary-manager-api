require "benchmark"

puts "Clearing existing employees..."
Employee.delete_all

first_names = File.readlines(Rails.root.join("db", "seed_data", "first_names.txt")).map(&:strip).reject(&:empty?).uniq
last_names = File.readlines(Rails.root.join("db", "seed_data", "last_names.txt")).map(&:strip).reject(&:empty?).uniq

puts "Loaded #{first_names.size} first names and #{last_names.size} last names"

COUNTRIES = {
  "United States"  => { currency: "USD", weight: 25, salary_range: 45_000..220_000 },
  "India"          => { currency: "INR", weight: 20, salary_range: 20_000..120_000 },
  "United Kingdom" => { currency: "GBP", weight: 12, salary_range: 30_000..150_000 },
  "Germany"        => { currency: "EUR", weight: 10, salary_range: 35_000..140_000 },
  "Canada"         => { currency: "CAD", weight: 8,  salary_range: 42_000..180_000 },
  "Australia"      => { currency: "AUD", weight: 7,  salary_range: 50_000..200_000 },
  "Singapore"      => { currency: "SGD", weight: 5,  salary_range: 40_000..180_000 },
  "Japan"          => { currency: "JPY", weight: 5,  salary_range: 35_000..160_000 },
  "Brazil"         => { currency: "BRL", weight: 4,  salary_range: 25_000..100_000 },
  "France"         => { currency: "EUR", weight: 4,  salary_range: 32_000..130_000 }
}.freeze

DEPARTMENTS = %w[Engineering Product Design Marketing Sales Finance HR Operations Legal Support].freeze

JOB_TITLES_BY_DEPT = {
  "Engineering" => [ "Software Engineer", "Senior Software Engineer", "Staff Engineer",
                     "Engineering Manager", "DevOps Engineer", "QA Engineer",
                     "Data Engineer", "Frontend Developer", "Backend Developer", "Tech Lead" ],
  "Product"     => [ "Product Manager", "Senior Product Manager", "Product Analyst", "VP of Product" ],
  "Design"      => [ "UI/UX Designer", "Senior Designer", "Design Lead", "Graphic Designer" ],
  "Marketing"   => [ "Marketing Manager", "Content Strategist", "SEO Specialist",
                     "Growth Manager", "Brand Manager" ],
  "Sales"       => [ "Sales Executive", "Account Manager", "Sales Director",
                     "Business Development Rep", "Sales Engineer" ],
  "Finance"     => [ "Financial Analyst", "Accountant", "Finance Manager", "Controller" ],
  "HR"          => [ "HR Manager", "Recruiter", "HR Business Partner", "Talent Acquisition Lead" ],
  "Operations"  => [ "Operations Manager", "Project Manager", "Logistics Coordinator", "Office Manager" ],
  "Legal"       => [ "Legal Counsel", "Compliance Officer", "Paralegal", "General Counsel" ],
  "Support"     => [ "Customer Success Manager", "Support Engineer", "Account Executive", "Support Lead" ]
}.freeze

EMPLOYMENT_TYPES = [ 0, 0, 0, 0, 0, 1, 2, 3 ].freeze  # weighted: 62.5% full_time
STATUSES = [ 0, 0, 0, 0, 0, 0, 0, 1, 2, 3 ].freeze    # weighted: 70% active

# Build weighted country pool
country_pool = COUNTRIES.flat_map { |name, cfg| [ name ] * cfg[:weight] }

used_emails = Set.new
now = Time.current

puts "Generating 10,000 employee records..."

time = Benchmark.measure do
  employees = Array.new(10_000) do |i|
    fn = first_names.sample
    ln = last_names.sample

    base_email = "#{fn.downcase.gsub(/[^a-z]/, '')}.#{ln.downcase.gsub(/[^a-z]/, '')}@company.com"
    email = base_email
    counter = 1
    while used_emails.include?(email)
      email = "#{fn.downcase.gsub(/[^a-z]/, '')}.#{ln.downcase.gsub(/[^a-z]/, '')}#{counter}@company.com"
      counter += 1
    end
    used_emails.add(email)

    country = country_pool.sample
    config = COUNTRIES[country]
    department = DEPARTMENTS.sample
    job_title = JOB_TITLES_BY_DEPT[department].sample
    salary_range = config[:salary_range]

    {
      first_name: fn,
      last_name: ln,
      email: email,
      phone: "+1#{rand(1_000_000_000..9_999_999_999)}",
      date_of_birth: Date.new(rand(1965..2000), rand(1..12), rand(1..28)),
      job_title: job_title,
      department: department,
      country: country,
      city: nil,
      salary: rand(salary_range),
      currency: config[:currency],
      employment_type: EMPLOYMENT_TYPES.sample,
      status: STATUSES.sample,
      hire_date: Date.new(rand(2015..2026), rand(1..12), rand(1..28)),
      manager_name: "#{first_names.sample} #{last_names.sample}",
      created_at: now,
      updated_at: now
    }
  end

  # Bulk insert in batches of 2000
  employees.each_slice(2000) do |batch|
    Employee.insert_all(batch)
  end
end

puts "Seeded #{Employee.count} employees in #{time.real.round(2)} seconds"
