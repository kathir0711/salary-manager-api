FactoryBot.define do
  factory :employee do
    first_name { "John" }
    last_name { "Doe" }
    sequence(:email) { |n| "employee#{n}@company.com" }
    job_title { "Software Engineer" }
    department { "Engineering" }
    country { "United States" }
    salary { 85000.00 }
    currency { "USD" }
    employment_type { :full_time }
    status { :active }
    hire_date { Date.new(2023, 6, 15) }

    trait :in_india do
      country { "India" }
      currency { "INR" }
      salary { 1_500_000 }
    end

    trait :in_germany do
      country { "Germany" }
      currency { "EUR" }
      salary { 75_000 }
    end

    trait :part_time_employee do
      employment_type { :part_time }
    end

    trait :terminated_employee do
      status { :terminated }
    end

    trait :recently_hired do
      hire_date { 1.month.ago.to_date }
    end

    trait :high_earner do
      salary { 250_000 }
      job_title { "Engineering Manager" }
    end
  end
end
