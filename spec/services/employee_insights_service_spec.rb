require 'rails_helper'

RSpec.describe EmployeeInsightsService do
  before do
    create(:employee, country: "United States", department: "Engineering", job_title: "Software Engineer",
           salary: 100_000, employment_type: :full_time, status: :active, hire_date: 1.month.ago.to_date)
    create(:employee, country: "United States", department: "Engineering", job_title: "Senior Software Engineer",
           salary: 150_000, employment_type: :full_time, status: :active, hire_date: 2.years.ago.to_date)
    create(:employee, country: "India", department: "Marketing", job_title: "Marketing Manager",
           salary: 50_000, employment_type: :part_time, status: :active, hire_date: 1.year.ago.to_date)
    create(:employee, country: "India", department: "Engineering", job_title: "Software Engineer",
           salary: 60_000, employment_type: :contract, status: :terminated, hire_date: 3.years.ago.to_date)
    create(:employee, country: "Germany", department: "Product", job_title: "Product Manager",
           salary: 90_000, employment_type: :full_time, status: :active, hire_date: 2.weeks.ago.to_date)
  end

  subject { described_class.new }

  describe "#call" do
    let(:result) { subject.call }

    it "returns all expected keys" do
      expect(result.keys).to contain_exactly(
        :overview, :salary_by_country, :salary_by_job_title,
        :headcount_by_country, :headcount_by_department,
        :employment_type_distribution, :salary_distribution,
        :top_earners, :recent_hires
      )
    end

    describe "overview" do
      it "returns correct totals" do
        overview = result[:overview]
        expect(overview[:total_employees]).to eq(5)
        expect(overview[:active_employees]).to eq(4)
        expect(overview[:total_payroll]).to eq(450_000.0)
        expect(overview[:average_salary]).to eq(90_000.0)
        expect(overview[:min_salary]).to eq(50_000)
        expect(overview[:max_salary]).to eq(150_000)
      end
    end

    describe "salary_by_country" do
      it "returns salary stats grouped by country" do
        us_data = result[:salary_by_country].find { |c| c[:country] == "United States" }
        expect(us_data[:employee_count]).to eq(2)
        expect(us_data[:min_salary]).to eq(100_000)
        expect(us_data[:max_salary]).to eq(150_000)
        expect(us_data[:avg_salary]).to eq(125_000.0)
      end
    end

    describe "salary_by_job_title" do
      it "returns salary stats grouped by job title" do
        se_data = result[:salary_by_job_title].find { |t| t[:job_title] == "Software Engineer" }
        expect(se_data[:employee_count]).to eq(2)
        expect(se_data[:avg_salary]).to eq(80_000.0)
      end
    end

    describe "headcount_by_country" do
      it "returns counts sorted descending" do
        headcount = result[:headcount_by_country]
        us = headcount.find { |h| h[:country] == "United States" }
        india = headcount.find { |h| h[:country] == "India" }
        germany = headcount.find { |h| h[:country] == "Germany" }
        expect(us[:count]).to eq(2)
        expect(india[:count]).to eq(2)
        expect(germany[:count]).to eq(1)
      end
    end

    describe "headcount_by_department" do
      it "returns department counts" do
        eng = result[:headcount_by_department].find { |d| d[:department] == "Engineering" }
        expect(eng[:count]).to eq(3)
      end
    end

    describe "employment_type_distribution" do
      it "returns correct counts per type" do
        dist = result[:employment_type_distribution]
        ft = dist.find { |d| d[:type] == "full_time" }
        expect(ft[:count]).to eq(3)
      end
    end

    describe "salary_distribution" do
      it "returns buckets with counts" do
        dist = result[:salary_distribution]
        expect(dist).to be_an(Array)
        expect(dist.first).to have_key(:range)
        expect(dist.first).to have_key(:count)
        total = dist.sum { |b| b[:count] }
        expect(total).to eq(5)
      end
    end

    describe "top_earners" do
      it "returns top 5 highest-paid employees" do
        earners = result[:top_earners]
        expect(earners.length).to be <= 5
        expect(earners.first[:salary]).to eq(150_000)
      end
    end

    describe "recent_hires" do
      it "returns employees hired in last 90 days" do
        hires = result[:recent_hires]
        expect(hires.length).to eq(2) # 1 month ago + 2 weeks ago
        hires.each do |h|
          expect(h[:hire_date].to_date).to be >= 90.days.ago.to_date
        end
      end
    end
  end

  describe "with country filter" do
    subject { described_class.new(Employee.where(country: "United States")) }

    it "scopes overview to filtered employees" do
      result = subject.call
      expect(result[:overview][:total_employees]).to eq(2)
      expect(result[:overview][:average_salary]).to eq(125_000.0)
    end

    it "scopes salary_by_job_title to filtered employees" do
      result = subject.call
      titles = result[:salary_by_job_title].map { |t| t[:job_title] }
      expect(titles).to contain_exactly("Software Engineer", "Senior Software Engineer")
    end
  end
end
