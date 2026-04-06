class Employee < ApplicationRecord
  enum :employment_type, { full_time: 0, part_time: 1, contract: 2, intern: 3 }
  enum :status, { active: 0, inactive: 1, terminated: 2, on_leave: 3 }

  validates :first_name, presence: true, length: { maximum: 100 }
  validates :last_name, presence: true, length: { maximum: 100 }
  validates :email, presence: true, uniqueness: { case_sensitive: false },
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :job_title, presence: true
  validates :department, presence: true
  validates :country, presence: true
  validates :salary, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true, length: { is: 3 }
  validates :employment_type, presence: true
  validates :status, presence: true
  validates :hire_date, presence: true

  before_validation :normalize_email

  scope :by_country, ->(country) { where(country: country) if country.present? }
  scope :by_department, ->(dept) { where(department: dept) if dept.present? }
  scope :by_job_title, ->(title) { where(job_title: title) if title.present? }
  scope :by_employment_type, ->(type) { where(employment_type: type) if type.present? }
  scope :by_status, ->(s) { where(status: s) if s.present? }
  scope :search, ->(query) {
    where("first_name LIKE :q OR last_name LIKE :q OR email LIKE :q OR job_title LIKE :q",
          q: "%#{query}%") if query.present?
  }

  def full_name
    "#{first_name} #{last_name}"
  end

  private

  def normalize_email
    self.email = email&.downcase&.strip
  end
end
