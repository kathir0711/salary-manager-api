class CreateEmployees < ActiveRecord::Migration[7.2]
  def change
    create_table :employees do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :email, null: false
      t.string :phone
      t.date :date_of_birth
      t.string :job_title, null: false
      t.string :department, null: false
      t.string :country, null: false
      t.string :city
      t.decimal :salary, precision: 12, scale: 2, null: false
      t.string :currency, limit: 3, null: false, default: "USD"
      t.integer :employment_type, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.date :hire_date, null: false
      t.string :manager_name

      t.timestamps
    end

    add_index :employees, :email, unique: true
    add_index :employees, :country
    add_index :employees, :department
    add_index :employees, :job_title
    add_index :employees, :status
    add_index :employees, :employment_type
    add_index :employees, :hire_date
    add_index :employees, [:country, :job_title]
    add_index :employees, [:country, :department]
    add_index :employees, [:status, :country]
  end
end
