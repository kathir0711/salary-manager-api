require 'rails_helper'

RSpec.describe Employee, type: :model do
  subject { build(:employee) }

  describe "validations" do
    it { should validate_presence_of(:first_name) }
    it { should validate_presence_of(:last_name) }
    it { should validate_presence_of(:email) }
    it { should validate_presence_of(:job_title) }
    it { should validate_presence_of(:department) }
    it { should validate_presence_of(:country) }
    it { should validate_presence_of(:salary) }
    it { should validate_presence_of(:currency) }
    it { should validate_presence_of(:hire_date) }

    it { should validate_length_of(:first_name).is_at_most(100) }
    it { should validate_length_of(:last_name).is_at_most(100) }
    it { should validate_length_of(:currency).is_equal_to(3) }

    it { should validate_numericality_of(:salary).is_greater_than_or_equal_to(0) }

    it { should validate_uniqueness_of(:email).case_insensitive }

    it "validates email format" do
      employee = build(:employee, email: "invalid-email")
      expect(employee).not_to be_valid
      expect(employee.errors[:email]).to include("is invalid")
    end

    it "accepts valid email" do
      employee = build(:employee, email: "test@example.com")
      expect(employee).to be_valid
    end
  end

  describe "enums" do
    it {
      should define_enum_for(:employment_type)
        .with_values(full_time: 0, part_time: 1, contract: 2, intern: 3)
    }

    it {
      should define_enum_for(:status)
        .with_values(active: 0, inactive: 1, terminated: 2, on_leave: 3)
    }
  end

  describe "callbacks" do
    it "normalizes email to lowercase and strips whitespace" do
      employee = create(:employee, email: "  Test@Example.COM  ")
      expect(employee.email).to eq("test@example.com")
    end
  end

  describe "#full_name" do
    it "returns first_name and last_name combined" do
      employee = build(:employee, first_name: "Jane", last_name: "Smith")
      expect(employee.full_name).to eq("Jane Smith")
    end
  end

  describe "scopes" do
    before do
      create(:employee, first_name: "Alice", country: "United States", department: "Engineering",
             job_title: "Software Engineer", employment_type: :full_time, status: :active)
      create(:employee, first_name: "Bob", country: "India", department: "Marketing",
             job_title: "Marketing Manager", employment_type: :part_time, status: :terminated)
      create(:employee, first_name: "Charlie", country: "United States", department: "Engineering",
             job_title: "DevOps Engineer", employment_type: :contract, status: :active)
    end

    describe ".by_country" do
      it "filters by country" do
        expect(Employee.by_country("United States").count).to eq(2)
        expect(Employee.by_country("India").count).to eq(1)
      end

      it "returns all when nil" do
        expect(Employee.by_country(nil).count).to eq(3)
      end
    end

    describe ".by_department" do
      it "filters by department" do
        expect(Employee.by_department("Engineering").count).to eq(2)
        expect(Employee.by_department("Marketing").count).to eq(1)
      end
    end

    describe ".by_job_title" do
      it "filters by job_title" do
        expect(Employee.by_job_title("Software Engineer").count).to eq(1)
      end
    end

    describe ".by_employment_type" do
      it "filters by employment_type" do
        expect(Employee.by_employment_type("full_time").count).to eq(1)
        expect(Employee.by_employment_type("part_time").count).to eq(1)
      end
    end

    describe ".by_status" do
      it "filters by status" do
        expect(Employee.by_status("active").count).to eq(2)
        expect(Employee.by_status("terminated").count).to eq(1)
      end
    end

    describe ".search" do
      it "searches by first_name" do
        expect(Employee.search("Alice").count).to eq(1)
      end

      it "searches by job_title" do
        expect(Employee.search("DevOps").count).to eq(1)
      end

      it "searches by email" do
        alice = Employee.find_by(first_name: "Alice")
        expect(Employee.search(alice.email.split("@").first).count).to be >= 1
      end

      it "returns all when nil" do
        expect(Employee.search(nil).count).to eq(3)
      end
    end
  end
end
